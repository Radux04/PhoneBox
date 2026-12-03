#!/usr/bin/env bash
# package-release.sh KEY OUTDIR: the universal, signed zip of the version in build-app.sh, for a "mac-v<version>" release.
# Upload the .zip, .sig and .sha256; the app ignores a release without a valid .sig.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
key="$1"; out="$2"
"$here/build-app.sh"
swift build -c release --package-path "$here" --arch x86_64 --scratch-path "$here/.build/x86"
intel="$(swift build -c release --package-path "$here" --arch x86_64 --scratch-path "$here/.build/x86" --show-bin-path)/PhoneBoxMac"
mkdir -p "$out"; rm -rf "$out/PhoneBox Native.app"
cp -R "$here/../dist/PhoneBox Native.app" "$out/"
app="$out/PhoneBox Native.app"; bin="$app/Contents/MacOS/PhoneBoxMac"
lipo -create "$bin" "$intel" -output "$bin.new"; mv "$bin.new" "$bin"; chmod 755 "$bin"
strip -S "$bin"
cp "$here/../LICENSE" "$app/Contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
[ "$(lipo -archs "$bin" | wc -w | tr -d ' ')" = 2 ]
"$bin" --self-test
version="$(defaults read "$app/Contents/Info" CFBundleShortVersionString)"
zip="PhoneBox-Native-$version-macos.zip"
cd "$out"
rm -f "$zip"; ditto -c -k --keepParent --norsrc "PhoneBox Native.app" "$zip"
shasum -a 256 "$zip" > "$zip.sha256"
swift "$here/update-key.swift" sign "$key" "$version" "$zip" > "$zip.sig"
echo "$out/$zip"
