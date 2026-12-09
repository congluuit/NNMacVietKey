#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app/Contents/Developer ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

swift build -c release --product NanoMacVietKey
binary_dir="$(swift build -c release --show-bin-path)"
target="$PWD/dist/NANO MacVietKey.app"
launcher_target="$PWD/dist/Launcher/NANO MacVietKey.app"
mkdir -p dist/Launcher
staging="$(mktemp -d "$PWD/dist/.nano-build.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
bundle="$staging/NANO MacVietKey.app"
launcher="$staging/Launcher/NANO MacVietKey.app"

mkdir -p "$bundle/Contents/MacOS"
install -m 755 "$binary_dir/NanoMacVietKey" "$bundle/Contents/MacOS/NanoMacVietKey"
install -m 644 Resources/Info.plist "$bundle/Contents/Info.plist"
Scripts/build-icons.sh Resources/Artwork/nano-n-keyboard.png "$bundle/Contents/Resources"
/usr/bin/ditto Resources/Artwork/HUD "$bundle/Contents/Resources/HUD"
/usr/bin/ditto Resources/Artwork/MotionIcons "$bundle/Contents/Resources/MotionIcons"
install -m 755 Scripts/install-bundles.sh "$bundle/Contents/Resources/install-bundles.sh"
/usr/bin/plutil -lint "$bundle/Contents/Info.plist"
/usr/bin/codesign --sign - "$bundle"
/usr/bin/codesign --verify --strict "$bundle"
"$bundle/Contents/MacOS/NanoMacVietKey" --smoke-test

mkdir -p "$launcher/Contents/MacOS" "$launcher/Contents/Resources"
install -m 755 "$binary_dir/NanoMacVietKey" "$launcher/Contents/MacOS/NanoMacVietKey"
install -m 644 Resources/LauncherInfo.plist "$launcher/Contents/Info.plist"
install -m 644 "$bundle/Contents/Resources/NanoApp.icns" "$launcher/Contents/Resources/NanoApp.icns"
/usr/bin/ditto Resources/Artwork/HUD "$launcher/Contents/Resources/HUD"
/usr/bin/ditto Resources/Artwork/MotionIcons "$launcher/Contents/Resources/MotionIcons"
/usr/bin/plutil -lint "$launcher/Contents/Info.plist"
/usr/bin/codesign --sign - "$launcher"
/usr/bin/codesign --verify --strict "$launcher"

replace_bundle() {
    local source="$1" destination="$2" previous="$3"
    if [[ -e "$destination" ]]; then
        mv "$destination" "$previous"
    fi
    if ! mv "$source" "$destination"; then
        if [[ -e "$previous" ]]; then
            mv "$previous" "$destination"
        fi
        return 1
    fi
}

replace_bundle "$bundle" "$target" "$staging/previous-input-method.app"
replace_bundle "$launcher" "$launcher_target" "$staging/previous-launcher.app"
printf '%s\n' "$target" "$launcher_target"
