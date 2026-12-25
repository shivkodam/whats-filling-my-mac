#!/bin/sh
# Checks the code, builds the app, and puts it in ~/Applications.
# Run this after changing anything:
#
#   ./make-app.sh          check, build and install
#   ./make-app.sh --zip    check and build dist/whats-filling-my-mac.zip, for a release
set -eu
cd "$(dirname "$0")"

name="What's Filling My Mac.app"
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' src/order.blood)

blood pkg fetch
blood check
blood test
./tools/try-to-cheat.sh

new=$(mktemp -d)
trap 'rm -rf "$new"' EXIT
app="$new/$name"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp app/Info.plist "$app/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$version" "$app/Contents/Info.plist"
cp app/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp -R app/licenses "$app/Contents/Resources/licenses"
cp LICENSE "$app/Contents/Resources/licenses/LICENSE.txt"
blood build -o "$app/Contents/MacOS/whats-filling-my-mac"
./tools/check-app.sh "$app/Contents/MacOS/whats-filling-my-mac"
codesign --force --sign - "$app"

if [ "${1:-}" = "--zip" ]; then
    mkdir -p dist
    rm -f dist/whats-filling-my-mac.zip dist/whats-filling-my-mac.zip.sha256
    ditto -c -k --keepParent "$app" dist/whats-filling-my-mac.zip
    (cd dist && shasum -a 256 whats-filling-my-mac.zip > whats-filling-my-mac.zip.sha256)
    echo "Ready: dist/whats-filling-my-mac.zip (version $version)"
else
    mkdir -p "$HOME/Applications"
    rm -rf "$HOME/Applications/$name"
    mv "$app" "$HOME/Applications/"
    echo "Ready: ~/Applications/$name (version $version)"
fi
