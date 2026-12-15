#!/usr/bin/env python3
"""NotchHub 独立隐私遥测与版本发布服务端（仅依赖 Python 3.11+ 标准库 + SQLite）。"""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import os
import re
import signal
import sqlite3
import sys
import threading
import time
import uuid
from collections import deque
from datetime import datetime, timedelta, timezone
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import urlparse


APP_ID = "notchhub"
VALID_ARCHS = {"arm64", "x86_64"}
VALID_ICON_LOCATIONS = {"menuBar", "dock", "both"}
SAFE_FILENAME_RE = re.compile(r"^[A-Za-z0-9._-]{1,128}\.(zip|dmg)$")
INSTALL_ID_RE = re.compile(r"^[A-Za-z0-9_-]{16,64}$")
SAFE_SHORT_STR_RE = re.compile(r"^[A-Za-z0-9._+-]{1,32}$")
MIN_UPLOAD_BYTES = 1024
MAX_UPLOAD_BYTES = 200 * 1024 * 1024
CHUNK_SIZE = 64 * 1024
RATE_LIMIT_WINDOW_SEC = 600
RATE_LIMIT_MAX_REQUESTS = 30
RETENTION_DAYS = 365


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def utc_today_str() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def clean_optional_str(value: Any, max_len: int = 32, pattern: re.Pattern[str] | None = None) -> str | None:
    if not isinstance(value, str):
        return None
    text = value.strip()
    if not text or len(text) > max_len:
        return None
    if pattern is not None and not pattern.match(text):
        return None
    return text


class InMemoryRateLimiter:
    """内存滑动窗口限流器：仅在内存中短暂统计，不持久化任何 IP。"""

    def __init__(self, window_sec: int = RATE_LIMIT_WINDOW_SEC, max_requests: int = RATE_LIMIT_MAX_REQUESTS) -> None:
        self.window_sec = window_sec
        self.max_requests = max_requests
        self._lock = threading.Lock()
        self._buckets: dict[str, deque[float]] = {}
        self._last_gc = time.monotonic()

    def allow(self, key: str) -> bool:
        now = time.monotonic()
        cutoff = now - self.window_sec
        with self._lock:
            if now - self._last_gc > self.window_sec:
                stale = [k for k, dq in self._buckets.items() if not dq or dq[-1] <= cutoff]
                for k in stale:
                    del self._buckets[k]
                self._last_gc = now

            bucket = self._buckets.setdefault(key, deque())
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()
            if len(bucket) >= self.max_requests:
                return False
            bucket.append(now)
            return True


class ServerConfig:
    def __init__(
        self,
        *,
        listen_host: str,
        listen_port: int,
        data_dir: Path,
        releases_dir: Path,
        public_base_url: str,
        telemetry_secret: str,
        admin_token: str,
        stats_public: bool,
    ) -> None:
        self.listen_host = listen_host
        self.listen_port = listen_port
        self.data_dir = data_dir
        self.releases_dir = releases_dir
        self.public_base_url = public_base_url.rstrip("/")
        self.telemetry_secret = telemetry_secret
        self.admin_token = admin_token
        self.stats_public = stats_public

    @classmethod
    def from_env(cls) -> "ServerConfig":
        telemetry_secret = os.environ.get("TELEMETRY_SECRET", "").strip()
        admin_token = os.environ.get("ADMIN_TOKEN", "").strip()
        if not telemetry_secret or not admin_token:
            raise RuntimeError("必须设置环境变量 TELEMETRY_SECRET 与 ADMIN_TOKEN")
        return cls(
            listen_host=os.environ.get("LISTEN_HOST", "127.0.0.1").strip(),
            listen_port=int(os.environ.get("LISTEN_PORT", "18765").strip()),
            data_dir=Path(os.environ.get("DATA_DIR", "/opt/notchhub-server/data").strip()),
            releases_dir=Path(os.environ.get("RELEASES_DIR", "/opt/notchhub-server/releases").strip()),
            public_base_url=os.environ.get("PUBLIC_BASE_URL", "https://notchhub.jclab.asia").strip(),
            telemetry_secret=telemetry_secret,
            admin_token=admin_token,
            stats_public=os.environ.get("STATS_PUBLIC", "false").strip().lower() == "true",
        )


