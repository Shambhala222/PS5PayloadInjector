#!/bin/bash
set -e

APP_NAME="PS5 Payload Injector"
APP_BUNDLE="${APP_NAME}.app"
DMG_NAME="PS5_Payload_Injector_macOS_Silicon.dmg"
STAGING_DIR="DMG_Staging"

echo "=== Building Swift Binary for Apple Silicon (ARM64) ==="
xcrun swiftc -O \
    -target arm64-apple-macosx13.0 \
    -o PS5PayloadInjector_executable \
    Sources/PS5PayloadInjector/Models/InjectorState.swift \
    Sources/PS5PayloadInjector/Services/PayloadInjector.swift \
    Sources/PS5PayloadInjector/Views/ContentView.swift \
    Sources/PS5PayloadInjector/App.swift

echo "=== Assembling macOS .app Bundle ==="
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

mv PS5PayloadInjector_executable "${APP_BUNDLE}/Contents/MacOS/PS5PayloadInjector"
cp Info.plist "${APP_BUNDLE}/Contents/Info.plist"

if [ -f AppIcon.icns ]; then
    cp AppIcon.icns "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
    echo "AppIcon.icns packaged into App Bundle."
fi

chmod +x "${APP_BUNDLE}/Contents/MacOS/PS5PayloadInjector"

echo "=== Preparing DMG Staging Directory ==="
rm -rf "${STAGING_DIR}" "${DMG_NAME}"
mkdir -p "${STAGING_DIR}"

cp -R "${APP_BUNDLE}" "${STAGING_DIR}/"
ln -s /Applications "${STAGING_DIR}/Applications"

if [ -f AppIcon.icns ]; then
    cp AppIcon.icns "${STAGING_DIR}/.VolumeIcon.icns"
    if command -v SetFile >/dev/null 2>&1; then
        SetFile -a C "${STAGING_DIR}" || true
    fi
    echo "Custom Volume Icon attached to DMG staging."
fi

echo "=== Packaging Disk Image (.dmg) using hdiutil ==="
hdiutil create -volname "${APP_NAME}" \
    -srcfolder "${STAGING_DIR}" \
    -ov -format UDZO "${DMG_NAME}"

rm -rf "${STAGING_DIR}"

echo "=== BUILD SUCCESSFUL ==="
echo "App Bundle: ${APP_BUNDLE}"
echo "DMG File: ${DMG_NAME}"
