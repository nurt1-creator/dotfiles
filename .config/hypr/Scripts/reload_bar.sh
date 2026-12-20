#!/usr/bin/env bash
# Restarts the Quickshell bar (Super+Shift+W).
pkill -x qs
while pgrep -x qs >/dev/null; do sleep 0.1; done
qs -d >/dev/null 2>&1
