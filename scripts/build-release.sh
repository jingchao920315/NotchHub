#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${1:-$(grep 'CFBundleShortVersionString' project.yml | sed -E 's/.*"([^"]+)".*/\1/' | head -n1)}"
VERSION="${VERSION:-1.1.0}"

DIST_DIR="$ROOT_DIR/dist"
DERIVED_DIR="$ROOT_DIR/.derived-release"
STAGING_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGING_DIR"' EXIT

echo "==> 构建 NotchHub v${VERSION} (arm64 Release)"
xcodegen generate

xcodebuild \
  -project NotchHub.xcodeproj \
  -scheme NotchHub \
  -configuration Release \
  -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath "$DERIVED_DIR" \
  ENABLE_DEBUG_DYLIB=NO \
  clean build

APP_PATH="$DERIVED_DIR/Build/Products/Release/NotchHub.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "未找到 Release 构建产物: $APP_PATH" >&2
  exit 1
fi

# 标记该产物为正式发布构建，仅此类构建允许在用户授权后发送匿名活跃心跳
/usr/libexec/PlistBuddy -c "Delete :NotchHubTelemetryProduction" "$APP_PATH/Contents/Info.plist" >/dev/null 2>&1 || true
/usr/libexec/PlistBuddy -c "Add :NotchHubTelemetryProduction bool true" "$APP_PATH/Contents/Info.plist"

SIGN_IDENTITY="${SIGN_IDENTITY:--}"
if [[ -n "$SIGN_IDENTITY" && "$SIGN_IDENTITY" != "-" ]]; then
  echo "==> 使用固定签名证书重签（保障覆盖安装后免重复系统授权）: $SIGN_IDENTITY"
  if [[ -d "$APP_PATH/Contents/PlugIns/NotchHubWidgets.appex" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" \
      --entitlements "$ROOT_DIR/Widgets/NotchHubWidgets.entitlements" \
      --timestamp=none \
      "$APP_PATH/Contents/PlugIns/NotchHubWidgets.appex"
  fi
  codesign --force --sign "$SIGN_IDENTITY" --timestamp=none "$APP_PATH"
else
  # 修改 Info.plist 后需重新执行 ad-hoc 签名以保持密封有效
  codesign --force --deep --sign - --timestamp=none "$APP_PATH"
fi

rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

# 1. 生成拖拽式 DMG 安装包
cp -R "$APP_PATH" "$STAGING_DIR/NotchHub.app"
ln -s /Applications "$STAGING_DIR/Applications"

DMG_NAME="NotchHub-${VERSION}-arm64.dmg"
hdiutil create \
  -volname "NotchHub" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DIST_DIR/$DMG_NAME" >/dev/null

# 2. 生成便携 ZIP 包
ZIP_NAME="NotchHub-${VERSION}-arm64.zip"
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$DIST_DIR/$ZIP_NAME"

# 3. 计算 SHA256 校验码
(
  cd "$DIST_DIR"
  shasum -a 256 "$DMG_NAME" "$ZIP_NAME" > SHA256SUMS.txt
)

echo "==> 打包完成，产物列表:"
ls -lh "$DIST_DIR"
cat "$DIST_DIR/SHA256SUMS.txt"
