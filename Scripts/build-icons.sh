#!/bin/bash
set -euo pipefail

if [[ $# -ne 2 || ! -f "$1" ]]; then
    printf '%s\n' 'Cần đường dẫn PNG gốc và thư mục tài nguyên đích.' >&2
    exit 1
fi

artwork="$1"
resources="$2"
dimensions="$(/usr/bin/sips -g pixelWidth -g pixelHeight "$artwork")"
width="$(/usr/bin/awk '/pixelWidth:/ { print $2 }' <<< "$dimensions")"
height="$(/usr/bin/awk '/pixelHeight:/ { print $2 }' <<< "$dimensions")"
if [[ "$width" != "$height" || "$width" -lt 1024 ]]; then
    printf '%s\n' 'Biểu tượng gốc phải vuông và rộng ít nhất 1024 pixel.' >&2
    exit 1
fi

scratch="$(mktemp -d "${TMPDIR:-/tmp}/nano-icons.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT
iconset="$scratch/NanoApp.iconset"
mkdir -p "$iconset" "$resources"

for points in 16 32 128 256 512; do
    /usr/bin/sips -s format png -z "$points" "$points" "$artwork" \
        --out "$iconset/icon_${points}x${points}.png" >/dev/null
    retina=$((points * 2))
    /usr/bin/sips -s format png -z "$retina" "$retina" "$artwork" \
        --out "$iconset/icon_${points}x${points}@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns "$iconset" -o "$resources/NanoApp.icns"

/usr/bin/sips -s format tiff -s formatOptions lzw -s dpiHeight 72 -s dpiWidth 72 \
    "$iconset/icon_16x16.png" --out "$scratch/standard.tiff" >/dev/null
/usr/bin/sips -s format tiff -s formatOptions lzw -s dpiHeight 144 -s dpiWidth 144 \
    "$iconset/icon_16x16@2x.png" --out "$scratch/retina.tiff" >/dev/null
/usr/bin/tiffutil -cat "$scratch/standard.tiff" "$scratch/retina.tiff" \
    -out "$resources/NanoInputSource.tiff" >/dev/null
