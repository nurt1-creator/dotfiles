#!/usr/bin/env bash
# Перезапускает бар на Quickshell (Super+Shift+W).
pkill -x qs
while pgrep -x qs >/dev/null; do sleep 0.1; done
qs -d >/dev/null 2>&1
