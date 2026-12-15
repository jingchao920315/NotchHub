#!/usr/bin/env bash
set -euo pipefail

# 将本地构建的最新安装包上传至 NotchHub 更新服务端（服务端自动删除旧包，仅保留最新一份）

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

CONF_FILE="${NOTCHHUB_RELEASE_CONF:-$HOME/.config/notchhub-release.env}"
if [[ -f "$CONF_FILE" ]]; then
  # shellcheck disable=SC1090
  source "$CONF_FILE"
fi

SERVER_URL="${NOTCHHUB_SERVER_URL:-}"
ADMIN_TOKEN="${NOTCHHUB_ADMIN_TOKEN:-}"
VERSION="${1:-$(grep 'CFBundleShortVersionString' project.yml | sed -E 's/.*"([^"]+)".*/\1/' | head -n1)}"
BUILD="${2:-$(grep 'CFBundleVersion' project.yml | sed -E 's/.*"([^"]+)".*/\1/' | head -n1)}"
NOTES="${3:-NotchHub v${VERSION} 更新发布}"
ARTIFACT_PATH="${4:-$ROOT_DIR/dist/NotchHub-${VERSION}-arm64.zip}"

if [[ -z "$SERVER_URL" || -z "$ADMIN_TOKEN" ]]; then
  echo "❌ 未检测到 NOTCHHUB_SERVER_URL 或 NOTCHHUB_ADMIN_TOKEN，请在环境变量或 $CONF_FILE 中配置。" >&2
  exit 1
fi

if [[ ! -f "$ARTIFACT_PATH" ]]; then
  echo "❌ 未找到安装包文件: $ARTIFACT_PATH" >&2
  echo "   请先运行 bash scripts/build-release.sh 进行打包。" >&2
  exit 1
fi

FILENAME="$(basename "$ARTIFACT_PATH")"
SHA256="$(shasum -a 256 "$ARTIFACT_PATH" | awk '{print $1}')"
NOTES_B64="$(printf '%s' "$NOTES" | base64 | tr -d '\n')"

echo "==> 正在上传 $FILENAME (v${VERSION}, build ${BUILD})"
echo "    目标服务: $SERVER_URL"
echo "    SHA256  : $SHA256"

RESP="$(curl -fsS -X POST "${SERVER_URL%/}/v1/admin/release" \
  -H "X-Admin-Token: ${ADMIN_TOKEN}" \
  -H "X-Release-Version: ${VERSION}" \
  -H "X-Release-Build: ${BUILD}" \
  -H "X-Release-Filename: ${FILENAME}" \
  -H "X-Release-Min-MacOS: 14.0" \
  -H "X-Release-SHA256: ${SHA256}" \
  -H "X-Release-Notes-B64: ${NOTES_B64}" \
  --data-binary "@${ARTIFACT_PATH}")"

echo "==> 上传成功，服务端返回最新清单："
echo "$RESP"
echo ""
echo "==> 正在回查 /v1/update/latest 验证公开清单..."
curl -fsS "${SERVER_URL%/}/v1/update/latest"
echo ""
