# shellcheck shell=bash disable=SC2154
# What was copied can be found again, except what a password manager copied. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/clipboard.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
state() { qs -p "$LIMINAL_SHELL" ipc call launcher state | jq -r "$1"; }
copy() { wl-copy "$@"; sleep 0.5; }
copy "the first words"; copy $'two\nlines   of text'; copy "a third thing"
copy --sensitive "secret-from-a-manager"; copy "the first words"
liminal clipboard; sleep 0.6; picture clipboard
is "opens" "$(state .open)" true
is "newest first, each once, no secret" "$(state '[.rows[].title] | join("|")')" "the first words|a third thing|two lines of text"
wtype lines; sleep 0.4; is "typing searches" "$(state '[.rows[].title] | join("|")')" "two lines of text"
wtype -k Return; sleep 0.6; is "Enter copies it as it was" "$(wl-paste --no-newline)" $'two\nlines   of text'
is "and closes" "$(state .open)" false
liminal launcher third; sleep 0.5; is "the usual search does not show copies" "$(state '.rows | length')" 0; wtype -k Escape; sleep 0.3
is "nothing on the drive" "$(grep -rl "third thing" "$HOME" "$XDG_CONFIG_HOME" "$XDG_RUNTIME_DIR" 2>/dev/null | grep -c .)" 0
copy --clear; liminal clipboard; sleep 0.5; is "still there when the clipboard is empty" "$(state '.rows | length')" 3
[ $bad = 0 ] && echo "ok   clipboard" || exit 1
