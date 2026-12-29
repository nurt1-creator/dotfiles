#!/usr/bin/env bash
# Installs Spotify Soloist to ~/.local/bin, or updates it when the installed build is
# older than 30 days (builds stop working after 90). Run weekly by soloist-update.timer.
set -euo pipefail
bin="$HOME/.local/bin/soloist"
url="https://soloist-builds.spotifycdn.com/soloist_release_x86_64.tar.gz"

# "soloist 2.1.1.20 build 1798567283 (20261229) ..." -> age in days
age() { local t; t=$("$1" --version | sed -n 's/.* build \([0-9]*\) .*/\1/p'); echo $((($(date +%s) - t) / 86400)); }

days=999
[[ -x $bin ]] && days=$(age "$bin")
((days < 30)) && { echo "Soloist is $days days old, no update needed"; exit 0; }

mkdir -p "${bin%/*}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp" "$bin.new"' EXIT
if ! curl -fsSL --proto "=https" --retry 3 --max-time 300 -o "$tmp/soloist.tar.gz" "$url" ||
   ! tar -xzf "$tmp/soloist.tar.gz" -C "$tmp" --no-same-owner soloist ||
   ! new=$(age "$tmp/soloist"); then
    ((days > 75 && days < 999)) && notify-send "Spotify" "Soloist could not be updated and stops working in $((90 - days)) days"
    echo "Update failed" >&2
    exit 1
fi
((new < days)) || { echo "No newer build yet"; exit 0; }

install -m 755 "$tmp/soloist" "$bin.new"
mv "$bin.new" "$bin"
echo "Installed: $("$bin" --version)"
# Do not interrupt the music; the new build is used from the next start then
if systemctl --user -q is-active soloist && ! "$bin" ctl now --json 2>/dev/null | grep -q '"playing"'; then
    systemctl --user restart soloist
fi
