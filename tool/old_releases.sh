#!/usr/bin/env bash
# Prints the releases that can go: every test build, and all published builds except the newest two.
set -euo pipefail
tags=$(gh release list --limit 100 --json tagName --jq '.[].tagName')
{ grep -E '^test(-[0-9]+)?$' <<<"$tags" || true; }
{ grep -E '^build-[0-9]+$' <<<"$tags" || true; } | sort -t- -k2,2nr | tail -n +3
