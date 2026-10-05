#!/bin/bash
set -e

APP_NAME="headsUpv2"
BUNDLE_ID="com.krylinne.headsupv2"
SIGNING_IDENTITY="krylinne"
INSTALL_DIR="/Applications"

swift build -c release

rm -rf "${APP_NAME}.app"
mkdir -p "${APP_NAME}.app/Contents/MacOS"
mkdir -p "${APP_NAME}.app/Contents/Resources"

cp ".build/release/${APP_NAME}" "${APP_NAME}.app/Contents/MacOS/${APP_NAME}"
cp Info.plist "${APP_NAME}.app/Contents/Info.plist"

# --- NATIVE LIQUID GLASS ICON COMPILATION ---
if [ -d "icon.icon" ]; then
    echo "Compiling Liquid Glass icon..."
    
    # Create a temporary directory for actool output
    TMP_ICON_DIR=$(mktemp -d)
    
    # Use actool to compile the .icon file into Assets.car
    # Note: We use a low deployment target to avoid SDK warnings, 
    # but the OS itself will decide if it can render the Liquid Glass effect.
    xcrun actool \
        --compile "$TMP_ICON_DIR" \
        --platform macosx \
        --minimum-deployment-target 10.12 \
        --app-icon icon \
        --output-partial-info-plist "$TMP_ICON_DIR/partial.plist" \
        "icon.icon" > /dev/null
    
    # Move the generated Assets.car into the app bundle
    if [ -f "$TMP_ICON_DIR/Assets.car" ]; then
        cp "$TMP_ICON_DIR/Assets.car" "${APP_NAME}.app/Contents/Resources/Assets.car"
        
        # Add the modern CFBundleIconName key (NOT CFBundleIconFile)
        /usr/libexec/PlistBuddy -c "Add :CFBundleIconName string icon" \
            "${APP_NAME}.app/Contents/Info.plist" 2>/dev/null || \
        /usr/libexec/PlistBuddy -c "Set :CFBundleIconName icon" \
            "${APP_NAME}.app/Contents/Info.plist"
        
        echo "Liquid Glass icon compiled and added to Info.plist."
    else
        echo "Error: actool failed to produce Assets.car" >&2
        rm -rf "$TMP_ICON_DIR"
        exit 1
    fi
    
    # Clean up
    rm -rf "$TMP_ICON_DIR"
else
    echo "Warning: icon.icon not found. Skipping icon compilation."
fi
# ---------------------------------------------

# Codesign must happen AFTER the icon is added
codesign --force --options runtime --timestamp=none \
  --entitlements "headsUpv2.entitlements" \
  --sign "${SIGNING_IDENTITY}" \
  "${APP_NAME}.app"

echo "Built and signed ${APP_NAME}.app"

# kill any running instance before replacing
pkill "${APP_NAME}" 2>/dev/null || true

# install to /Applications, replacing any previous copy
rm -rf "${INSTALL_DIR}/${APP_NAME}.app"
cp -R "${APP_NAME}.app" "${INSTALL_DIR}/"

echo "Installed to ${INSTALL_DIR}/${APP_NAME}.app"

defaults write com.krylinne.headsupv2 hasOnboarded -bool false
tccutil reset All com.krylinne.headsupv2

echo "Reinitialized defaults & permissions"

# --- DMG PACKAGING ---
echo "Packaging DMG..."

DMG_WORK=$(mktemp -d)
DMG_STAGE="${DMG_WORK}/stage"
mkdir -p "${DMG_STAGE}"

cp -R "${APP_NAME}.app" "${DMG_STAGE}/"
cp -R "README.txt" "${DMG_STAGE}/"
ln -s /Applications "${DMG_STAGE}/Applications"

rm -f "${APP_NAME}.dmg"

diskutil image create from "${DMG_STAGE}" \
  --volumeName "${APP_NAME}" \
  --format UDZO \
  "${APP_NAME}.dmg" \
  > /dev/null

rm -rf "${DMG_WORK}"

echo "Packaged ${APP_NAME}.dmg"
# ---------------------------------------------