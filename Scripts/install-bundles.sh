#!/bin/bash
set -euo pipefail

payload="$1"
input="$2"
launcher="$3"
old_pid="${4:-}"
version="$5"
failure_file="${6:-}"
name="NANO MacVietKey.app"
input_source="$payload/$name"
launcher_source="$payload/Launcher/$name"
input_dir="$(dirname "$input")"
launcher_dir="$(dirname "$launcher")"
app_input="vn.nano.inputmethod.MacVietKey"
app_launcher="vn.nano.MacVietKey.Launcher"
previous_input=0
previous_launcher=0
new_input=0
new_launcher=0
committed=0
input_stage=""
launcher_stage=""

verify() {
    local candidate="$1" identity="$2" plist
    plist="$candidate/Contents/Info.plist"
    [[ -d "$candidate" && ! -L "$candidate" ]]
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" == "$identity" ]]
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")" == "$version" ]]
    /usr/bin/codesign --verify --deep --strict "$candidate"
}

cleanup() {
    local result=$?
    trap - EXIT
    set +e
    if (( !committed )); then
        (( !new_launcher )) || mv "$launcher" "$launcher_stage/failed.app"
        (( !previous_launcher )) || mv "$launcher_stage/previous.app" "$launcher"
        (( !new_input )) || mv "$input" "$input_stage/failed.app"
        (( !previous_input )) || mv "$input_stage/previous.app" "$input"
        if [[ -n "$failure_file" ]]; then
            printf 'Không cài được bản %s. Hãy kiểm tra quyền ghi hai thư mục cài đặt rồi thử lại.\n' "$version" > "$failure_file"
        fi
        if [[ -n "$old_pid" && -d "$input" ]]; then
            /usr/bin/open -g "$input" || true
        fi
    fi
    if (( committed || (!previous_input && !previous_launcher) )); then
        [[ -z "$input_stage" ]] || rm -rf "$input_stage"
        [[ -z "$launcher_stage" ]] || rm -rf "$launcher_stage"
    fi
    if [[ -n "$old_pid" && -n "${TMPDIR:-}" && "$payload" == "${TMPDIR%/}"/nano-update-*/payload ]]; then
        rm -rf "$(dirname "$payload")"
    fi
    exit "$result"
}

trap cleanup EXIT
if [[ -n "$old_pid" ]]; then
    [[ "$old_pid" =~ ^[0-9]+$ && "$old_pid" -gt 1 ]]
    for (( attempt=0; attempt<150; attempt++ )); do
        if ! kill -0 "$old_pid" 2>/dev/null; then break; fi
        /bin/sleep 0.1
    done
    if kill -0 "$old_pid" 2>/dev/null; then exit 1; fi
fi

verify "$input_source" "$app_input"
verify "$launcher_source" "$app_launcher"
input_stage="$(mktemp -d "$input_dir/.nano-install.XXXXXX")"
launcher_stage="$(mktemp -d "$launcher_dir/.nano-install.XXXXXX")"
/usr/bin/ditto "$input_source" "$input_stage/new.app"
/usr/bin/ditto "$launcher_source" "$launcher_stage/new.app"
if [[ -e "$input" ]]; then
    mv "$input" "$input_stage/previous.app"
    previous_input=1
fi
if [[ -e "$launcher" ]]; then
    mv "$launcher" "$launcher_stage/previous.app"
    previous_launcher=1
fi
mv "$input_stage/new.app" "$input"
new_input=1
mv "$launcher_stage/new.app" "$launcher"
new_launcher=1
/usr/bin/open -g "$input"
committed=1
