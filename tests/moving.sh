# shellcheck shell=bash disable=SC2154
# Windows and workspaces dragged in the sidebar's map really move. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/moving.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
window() { umbriel windows --json | jq -r --arg t "$1" ".[] | select(.title == \$t) | $2"; }
place() { umbriel workspaces --json | jq -r --arg id "$(window "$1" .workspace)" '.[] | select(.id == $id) | .index'; }
move() { qs -p "$work/copy/shell/moving.qml" ipc call moving "$@"; sleep 0.8; }
mkdir "$work/copy"; cp -r "$repo/shell" "$work/copy/"; cp "$repo/tests/moving.qml" "$work/copy/shell/"
for name in first second; do kitty --title $name sh -c 'exec sleep 60' >/dev/null 2>&1 & sleep 0.7; done
qs -p "$work/copy/shell/moving.qml" >"$out/moving.log" 2>&1 & sleep 2.5
is "both in one place" "$(place first) $(place second)" "1 1"
move window "$(window second .id)"; is "a window to a new workspace" "$(move result) $(place first) $(place second)" "done 1 2"
move workspace; is "that workspace to the front" "$(move result) $(place first) $(place second)" "done 2 1"
move back "$(window first .id)"; is "and the other window to it, second in the row" "$(move result) $(place first) $(window first .column)" "done 1 1"
is "the shell is still there" "$(qs -p "$LIMINAL_SHELL" ipc call panel state >/dev/null 2>&1 && echo yes)" yes
[ $bad = 0 ] && echo "ok   moving" || exit 1
