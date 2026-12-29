#!/usr/bin/env bash
# Sets up the Spotify window (Super+G). Needs Spotify Premium. Safe to run again.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

"$here/soloist-update.sh"
mkdir -p "$HOME/.local/share/applications"
cp "$here/system/quickshell-spotify.desktop" "$HOME/.local/share/applications/"
systemctl --user link "$here"/system/soloist.service "$here"/system/soloist-update.{service,timer}
systemctl --user daemon-reload
systemctl --user enable --now soloist-update.timer

cat <<TEXT

Left to do once:
  1. Key for the player: https://developer.spotify.com/dashboard/soloist
       soloist setup-api-key
       systemctl --user enable --now soloist
     then choose "Quickshell" in the device list of the Spotify app on your phone (same network)
  2. Client ID for the window: https://developer.spotify.com/dashboard, "Create app",
     redirect URI http://127.0.0.1:8974/callback, Web API
       $here/spotify-auth.py login CLIENT_ID
TEXT
