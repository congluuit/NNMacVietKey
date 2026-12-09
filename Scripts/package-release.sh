#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
version="${1:?Pass the release version, for example 0.3.0}"
for plist in Resources/Info.plist Resources/LauncherInfo.plist; do
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" == "$version" ]]
done
[[ "$(/usr/bin/uname -m)" == arm64 ]]
: "${NANO_UPDATE_SIGNING_KEY:?The release signing key is required}"
./Scripts/build-app.sh
release="$PWD/dist/release"
mkdir -p "$release"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "dist/NANO MacVietKey.app" "$stage/NANO MacVietKey.app"
ditto "dist/Launcher/NANO MacVietKey.app" "$stage/Launcher/NANO MacVietKey.app"
archive="$release/NANO-MacVietKey-arm64.zip"
temporary_archive="$stage.zip"
trap 'rm -rf "$stage"; rm -f "$temporary_archive"' EXIT
/usr/bin/ditto -c -k --sequesterRsrc "$stage" "$temporary_archive"
mv "$temporary_archive" "$archive"
swift Scripts/sign-update.swift sign "$version" "$archive"
printf '%s\n' "$release"
