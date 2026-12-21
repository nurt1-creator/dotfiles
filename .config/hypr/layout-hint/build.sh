#!/usr/bin/env bash
# Builds layout-hint into ~/.local/bin
set -e
cd "$(dirname "$0")"
out="$HOME/.local/bin"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out"
wayland-scanner client-header input-method-unstable-v2.xml "$tmp/input-method.h"
wayland-scanner private-code input-method-unstable-v2.xml "$tmp/input-method.c"
gcc -O2 -Wall -I"$tmp" layout-hint.c "$tmp/input-method.c" -o "$out/layout-hint" \
    $(pkg-config --cflags --libs wayland-client pangocairo) -lm
