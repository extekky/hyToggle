#!/bin/bash
set -e

APP_NAME="vpnBar"
APP_DIR="$HOME/projects/vpnBar/$APP_NAME.app/Contents"

# Собираем
cd ~/projects/vpnBar
swift build -c release

# Создаём структуру
mkdir -p "$APP_DIR/MacOS"
mkdir -p "$APP_DIR/Resources"

# Копируем бинарник
cp .build/release/$APP_NAME "$APP_DIR/MacOS/$APP_NAME"

# Создаём Info.plist
cat > "$APP_DIR/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleName</key>
    <string>vpnBar</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.vpnBar</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>vpnBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "✅ Built: ~/projects/vpnBar/$APP_NAME.app"
echo "👉 Copy to Applications:"
echo "   cp -r ~/projects/vpnBar/$APP_NAME.app /Applications/"
