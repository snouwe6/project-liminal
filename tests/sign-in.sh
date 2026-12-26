#!/usr/bin/env bash
# Is there always a way to sign in? With programs that only pretend: tests/sign-in.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) bad=0
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir "$work/bin" "$work/run"; export PATH=$work/bin:$PATH XDG_RUNTIME_DIR=$work/run LIMINAL_WAIT=1 DID=$work/did
pretend() { printf '#!/bin/sh\n%s\n' "$2" > "$work/bin/$1"; chmod +x "$work/bin/$1"; }
pretend agreety 'echo "text $*" >> "$DID"'
pretend systemd-cat 'while [ "$1" != -- ]; do shift; done; shift; exec "$@"'
pretend dbus-run-session 'shift; exec "$@"'
pretend umbriel 'case "$1" in msg) exit ;; esac; while [ "$1" != -s ]; do shift; done; exec sh -c "$2"'
try() { # what the screen does, what must have happened
  pretend qs "$2"; : > "$DID"
  "$here/../system/usr/lib/liminal/sign-in" >/dev/null 2>&1 || true
  if [ "$(cat "$DID")" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1"; echo "  wanted: $3"; echo "  got:    $(cat "$DID")"; bad=1; fi
}
text="text --cmd start-umbriel"
try "drawn, and somebody signed in" 'touch "$XDG_RUNTIME_DIR/sign-in-shown"; sleep 1.5' ""
try "the screen crashes: text" 'touch "$XDG_RUNTIME_DIR/sign-in-shown"; exit 1' "$text"
try "never appears: text" 'exec sleep 30' "$text"
pretend umbriel 'exit 1'
try "no graphics at all: text" 'exit 1' "$text"
exit $bad