class NotchHubDatabase:
    def __init__(self, db_path: Path, telemetry_secret: str) -> None:
        self.db_path = db_path
        self._secret_bytes = telemetry_secret.encode("utf-8")
        self._lock = threading.Lock()
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._conn = sqlite3.connect(str(self.db_path), check_same_thread=False)
        self._conn.row_factory = sqlite3.Row
        with self._lock:
            self._conn.execute("PRAGMA journal_mode=WAL;")
            self._conn.execute("PRAGMA synchronous=NORMAL;")
            self._conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS install_state (
                    pseudonym TEXT PRIMARY KEY,
                    app_id TEXT NOT NULL,
                    first_seen_at TEXT NOT NULL,
                    last_seen_at TEXT NOT NULL,
                    first_app_version TEXT NOT NULL,
                    app_version TEXT NOT NULL,
                    app_build TEXT,
                    os_name TEXT,
                    os_version TEXT,
                    arch TEXT,
                    distribution TEXT,
                    os_language TEXT,
                    app_language TEXT,
                    icon_location TEXT
                );

                CREATE TABLE IF NOT EXISTS daily_activity (
                    day TEXT NOT NULL,
                    app_id TEXT NOT NULL,
                    pseudonym TEXT NOT NULL,
                    app_version TEXT NOT NULL,
                    os_version TEXT,
                    os_language TEXT,
                    app_language TEXT,
                    icon_location TEXT,
                    PRIMARY KEY (day, app_id, pseudonym)
                );

                CREATE INDEX IF NOT EXISTS idx_daily_activity_day ON daily_activity(day);
                CREATE INDEX IF NOT EXISTS idx_daily_activity_pseudo ON daily_activity(app_id, pseudonym);

                CREATE TABLE IF NOT EXISTS release_metadata (
                    id INTEGER PRIMARY KEY CHECK (id = 1),
                    app_id TEXT NOT NULL,
                    version TEXT NOT NULL,
                    build TEXT NOT NULL,
                    release_notes TEXT NOT NULL,
                    published_at TEXT NOT NULL,
                    min_macos_version TEXT NOT NULL,
                    filename TEXT NOT NULL,
                    size_bytes INTEGER NOT NULL,
                    sha256 TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS download_snapshots (
                    day TEXT NOT NULL,
                    app_id TEXT NOT NULL,
                    downloads INTEGER NOT NULL DEFAULT 0,
                    PRIMARY KEY (day, app_id)
                );
                """
            )
            self._conn.commit()

    def close(self) -> None:
        with self._lock:
            self._conn.close()

    def compute_pseudonym(self, app_id: str, install_id: str) -> str:
        msg = f"{app_id}:{install_id}".encode("utf-8")
        return hmac.new(self._secret_bytes, msg, hashlib.sha256).hexdigest()

    def record_ping(self, payload: dict[str, Any]) -> str:
        now_iso = utc_now_iso()
        day = utc_today_str()
        app_id = str(payload["app_id"])
        install_id = str(payload["install_id"])
        pseudonym = self.compute_pseudonym(app_id, install_id)

        app_version = str(payload["app_version"])
        app_build = payload.get("app_build")
        os_name = payload.get("os_name")
        os_version = payload.get("os_version")
        arch = payload.get("arch")
        distribution = payload.get("distribution")
        os_language = payload.get("os_language")
        app_language = payload.get("app_language")
        icon_location = payload.get("icon_location")

        with self._lock:
            self._conn.execute(
                """
                INSERT INTO install_state (
                    pseudonym, app_id, first_seen_at, last_seen_at,
                    first_app_version, app_version, app_build, os_name,
                    os_version, arch, distribution, os_language,
                    app_language, icon_location
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(pseudonym) DO UPDATE SET
                    last_seen_at = excluded.last_seen_at,
                    app_version = excluded.app_version,
                    app_build = excluded.app_build,
                    os_name = excluded.os_name,
                    os_version = excluded.os_version,
                    arch = excluded.arch,
                    distribution = excluded.distribution,
                    os_language = excluded.os_language,
                    app_language = excluded.app_language,
                    icon_location = excluded.icon_location
                """,
                (
                    pseudonym, app_id, now_iso, now_iso,
                    app_version, app_version, app_build, os_name,
                    os_version, arch, distribution, os_language,
                    app_language, icon_location,
                ),
            )
            self._conn.execute(
                """
                INSERT INTO daily_activity (
                    day, app_id, pseudonym, app_version, os_version,
                    os_language, app_language, icon_location
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(day, app_id, pseudonym) DO UPDATE SET
                    app_version = excluded.app_version,
                    os_version = excluded.os_version,
                    os_language = excluded.os_language,
                    app_language = excluded.app_language,
                    icon_location = excluded.icon_location
                """,
                (
                    day, app_id, pseudonym, app_version, os_version,
                    os_language, app_language, icon_location,
                ),
            )
            self._conn.commit()
        return now_iso

    def prune_old_activity(self, retention_days: int = RETENTION_DAYS) -> int:
        cutoff = (datetime.now(timezone.utc) - timedelta(days=retention_days)).strftime("%Y-%m-%d")
        with self._lock:
            cur = self._conn.execute("DELETE FROM daily_activity WHERE day < ?", (cutoff,))
            self._conn.commit()
            return cur.rowcount

    def save_release(
        self,
        *,
        version: str,
        build: str,
        release_notes: str,
        min_macos_version: str,
        filename: str,
        size_bytes: int,
        sha256: str,
    ) -> dict[str, Any]:
        published_at = utc_now_iso()
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO release_metadata (
                    id, app_id, version, build, release_notes, published_at,
                    min_macos_version, filename, size_bytes, sha256
                ) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    app_id = excluded.app_id,
                    version = excluded.version,
                    build = excluded.build,
                    release_notes = excluded.release_notes,
                    published_at = excluded.published_at,
                    min_macos_version = excluded.min_macos_version,
                    filename = excluded.filename,
                    size_bytes = excluded.size_bytes,
                    sha256 = excluded.sha256
                """,
                (APP_ID, version, build, release_notes, published_at, min_macos_version, filename, size_bytes, sha256),
            )
            self._conn.commit()
        return {
            "app_id": APP_ID,
            "version": version,
            "build": build,
            "release_notes": release_notes,
            "published_at": published_at,
            "min_macos_version": min_macos_version,
            "filename": filename,
            "size_bytes": size_bytes,
            "sha256": sha256,
        }

    def get_latest_release(self) -> dict[str, Any] | None:
        with self._lock:
            row = self._conn.execute("SELECT * FROM release_metadata WHERE id = 1").fetchone()
        return dict(row) if row is not None else None

    def increment_download(self) -> None:
        day = utc_today_str()
        with self._lock:
            self._conn.execute(
                """
                INSERT INTO download_snapshots (day, app_id, downloads)
                VALUES (?, ?, 1)
                ON CONFLICT(day, app_id) DO UPDATE SET
                    downloads = downloads + 1
                """,
                (day, APP_ID),
            )
            self._conn.commit()

    def get_stats(self) -> dict[str, Any]:
        today = datetime.now(timezone.utc).date()
        today_str = today.strftime("%Y-%m-%d")
        day_7 = (today - timedelta(days=6)).strftime("%Y-%m-%d")
        day_30 = (today - timedelta(days=29)).strftime("%Y-%m-%d")

        with self._lock:
            observed = self._conn.execute(
                "SELECT COUNT(*) FROM install_state WHERE app_id = ?", (APP_ID,)
            ).fetchone()[0]
            established = self._conn.execute(
                """
                SELECT COUNT(*) FROM (
                    SELECT pseudonym FROM daily_activity
                    WHERE app_id = ?
                    GROUP BY pseudonym
                    HAVING COUNT(DISTINCT day) >= 2
                )
                """,
                (APP_ID,),
            ).fetchone()[0]
            dau = self._conn.execute(
                "SELECT COUNT(DISTINCT pseudonym) FROM daily_activity WHERE app_id = ? AND day = ?",
                (APP_ID, today_str),
            ).fetchone()[0]
            wau = self._conn.execute(
                "SELECT COUNT(DISTINCT pseudonym) FROM daily_activity WHERE app_id = ? AND day >= ?",
                (APP_ID, day_7),
            ).fetchone()[0]
            mau = self._conn.execute(
                "SELECT COUNT(DISTINCT pseudonym) FROM daily_activity WHERE app_id = ? AND day >= ?",
                (APP_ID, day_30),
            ).fetchone()[0]
            total_downloads = self._conn.execute(
                "SELECT COALESCE(SUM(downloads), 0) FROM download_snapshots WHERE app_id = ?",
                (APP_ID,),
            ).fetchone()[0]

            def breakdown(column: str) -> dict[str, int]:
                rows = self._conn.execute(
                    f"""
                    SELECT COALESCE({column}, 'unknown') AS k, COUNT(*) AS c
                    FROM install_state
                    WHERE app_id = ?
                    GROUP BY k
                    ORDER BY c DESC
                    """,
                    (APP_ID,),
                ).fetchall()
                return {str(r["k"]): int(r["c"]) for r in rows}

            latest_row = self._conn.execute("SELECT * FROM release_metadata WHERE id = 1").fetchone()

        return {
            "app_id": APP_ID,
            "generated_at": utc_now_iso(),
            "observed_installs": int(observed),
            "established_installs": int(established),
            "dau": int(dau),
            "wau_7d": int(wau),
            "mau_30d": int(mau),
            "total_downloads": int(total_downloads),
            "by_version": breakdown("app_version"),
            "by_os_version": breakdown("os_version"),
            "by_os_language": breakdown("os_language"),
            "by_app_language": breakdown("app_language"),
            "by_icon_location": breakdown("icon_location"),
            "latest_release": dict(latest_row) if latest_row is not None else None,
        }


def validate_ping_payload(raw: Any) -> tuple[dict[str, Any] | None, str | None]:
    if not isinstance(raw, dict):
        return None, "invalid_json_object"
    if raw.get("schema_version") != 1:
        return None, "unsupported_schema_version"
    if raw.get("app_id") != APP_ID:
        return None, "invalid_app_id"

    install_id = clean_optional_str(raw.get("install_id"), max_len=64, pattern=INSTALL_ID_RE)
    if install_id is None:
        return None, "invalid_install_id"

    app_version = clean_optional_str(raw.get("app_version"), max_len=32, pattern=SAFE_SHORT_STR_RE)
    if app_version is None:
        return None, "invalid_app_version"

    arch = clean_optional_str(raw.get("arch"), max_len=16)
    if arch not in VALID_ARCHS:
        arch = None

    icon_location = clean_optional_str(raw.get("icon_location"), max_len=16)
    if icon_location not in VALID_ICON_LOCATIONS:
        icon_location = None

    cleaned: dict[str, Any] = {
        "schema_version": 1,
        "app_id": APP_ID,
        "install_id": install_id,
        "app_version": app_version,
        "app_build": clean_optional_str(raw.get("app_build"), max_len=32, pattern=SAFE_SHORT_STR_RE),
        "os_name": clean_optional_str(raw.get("os_name"), max_len=16, pattern=SAFE_SHORT_STR_RE),
        "os_version": clean_optional_str(raw.get("os_version"), max_len=16, pattern=SAFE_SHORT_STR_RE),
        "arch": arch,
        "distribution": clean_optional_str(raw.get("distribution"), max_len=24, pattern=SAFE_SHORT_STR_RE),
        "os_language": clean_optional_str(raw.get("os_language"), max_len=24, pattern=SAFE_SHORT_STR_RE),
        "app_language": clean_optional_str(raw.get("app_language"), max_len=24, pattern=SAFE_SHORT_STR_RE),
        "icon_location": icon_location,
    }
    return cleaned, None


class NotchHubHTTPServer(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True

    def __init__(self, server_address: tuple[str, int], handler_cls: type[BaseHTTPRequestHandler], app: "AppContext") -> None:
        self.app = app
        super().__init__(server_address, handler_cls)


class AppContext:
    def __init__(self, config: ServerConfig) -> None:
        self.config = config
        self.config.data_dir.mkdir(parents=True, exist_ok=True)
        self.config.releases_dir.mkdir(parents=True, exist_ok=True)
        self.db = NotchHubDatabase(self.config.data_dir / "notchhub.db", self.config.telemetry_secret)
        self.rate_limiter = InMemoryRateLimiter()
        self.release_lock = threading.Lock()


class NotchHubRequestHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server: NotchHubHTTPServer

    def log_message(self, format: str, *args: Any) -> None:
        # 仅向标准输出记录必要路径与状态码，绝不打印客户端 IP 或 install_id
        sys.stdout.write(f"[{utc_now_iso()}] {format % args}\n")
        sys.stdout.flush()

    @property
    def app(self) -> AppContext:
        return self.server.app

    def send_json(self, status: int, payload: dict[str, Any]) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _is_admin(self) -> bool:
        token = (self.headers.get("X-Admin-Token") or "").strip()
        if not token:
            return False
        return hmac.compare_digest(token, self.app.config.admin_token)

    def _client_rate_key(self) -> str:
        real_ip = (self.headers.get("X-Real-IP") or "").strip()
        if real_ip:
            return real_ip
        forwarded = (self.headers.get("X-Forwarded-For") or "").split(",")[0].strip()
        if forwarded:
            return forwarded
        return self.client_address[0]

    def do_HEAD(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/healthz":
            self.send_response(HTTPStatus.OK)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", "12")
            self.end_headers()
            return
        if parsed.path == "/v1/update/download/latest":
            self._handle_download(head_only=True)
            return
        self.send_response(HTTPStatus.NOT_FOUND)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/healthz":
            self.send_json(HTTPStatus.OK, {"ok": True})
        elif parsed.path == "/v1/update/latest":
            self._handle_update_latest()
        elif parsed.path == "/v1/update/download/latest":
            self._handle_download(head_only=False)
        elif parsed.path == "/v1/stats":
            self._handle_stats()
        else:
            self.send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/v1/ping":
            self._handle_ping()
        elif parsed.path == "/v1/admin/release":
            self._handle_admin_release()
        else:
            self.send_json(HTTPStatus.NOT_FOUND, {"error": "not_found"})

    def _handle_ping(self) -> None:
        if not self.app.rate_limiter.allow(self._client_rate_key()):
            self.send_json(HTTPStatus.TOO_MANY_REQUESTS, {"error": "rate_limited"})
            return

        length_raw = self.headers.get("Content-Length")
        try:
            content_length = int(length_raw or "0")
        except ValueError:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "invalid_content_length"})
            return

        if content_length <= 0 or content_length > 16 * 1024:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "payload_size_out_of_range"})
            return

        raw_bytes = self.rfile.read(content_length)
        try:
            parsed = json.loads(raw_bytes.decode("utf-8"))
        except Exception:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "invalid_json"})
            return

        cleaned, err = validate_ping_payload(parsed)
        if err or cleaned is None:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": err or "invalid_payload"})
            return

        received_at = self.app.db.record_ping(cleaned)
        self.send_json(HTTPStatus.OK, {"ok": True, "received_at": received_at})

    def _handle_stats(self) -> None:
        if not self.app.config.stats_public and not self._is_admin():
            self.send_json(HTTPStatus.FORBIDDEN, {"error": "stats_disabled"})
            return
        self.send_json(HTTPStatus.OK, self.app.db.get_stats())

    def _build_manifest_response(self, release: dict[str, Any]) -> dict[str, Any]:
        return {
            "app_id": release["app_id"],
            "version": release["version"],
            "build": release["build"],
            "release_notes": release["release_notes"],
            "published_at": release["published_at"],
            "min_macos_version": release["min_macos_version"],
            "filename": release["filename"],
            "size_bytes": release["size_bytes"],
            "sha256": release["sha256"],
            "download_url": f"{self.app.config.public_base_url}/v1/update/download/latest",
        }

    def _handle_update_latest(self) -> None:
        release = self.app.db.get_latest_release()
        if release is None:
            self.send_json(HTTPStatus.NOT_FOUND, {"error": "no_release"})
            return
        file_path = self.app.config.releases_dir / str(release["filename"])
        if not file_path.is_file():
            self.send_json(HTTPStatus.NOT_FOUND, {"error": "release_file_missing"})
            return
        self.send_json(HTTPStatus.OK, self._build_manifest_response(release))

    def _handle_download(self, head_only: bool) -> None:
        release = self.app.db.get_latest_release()
        if release is None:
            self.send_json(HTTPStatus.NOT_FOUND, {"error": "no_release"})
            return

        filename = str(release["filename"])
        if not SAFE_FILENAME_RE.match(filename):
            self.send_json(HTTPStatus.INTERNAL_SERVER_ERROR, {"error": "invalid_release_filename"})
            return

        file_path = self.app.config.releases_dir / filename
        if not file_path.is_file():
            self.send_json(HTTPStatus.NOT_FOUND, {"error": "release_file_missing"})
            return

        total_size = file_path.stat().st_size
        start = 0
        end = total_size - 1
        partial = False

        range_header = self.headers.get("Range")
        if range_header and total_size > 0:
            m = re.match(r"^bytes=(\d*)-(\d*)$", range_header.strip())
            if not m:
                self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                self.send_header("Content-Range", f"bytes */{total_size}")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
            g1, g2 = m.group(1), m.group(2)
            if g1 and g2:
                start, end = int(g1), min(int(g2), total_size - 1)
            elif g1:
                start, end = int(g1), total_size - 1
            elif g2:
                suffix = int(g2)
                start = max(0, total_size - suffix)
                end = total_size - 1
            if start > end or start >= total_size:
                self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                self.send_header("Content-Range", f"bytes */{total_size}")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
            partial = True

        send_len = (end - start + 1) if total_size > 0 else 0
        if not head_only and start == 0:
            self.app.db.increment_download()

        self.send_response(HTTPStatus.PARTIAL_CONTENT if partial else HTTPStatus.OK)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Disposition", f'attachment; filename="{filename}"')
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(send_len))
        self.send_header("ETag", f'"{release["sha256"]}"')
        self.send_header("X-Content-SHA256", str(release["sha256"]))
        self.send_header("Cache-Control", "no-cache")
        if partial:
            self.send_header("Content-Range", f"bytes {start}-{end}/{total_size}")
        self.end_headers()

        if head_only or send_len == 0:
            return

        with file_path.open("rb") as f:
            f.seek(start)
            remaining = send_len
            while remaining > 0:
                chunk = f.read(min(CHUNK_SIZE, remaining))
                if not chunk:
                    break
                try:
                    self.wfile.write(chunk)
                except BrokenPipeError:
                    break
                remaining -= len(chunk)

    def _handle_admin_release(self) -> None:
        if not self._is_admin():
            self.send_json(HTTPStatus.FORBIDDEN, {"error": "forbidden"})
            return

        version = clean_optional_str(self.headers.get("X-Release-Version"), max_len=32, pattern=SAFE_SHORT_STR_RE)
        build = clean_optional_str(self.headers.get("X-Release-Build") or "1", max_len=16, pattern=SAFE_SHORT_STR_RE) or "1"
        filename = (self.headers.get("X-Release-Filename") or "").strip()
        min_macos = clean_optional_str(self.headers.get("X-Release-Min-MacOS") or "14.0", max_len=16, pattern=SAFE_SHORT_STR_RE) or "14.0"
        expected_sha256 = (self.headers.get("X-Release-SHA256") or "").strip().lower()

        if not version:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "missing_release_version"})
            return
        if not SAFE_FILENAME_RE.match(filename):
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "invalid_release_filename"})
            return

        notes = ""
        notes_b64 = (self.headers.get("X-Release-Notes-B64") or "").strip()
        if notes_b64:
            try:
                notes = base64.b64decode(notes_b64.encode("ascii"), validate=True).decode("utf-8")
            except Exception:
                self.send_json(HTTPStatus.BAD_REQUEST, {"error": "invalid_notes_b64"})
                return

        try:
            content_length = int(self.headers.get("Content-Length") or "0")
        except ValueError:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "invalid_content_length"})
            return

        if content_length < MIN_UPLOAD_BYTES or content_length > MAX_UPLOAD_BYTES:
            self.send_json(HTTPStatus.BAD_REQUEST, {"error": "file_size_out_of_range"})
            return

        with self.app.release_lock:
            tmp_path = self.app.config.releases_dir / f".upload-{uuid.uuid4().hex}.tmp"
            hasher = hashlib.sha256()
            received = 0
            try:
                with tmp_path.open("wb") as out:
                    while received < content_length:
                        chunk = self.rfile.read(min(CHUNK_SIZE, content_length - received))
                        if not chunk:
                            break
                        out.write(chunk)
                        hasher.update(chunk)
                        received += len(chunk)

                if received != content_length:
                    self.send_json(HTTPStatus.BAD_REQUEST, {"error": "incomplete_upload"})
                    return

                actual_sha256 = hasher.hexdigest().lower()
                if expected_sha256 and expected_sha256 != actual_sha256:
                    self.send_json(HTTPStatus.BAD_REQUEST, {"error": "sha256_mismatch"})
                    return

                target_path = self.app.config.releases_dir / filename
                os.replace(tmp_path, target_path)

                # 严格保证后端仅保留最新一份安装包：删除其他所有历史安装包
                for entry in self.app.config.releases_dir.iterdir():
                    if entry.name != filename and entry.is_file():
                        try:
                            entry.unlink()
                        except OSError:
                            pass

                release = self.app.db.save_release(
                    version=version,
                    build=build,
                    release_notes=notes,
                    min_macos_version=min_macos,
                    filename=filename,
                    size_bytes=received,
                    sha256=actual_sha256,
                )
                self.send_json(HTTPStatus.OK, self._build_manifest_response(release))
            finally:
                if tmp_path.exists():
                    try:
                        tmp_path.unlink()
                    except OSError:
                        pass


