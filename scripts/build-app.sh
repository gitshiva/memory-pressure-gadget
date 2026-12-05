#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="MemoryPressureGadget"
BUNDLE_ID="com.gitshiva.memory-pressure-gadget"
VERSION="${VERSION:-0.1.0}"
DIST_DIR="${ROOT_DIR}/dist"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
ZIP_PATH="${DIST_DIR}/${APP_NAME}-${VERSION}-macos.zip"

cd "${ROOT_DIR}"

EXTRA_FLAGS=()
if [[ -n "${SWIFTPM_FLAGS:-}" ]]; then
  # shellcheck disable=SC2206
  EXTRA_FLAGS=(${SWIFTPM_FLAGS})
fi

echo "Building release binaries..."
swift build ${EXTRA_FLAGS[@]+"${EXTRA_FLAGS[@]}"} -c release

BIN_DIR="$(swift build ${EXTRA_FLAGS[@]+"${EXTRA_FLAGS[@]}"} -c release --show-bin-path)"
APP_BIN="${BIN_DIR}/${APP_NAME}"
CLI_BIN="${BIN_DIR}/memory-pressure-gadget"

if [[ ! -x "${APP_BIN}" ]]; then
  echo "Missing built binary at ${APP_BIN}" >&2
  exit 1
fi

rm -rf "${APP_BUNDLE}" "${ZIP_PATH}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"

cp "${APP_BIN}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
if [[ -x "${CLI_BIN}" ]]; then
  cp "${CLI_BIN}" "${APP_BUNDLE}/Contents/MacOS/memory-pressure-gadget"
fi

cat > "${APP_BUNDLE}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Memory Pressure Gadget</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>26.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "Creating release archive..."
ditto -c -k --sequesterRsrc --keepParent "${APP_BUNDLE}" "${ZIP_PATH}"

echo "Built app bundle: ${APP_BUNDLE}"
echo "Built zip archive: ${ZIP_PATH}"
shasum -a 256 "${ZIP_PATH}"
