"""Follows the server's own "next address" from the one in server.json and writes the last one that answers."""
import json
import re
import sys
import urllib.request


def ask(address):
    req = urllib.request.Request(f"{address}/api/v1/server", headers={"User-Agent": "rbc-app-build"})
    with urllib.request.urlopen(req, timeout=20) as res:
        return json.load(res).get("next")


def last(start, ask=ask):
    here = start
    for _ in range(3):
        try:
            following = ask(here)
            if not following:
                break
            if not re.fullmatch(r"https://[a-z0-9.-]+\.[a-z][a-z0-9-]+", following):
                break
            ask(following)
        except Exception as e:  # an address that does not answer is never written
            print(f"{here}: {e}")
            break
        here = following
    return here


if __name__ == "__main__":
    path = sys.argv[1]
    with open(path) as f:
        now = json.load(f)["address"]
    new = last(now)
    print(now, "->", new)
    if new != now:
        with open(path, "w") as f:
            f.write(json.dumps({"address": new}) + "\n")
