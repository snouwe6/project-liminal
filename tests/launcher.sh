# shellcheck shell=bash disable=SC2154
# The launcher: one field, results once something is typed. Umbriel ignores shortcuts from a pretend
# keyboard, so Super + Space is pressed in tests/start.sh. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/launcher.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
state() { qs -p "$LIMINAL_SHELL" ipc call launcher state | jq -r "$1"; }
key() { wtype "$@"; sleep 0.25; } # wlrctl's typing reaches no window in Umbriel
open() { liminal launcher "$@"; sleep 0.5; }

[ "$(state .open 2>/dev/null)" = false ] || { echo "BAD  the shell does not answer"; grep -a ERROR "$out/shell.log"; exit 1; }

programs=$HOME/.local/share/applications
program() { printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\n%s\n' "$2" "$3" "${4:-}" > "$programs/$1.desktop"; }
program pretend-writer "Pretend Writer" "touch \"$out/with a space\"" "Path=$out"
program pretend-window "Pretend Window" "kitty --class pretend-window sleep 60"
program pretend-top "Pretend Top" "sh -c 'tty > $out/tty'" "Terminal=true"
program pretend-gone "Pretend Gone" "sh -c 'exit 0'"; sed -i 's/^Exec=.*/Exec=no-such-program/' "$programs/pretend-gone.desktop"
program copy-writer "Pretend Writer" "touch \"$out/with a space\"" # either may be the one that is kept
sleep 1.5; rm -f "$out/with a space" "$out/tty"

open; is "opens" "$(state .open)" true; is "nothing but the field" "$(state '.rows | length')" 0; picture launcher-empty
low=$(state .height)
key "pretend wr"
is "finds a new program, once" "$(state '[.rows[].title] | join(",")')" "Pretend Writer"
is "grows" "$(state ".height > $low")" true; picture launcher-one
key -k Return; sleep 0.8
is "Enter starts it, spaces and all" "$([ -e "$out/with a space" ] && echo yes)" yes
is "and closes" "$(state .open)" false

open "pretend win"; is "opens with a text" "$(state '.rows[0].title')" "Pretend Window"
key -k Return; sleep 1.5; kitty --class other --title "Letter to Vienna" sleep 60 >/dev/null 2>&1 & sleep 1.5
windows() { timeout 1 umbriel subscribe windows | head -1 | jq '[.data[] | select(.app_id == "pretend-window")] | length'; }
is "one window" "$(windows)" 1
open "pretend win"; is "says that it is open" "$(state '.rows[0].hint')" Open; key -k Return; sleep 1
is "comes forward instead of starting twice" "$(windows)" 1
is "and has the keyboard" "$(timeout 1 umbriel subscribe windows | head -1 | jq -r '.data[] | select(.active) | .app_id')" pretend-window
open "vienna"; is "finds a window by its title" "$(state '.rows[0].kind + " " + .rows[0].title')" "window Letter to Vienna"; key -k Return

open "pretend top"; key -k Return; sleep 2
is "a terminal program gets a terminal" "$(grep -c /dev/pts "$out/tty")" 1
open "pretend gone"; key -k Return; sleep 0.6
is "says when a program is missing" "$(qs -p "$LIMINAL_SHELL" ipc call notch state | jq -r .text)" "Pretend Gone"

open "pretend"; is "the last one used comes first" "$(state '.rows[0].title')" "Pretend Gone"; picture launcher-many
is "rows are large enough for a finger" "$(state '.rowHeight >= 44')" true
is "never more than seven" "$(state '.rows | length <= 7')" true
liminal launcher; sleep 0.4; is "the same command closes it" "$(state .open)" false

open "12*3,5"; is "sums" "$(state '.rows[0].title')" 42; picture launcher-sum; key -k Return
is "Enter copies the result" "$(wl-paste -n)" 42
open "wallp"; is "finds a settings page" "$(state '.rows[0].title')" Wallpaper; key -k Return; sleep 0.6; picture launcher-settings
liminal settings; sleep 0.4
open "restart"; key -k Return; is "restarting asks once more" "$(state '(.open | tostring) + " " + .rows[0].title')" "true Press Enter again to restart"
key -k Escape; is "Esc closes" "$(state .open)" false

open "set"; wlrctl pointer move -9000 -9000; wlrctl pointer move 200 700; sleep 0.2; wlrctl pointer click; sleep 0.4
is "a click beside it closes" "$(state .open)" false
kept=$HOME/.local/state/liminal/launcher.json; is "remembers what was picked" "$(jq -r '.picked["pretend win"]' "$kept")" pretend-window
[ $bad = 0 ] && echo "ok   launcher"