def start_prune_worker(db: NotchHubDatabase, stop_event: threading.Event) -> threading.Thread:
    def _run() -> None:
        while not stop_event.is_set():
            try:
                pruned = db.prune_old_activity(RETENTION_DAYS)
                if pruned > 0:
                    sys.stdout.write(f"[{utc_now_iso()}] pruned {pruned} old daily_activity rows\n")
                    sys.stdout.flush()
            except Exception as exc:
                sys.stderr.write(f"[{utc_now_iso()}] prune error: {exc}\n")
                sys.stderr.flush()
            stop_event.wait(12 * 3600)

    t = threading.Thread(target=_run, daemon=True, name="notchhub-prune")
    t.start()
    return t


def main() -> int:
    config = ServerConfig.from_env()
    app = AppContext(config)
    stop_event = threading.Event()
    start_prune_worker(app.db, stop_event)

    server = NotchHubHTTPServer((config.listen_host, config.listen_port), NotchHubRequestHandler, app)
    sys.stdout.write(
        f"[{utc_now_iso()}] notchhub-server listening on {config.listen_host}:{config.listen_port}\n"
    )
    sys.stdout.flush()

    def _shutdown(_signum: int, _frame: Any) -> None:
        stop_event.set()
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, _shutdown)
    signal.signal(signal.SIGINT, _shutdown)

    try:
        server.serve_forever()
    finally:
        stop_event.set()
        server.server_close()
        app.db.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
