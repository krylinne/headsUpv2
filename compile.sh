#!/bin/bash
set -e

APP_NAME="headsUpv2"
BUNDLE_ID="com.krylinne.headsupv2"
SIGNING_IDENTITY="Apple Development: johnny_wang_wanghongye316998@outlook.com (9T2465C256)"
INSTALL_DIR="/Applications"

swift build -c release

rm -rf "${APP_NAME}.app"
mkdir -p "${APP_NAME}.app/Contents/MacOS"
cp ".build/release/${APP_NAME}" "${APP_NAME}.app/Contents/MacOS/${APP_NAME}"
cp Info.plist "${APP_NAME}.app/Contents/Info.plist"

codesign --force --options runtime --timestamp=none \
  --sign "${SIGNING_IDENTITY}" \
  "${APP_NAME}.app"

echo "Built and signed ${APP_NAME}.app"

# kill any running instance before replacing
pkill "${APP_NAME}" 2>/dev/null || true

# install to /Applications, replacing any previous copy
rm -rf "${INSTALL_DIR}/${APP_NAME}.app"
cp -R "${APP_NAME}.app" "${INSTALL_DIR}/"

echo "Installed to ${INSTALL_DIR}/${APP_NAME}.app"