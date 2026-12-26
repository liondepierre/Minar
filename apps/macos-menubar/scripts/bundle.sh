#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP_VERSION="$(sed -n 's/.*private let appVersion = "\([^"]*\)".*/\1/p' Sources/Minar/Minar.swift | head -n1)"
if [ -z "$APP_VERSION" ]; then
    echo "Error: could not read appVersion from Sources/Minar/Minar.swift" >&2
    exit 1
fi

DMG_TEMP="/tmp/minar_temp_$$.dmg"
DISK_DEV=""

cleanup() {
    if [ -n "$DISK_DEV" ]; then
        hdiutil detach "$DISK_DEV" -force > /dev/null 2>&1 || true
    fi
    rm -f "$DMG_TEMP"
}
trap cleanup EXIT

echo "Compiling Universal binary (Apple Silicon + Intel) v$APP_VERSION..."
swift build -c release --arch arm64 --arch x86_64
BIN_PATH="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

APP_DIR="build/Minar.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

cp "$BIN_PATH/Minar" "$APP_DIR/Contents/MacOS/Minar"
chmod +x "$APP_DIR/Contents/MacOS/Minar"

# Copy App Icon
if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

cat << EOF > "$APP_DIR/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Minar</string>
    <key>CFBundleIdentifier</key>
    <string>com.user.Minar</string>
    <key>CFBundleName</key>
    <string>Minar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$APP_VERSION</string>
    <key>CFBundleVersion</key>
    <string>$APP_VERSION</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

echo "Signing app with local ad-hoc certificate..."
codesign --force --deep -s - "$APP_DIR"
codesign --verify --deep --strict "$APP_DIR"

echo "Creating distribution zip..."
rm -f build/Minar.zip
ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" build/Minar.zip

echo "Generating themed DMG installer..."
if [ ! -f "Resources/dmg_background.png" ]; then
    swift scripts/generate_dmg_background.swift
fi

rm -f "$DMG_TEMP"
hdiutil create -size 60m -volname "Minar" -fs HFS+ -ov "$DMG_TEMP" > /dev/null
ATTACH_OUTPUT=$(hdiutil attach "$DMG_TEMP" -nobrowse -noverify -noautoopen)
DISK_DEV=$(echo "$ATTACH_OUTPUT" | awk '/\/Volumes\// {print $1}')
MOUNT_DIR=$(echo "$ATTACH_OUTPUT" | sed -n 's/.*\(\/Volumes\/.*\)/\1/p')

cp -R "$APP_DIR" "$MOUNT_DIR/"
ln -s /Applications "$MOUNT_DIR/Applications"
mkdir -p "$MOUNT_DIR/.background"
cp Resources/dmg_background.png "$MOUNT_DIR/.background/background.png"
chflags hidden "$MOUNT_DIR/.background"

# Style the Finder window to compact 540x340 Navy theme
osascript -e "
tell application \"Finder\"
  tell disk \"$(basename "$MOUNT_DIR")\"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {450, 220, 990, 560}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 84
    set background picture of viewOptions to file \".background:background.png\"
    set position of item \"Minar.app\" of container window to {135, 170}
    set position of item \"Applications\" of container window to {405, 170}
    try
      set position of item \".background\" of container window to {1500, 1500}
    end try
    update without registering applications
    delay 1
    close
  end tell
end tell" > /dev/null 2>&1 || true

sync
sleep 2
hdiutil detach "$DISK_DEV" -force > /dev/null 2>&1 || true
DISK_DEV=""
sleep 1

rm -f build/Minar.dmg
hdiutil convert "$DMG_TEMP" -format UDZO -imagekey zlib-level=9 -o build/Minar.dmg > /dev/null

echo "Done! App built: $APP_DIR (v$APP_VERSION)"
echo "Distribution archive: build/Minar.zip"
echo "Distribution disk image: build/Minar.dmg"
