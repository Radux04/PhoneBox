#!/usr/bin/env bash
# Builds dist/PhoneBox Native.app (ad-hoc signed). Needs only the Xcode command line tools.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
app="$here/../dist/PhoneBox Native.app"
swift build -c release --package-path "$here"
bin="$(swift build -c release --package-path "$here" --show-bin-path)/PhoneBoxMac"
"$bin" --self-test
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/PhoneBoxMac"
cp "$here/Sources/PhoneBoxMac/Resources/config.json" "$here/../agent/PhoneBox.Agent/templates.json" "$here/../agent/PhoneBox.Agent/widgets.json" "$here/../packaging/macos/PhoneBox.icns" "$app/Contents/Resources/"
cp -R "$here/../android/app/src/main/assets/www" "$app/Contents/Resources/www" # for the editor's preview
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>net.oxog.phonebox.native</string>
  <key>CFBundleName</key><string>PhoneBox Native</string>
  <key>CFBundleExecutable</key><string>PhoneBoxMac</string>
  <key>CFBundleIconFile</key><string>PhoneBox</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.9</string>
  <key>CFBundleVersion</key><string>10</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>NSAppleEventsUsageDescription</key><string>PhoneBox mostra e controlla la musica di Spotify e Music dal telefono.</string>
  <key>NSCalendarsFullAccessUsageDescription</key><string>PhoneBox mostra i prossimi eventi sul telefono.</string>
  <key>LSUIElement</key><true/>
</dict></plist>
P
codesign --force --sign - "$app"
echo "$app"
