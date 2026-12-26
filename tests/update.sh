#!/usr/bin/env bash
# "liminal update" with pretend programs around it: what it does, in which order, and what it
# does when something goes wrong. No root, changes nothing. The real thing runs in install.sh.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd) work=$(mktemp -d) bad=0; trap 'rm -rf "$work"' EXIT
lib=$here/../system/usr/lib/liminal
is() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "BAD  $1"; printf '  wanted: %s\n  got:    %s\n' "$3" "$2"; bad=1; fi; }
pretend() { printf '#!/bin/sh\n%s\n' "$2" > "$work/bin/$1"; chmod +x "$work/bin/$1"; }
mkdir -p "$work/bin" "$work/run" "$work/state"
export PATH=$work/bin:$PATH XDG_RUNTIME_DIR=$work/run DID=$work/did STATE=$work/state LOCK=$work/lock
status() { cat "$work/run/liminal-update" 2>/dev/null; }

# The person's half.
pretend sudo 'echo asked >> "$DID"; exit ${SUDO_SAYS:-0}'
pretend checkupdates 'echo "bash 5.3-1 -> 5.3-2"; echo "linux-cachyos 7.4-1 -> 7.5-1"'
person() { : > "$DID"; rm -f "$work/run/"*; bash "$lib/update" <<<"$1" > "$work/says" 2>&1; }
person n; is "no means no" "$(cat "$DID")$(status)" ""
is "names what matters with its version" "$(grep -c 'linux-cachyos.*7.5-1' "$work/says")" 1
person y; is "yes asks for the password once" "$(cat "$DID")" "asked"
is "the shell hears the end" "$(status | grep -cE '^(complete|restart)$')" 1
SUDO_SAYS=1 person y; is "a failure is called one" "$(status)" "failed"
pretend checkupdates 'exit 2'; person y; is "nothing new: asks nothing" "$(cat "$DID")" ""
pretend checkupdates 'exit 1'; person y; is "offline: says so" "$? $(grep -ci 'internet' "$work/says")" "1 1"
is "offline: asks nothing" "$(cat "$DID")" ""

# Programs from the AUR come after the system, with a question of their own.
pretend checkupdates 'echo "bash 5.3-1 -> 5.3-2"'
pretend paru 'case "$1" in -Qua) echo "strata-bin 1.5.0-1 -> 1.6.0-1" ;; *) echo "paru $1" >> "$DID" ;; esac'
person $'y\ny'; is "the AUR comes second" "$(xargs < "$DID")" "asked paru -Sua"
person $'y\nn'; is "and may wait" "$(xargs < "$DID")" "asked"
pretend checkupdates 'exit 2'; person y; is "or comes alone" "$(xargs < "$DID")" "paru -Sua"

# Root's half.
pretend before 'echo "before $*" >> "$DID"; exit ${KEEP_SAYS:-0}'
pretend pacman 'echo "pacman $1" >> "$DID"; case "$1" in -Suw) exit ${LOAD_SAYS:-0} ;; -Su) exit ${UPDATE_SAYS:-0} ;; esac'
pretend paccache 'exit 0'; pretend pgrep 'exit 1'
root() { : > "$DID"; INHIBITED=1 LIB=$work/bin bash "$lib/update-system" </dev/null > "$work/says" 2>&1; }
root; is "load, remember, then change" "$(xargs < "$DID")" "pacman -Sy pacman -Suw before keep pacman -Su"
is "finished leaves no mark" "$(ls "$STATE")" ""
LOAD_SAYS=1 root; is "a broken download changes nothing" "$(xargs < "$DID")" "pacman -Sy pacman -Suw"
is "and says so" "$(grep -c "Nothing was changed" "$work/says")" 1
KEEP_SAYS=1 root; is "no way back, no update" "$(xargs < "$DID")" "pacman -Sy pacman -Suw before keep"
UPDATE_SAYS=1 root; is "a half update is marked" "$(ls "$STATE")" "update-unfinished"
root; is "and never becomes the way back" "$(xargs < "$DID")" "pacman -Sy pacman -Suw pacman -Su"
touch "$LOCK"; root; is "another program at work: waits for the person" "$? $(cat "$DID")" "1 "
touch "$STATE/update-unfinished"; root; is "a lock left by a pulled cable is removed" "$? $(ls "$LOCK" 2>/dev/null)" "0 "
exit $bad
