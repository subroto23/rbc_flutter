"""Writes version.json, which the app reads to decide whether it must update."""
import json
import os
import sys

folder, name, code, base = sys.argv[1:]
files = {}
for abi in ("arm64-v8a", "armeabi-v7a"):
    file = f"rbc-app-{abi}.apk"
    files[abi] = {"url": f"{base}/{file}", "size": os.path.getsize(os.path.join(folder, file))}
# minVersionCode = this build: every older app has to update before it can be used.
print(json.dumps({"versionName": name, "versionCode": int(code), "minVersionCode": int(code), "files": files}, indent=2))
