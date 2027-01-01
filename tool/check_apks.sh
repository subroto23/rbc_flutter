#!/usr/bin/env bash
# Stops a release that phones could not install over the app they already have.
# Usage: tool/check_apks.sh <folder> <version code>
set -euo pipefail
dir=$1 code=$2
tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 | sort -V | tail -1)
want=$(tr -d ' :\n\r' < android/app/release-cert-sha256.txt | tr 'A-F' 'a-f')
for abi in arm64-v8a armeabi-v7a; do
  apk="$dir/rbc-app-$abi.apk"
  got=$("$tools/apksigner" verify --print-certs "$apk" | sed -nE 's/.*certificate SHA-256 digest: ([0-9a-f]+).*/\1/p' | sort -u)
  [ "$got" = "$want" ] || { echo "::error::$apk is signed with $got, expected $want"; exit 1; }
  info=$("$tools/aapt2" dump badging "$apk")
  grep -q "^package: name='com.rbc15.rbc' versionCode='$code'" <<< "$info" || { echo "::error::$apk has the wrong package or version code"; exit 1; }
  abis=$(unzip -Z1 "$apk" | sed -nE 's#^lib/([^/]+)/.*#\1#p' | sort -u)
  [ "$abis" = "$abi" ] || { echo "::error::$apk contains code for: $abis"; exit 1; }
  echo "$apk ok"
done
