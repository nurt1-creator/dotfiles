#!/usr/bin/env bash
# Downloads a wallpaper for the wallpaper picker. Leaves no partial files,
# also when it is stopped halfway.
#
#   fetch-wall.sh URL image.jpg          - an image
#   fetch-wall.sh --live URL image.jpg   - a video: saved as image.mp4, and its
#                                          first frame becomes image.jpg

live=0
[ "$1" = "--live" ] && { live=1; shift; }
url="$1"
image="$2"
video="${image%.*}.mp4"
part="$image.part"

[ -s "$image" ] && { ((!live)) || [ -s "$video" ]; } && exit 0
mkdir -p "${image%/*}"

trap 'rm -f "$part" "$part.jpg"' EXIT
trap 'kill "$pid" 2>/dev/null; exit 1' TERM INT

curl -fsSL --proto "=https" --connect-timeout 10 --max-time 180 -o "$part" "$url" &
pid=$!
wait "$pid" || exit 1

if ((live)); then
    # Fails when the site sent something other than a video
    ffmpeg -v error -y -i "$part" -frames:v 1 -update 1 -q:v 2 "$part.jpg" </dev/null || exit 1
    mv "$part" "$video" && mv "$part.jpg" "$image"
else
    mv "$part" "$image"
fi
