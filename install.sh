#!/bin/sh
# Installs What's Filling My Mac:
#
#   curl -fsSL https://raw.githubusercontent.com/shivkodam/whats-filling-my-mac/main/install.sh | sh
#
# It downloads the latest release from this project's GitHub page, checks that the download is
# complete, and puts the app in the Applications folder inside your home folder. It never needs a
# password. To remove the app, drag it to the Trash.
set -eu

page=https://github.com/shivkodam/whats-filling-my-mac
name="What's Filling My Mac.app"
id=io.github.shivkodam.whats-filling-my-mac

stop() { echo "$1" >&2; exit 1; }

main() {
    [ "$(uname -s)" = Darwin ] || stop "This app is only for Macs."
    [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ] ||
        stop "This app needs a Mac with an Apple chip (M1 or newer)."
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || stop "This app needs macOS 15 or newer."

    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    echo "Downloading..."
    for file in whats-filling-my-mac.zip whats-filling-my-mac.zip.sha256; do
        curl -fsSL "$page/releases/latest/download/$file" -o "$work/$file" ||
            stop "The download did not work. You can also get it from $page/releases"
    done
    (cd "$work" && shasum -a 256 -c whats-filling-my-mac.zip.sha256 >/dev/null) ||
        stop "The download was damaged. Please try again."
    ditto -x -k "$work/whats-filling-my-mac.zip" "$work/new"
    codesign --verify --strict "$work/new/$name" 2>/dev/null || stop "The download was damaged. Please try again."

    place="$HOME/Applications/$name"
    if [ -e "$place" ]; then
        # Only ever replace an older copy of this same app.
        [ "$(plutil -extract CFBundleIdentifier raw "$place/Contents/Info.plist" 2>/dev/null)" = "$id" ] ||
            stop "There is already something else called \"$name\" in $HOME/Applications. Please move it first."
        mv "$place" "$work/old"
    fi
    mkdir -p "$HOME/Applications"
    mv "$work/new/$name" "$place"

    version=$(plutil -extract CFBundleShortVersionString raw "$place/Contents/Info.plist")
    echo "Installed version $version in $HOME/Applications."
    echo "Open it with Spotlight (Command-Space, then type \"filling\"), or with:"
    echo
    echo "  open \"$place\""
}

# Everything is inside main, so that half a download of this file does nothing.
main
