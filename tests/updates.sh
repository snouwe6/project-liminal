# shellcheck shell=bash disable=SC2154
# The shell follows an update, with programs that only pretend. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/updates.sh
set +e; bad=0
is() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
pretend() { printf '#!/bin/sh\n%s\n' "$2" > "$work/bin/$1"; chmod +x "$work/bin/$1"; }
ask() { qs -p "$repo/shell" ipc call updates "$@"; }
now() { ask state | jq -r ".$1"; }
look() { ask look; sleep 1; }

pretend checkupdates 'exit 2'; look; is "nothing new" "$(now summary)" "Up to date"
pretend checkupdates 'echo "bash 1 -> 2"; echo "linux-cachyos 7.4 -> 7.5"'; look
is "something new" "$(now status) $(now summary)" "available 2 updates"
liminal settings updates; sleep 1.2; picture updates
pretend checkupdates 'exit 1'; look; is "offline: keeps what it knew" "$(now waiting)" 2
liminal settings; sleep 0.5
pretend checkupdates 'echo "bash 1 -> 2"'
pretend sudo 'sleep 2; exit ${SUDO_SAYS:-0}'
update() { bash "$repo/system/usr/lib/liminal/update" <<<y >/dev/null 2>&1; }
SUDO_SAYS=1 update & sleep 1.2; is "follows it" "$(now status)" "updating"; picture updating; wait $!
sleep 0.3; is "failed: still there to do" "$(now status)" "available"
update; sleep 0.3; is "done" "$(now status | grep -cE '^(complete|restart)$') $(now waiting)" "1 0"; picture updated
[ $bad = 0 ] && echo "ok   updates" || exit 1
