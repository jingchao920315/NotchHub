#!/usr/bin/env python3
"""NotchHub 独立服务端单元测试。"""

from __future__ import annotations

import base64
import hashlib
import json
import sqlite3
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

from notchhub_server import (
    AppContext,
    NotchHubHTTPServer,
    NotchHubRequestHandler,
    ServerConfig,
)


class NotchHubServerTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.admin_token = "test-admin-token-123456"
        self.secret = "test-hmac-secret-abcdef"
        cfg = ServerConfig(
            listen_host="127.0.0.1",
            listen_port=0,
            data_dir=root / "data",
            releases_dir=root / "releases",
            public_base_url="http://127.0.0.1",
            telemetry_secret=self.secret,
            admin_token=self.admin_token,
            stats_public=False,
        )
        self.app = AppContext(cfg)
        self.server = NotchHubHTTPServer(("127.0.0.1", 0), NotchHubRequestHandler, self.app)
        port = self.server.server_address[1]
        self.app.config.public_base_url = f"http://127.0.0.1:{port}"
        self.base_url = f"http://127.0.0.1:{port}"
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self) -> None:
        self.server.shutdown()
        self.server.server_close()
        self.app.db.close()
        self.tmp.cleanup()

    def _request(
        self,
        method: str,
        path: str,
        *,
        data: bytes | None = None,
        headers: dict[str, str] | None = None,
    ) -> tuple[int, dict[str, str], bytes]:
        req = urllib.request.Request(f"{self.base_url}{path}", data=data, method=method)
        for k, v in (headers or {}).items():
            req.add_header(k, v)
        try:
            with urllib.request.urlopen(req, timeout=5) as resp:
                return resp.status, dict(resp.headers), resp.read()
        except urllib.error.HTTPError as err:
            return err.code, dict(err.headers), err.read()

    def test_healthz(self) -> None:
        status, _, body = self._request("GET", "/healthz")
        self.assertEqual(status, 200)
        self.assertEqual(json.loads(body), {"ok": True})

    def test_ping_pseudonymization_and_stats_auth(self) -> None:
        raw_install_id = "11111111-2222-3333-4444-555555555555"
        payload = {
            "schema_version": 1,
            "app_id": "notchhub",
            "install_id": raw_install_id,
            "app_version": "0.1.0",
            "app_build": "1",
            "os_name": "macOS",
            "os_version": "26.5",
            "arch": "arm64",
            "distribution": "direct",
            "os_language": "zh-Hans",
            "app_language": "zh-Hans",
            "icon_location": "both",
        }
        status, _, body = self._request(
            "POST",
            "/v1/ping",
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json"},
        )
        self.assertEqual(status, 200)
        self.assertTrue(json.loads(body)["ok"])

        # 数据库中绝不出现明文 install_id
        conn = sqlite3.connect(str(self.app.config.data_dir / "notchhub.db"))
        rows = conn.execute("SELECT pseudonym FROM install_state").fetchall()
        conn.close()
        self.assertEqual(len(rows), 1)
        self.assertNotEqual(rows[0][0], raw_install_id)
        self.assertEqual(len(rows[0][0]), 64)

        # STATS_PUBLIC=false 时未授权必须拒绝
        no_auth_status, _, _ = self._request("GET", "/v1/stats")
        self.assertEqual(no_auth_status, 403)

        auth_status, _, stats_body = self._request(
            "GET", "/v1/stats", headers={"X-Admin-Token": self.admin_token}
        )
        self.assertEqual(auth_status, 200)
        stats = json.loads(stats_body)
        self.assertEqual(stats["observed_installs"], 1)
        self.assertEqual(stats["dau"], 1)
        self.assertEqual(stats["by_icon_location"]["both"], 1)

    def test_release_single_package_overwrite_and_range_download(self) -> None:
        # 上传 v0.1.0
        pkg1 = b"A" * 4096
        sha1 = hashlib.sha256(pkg1).hexdigest()
        notes1 = base64.b64encode("首个公开版本".encode("utf-8")).decode("ascii")
        st1, _, b1 = self._request(
            "POST",
            "/v1/admin/release",
            data=pkg1,
            headers={
                "X-Admin-Token": self.admin_token,
                "X-Release-Version": "0.1.0",
                "X-Release-Build": "1",
                "X-Release-Filename": "NotchHub-0.1.0-arm64.zip",
                "X-Release-SHA256": sha1,
                "X-Release-Notes-B64": notes1,
            },
        )
        self.assertEqual(st1, 200)
        self.assertEqual(json.loads(b1)["version"], "0.1.0")

        # 上传 v0.2.0 覆盖，应自动删除旧包
        pkg2 = b"B" * 6144
        sha2 = hashlib.sha256(pkg2).hexdigest()
        notes2 = base64.b64encode("新增自动检查更新与匿名统计".encode("utf-8")).decode("ascii")
        st2, _, _ = self._request(
            "POST",
            "/v1/admin/release",
            data=pkg2,
            headers={
                "X-Admin-Token": self.admin_token,
                "X-Release-Version": "0.2.0",
                "X-Release-Build": "2",
                "X-Release-Filename": "NotchHub-0.2.0-arm64.zip",
                "X-Release-SHA256": sha2,
                "X-Release-Notes-B64": notes2,
            },
        )
        self.assertEqual(st2, 200)

        files = list(self.app.config.releases_dir.iterdir())
        self.assertEqual([f.name for f in files], ["NotchHub-0.2.0-arm64.zip"])

        # latest 清单校验
        st_latest, _, latest_body = self._request("GET", "/v1/update/latest")
        self.assertEqual(st_latest, 200)
        manifest = json.loads(latest_body)
        self.assertEqual(manifest["version"], "0.2.0")
        self.assertEqual(manifest["sha256"], sha2)
        self.assertEqual(manifest["release_notes"], "新增自动检查更新与匿名统计")

        # 全量下载与 Range 校验
        st_dl, dl_headers, dl_body = self._request("GET", "/v1/update/download/latest")
        self.assertEqual(st_dl, 200)
        self.assertEqual(dl_body, pkg2)
        self.assertEqual(dl_headers.get("X-Content-SHA256"), sha2)

        st_range, _, range_body = self._request(
            "GET", "/v1/update/download/latest", headers={"Range": "bytes=0-1023"}
        )
        self.assertEqual(st_range, 206)
        self.assertEqual(range_body, pkg2[:1024])


if __name__ == "__main__":
    unittest.main()
