"""One thing that was copied, as a line of JSON for Clipboard.qml. `wl-paste --watch` runs it with the text on stdin.

What a password manager copies is marked, and is left alone; learned from Omarchy's capture.sh."""
import json, os, subprocess, sys

LONGEST = 1_000_000
if os.environ.get("CLIPBOARD_STATE", "data") != "data": sys.exit()
kinds = subprocess.run(["wl-paste", "--list-types"], capture_output=True, text=True, timeout=1).stdout.split()
if "x-kde-passwordManagerHint" in kinds: sys.exit()
text = sys.stdin.buffer.read(LONGEST + 1).decode("utf-8", "replace")
if text.strip() and len(text) <= LONGEST: print(json.dumps(text))
