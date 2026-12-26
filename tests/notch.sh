# shellcheck shell=bash disable=SC2154
# The notch says what happens now, and is quiet again. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/notch.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
state() { qs -p "$LIMINAL_SHELL" ipc call notch state | jq -r "$1"; }
colour() { grim -s 1 -g "$1 1x1" -t ppm - | tail -c 3 | od -An -tx1 | tr -d ' \n'; }

[ -n "$(state .look 2>/dev/null)" ] || { echo "BAD  the shell does not answer"; grep -a ERROR "$out/shell.log"; exit 1; }
is "quiet after the start" "$(state .text)" ""
is "clear glass from the start" "$(state .look)" glass
rest=$(state .height); picture notch-rest

liminal say "Backup finished" "2 min"
most=0; for _ in $(seq 12); do w=$(state '.width | floor'); [ "$w" -gt "$most" ] && most=$w; done
sleep 0.4; end=$(state '.width | floor')
is "says it" "$(state .text)" "Backup finished"
is "moves without swinging past ($most, ends at $end)" "$((most <= end + end / 50 + 1))" 1
picture notch-glass
sleep 3; is "quiet again" "$(state .text)" ""; is "and small again" "$(state .height)" "$rest"

liminal say "First"; liminal say "Second"; is "the newest replaces" "$(state .text)" "Second"
liminal say "$(printf 'A very long line %.0s' $(seq 12))"; sleep 0.6
is "a long line stays inside" "$(state '.width <= 460')" true; picture notch-long

liminal say "Copying" 40%; sleep 0.6; is "a share draws a level" "$(state .level)" 0.4; picture notch-level

kitty sh -c 'ls --color=always -R "$0" | head -60; exec sleep 60' "$repo/shell" >/dev/null 2>&1 &
sleep 1.5
for look in glass black interface; do
  liminal notch $look; liminal say "Over a window" "$look"; sleep 0.7; picture "notch-$look-window"
  is "look $look" "$(state .look)" $look
  [ $look = black ] && is "black is #000000" "$(colour 720,3)" 000000
done
is "the look is kept" "$(jq -r .look "$XDG_CONFIG_HOME/liminal/notch.json")" interface
liminal notch purple 2>/dev/null; is "an unknown look changes nothing" "$(state .look)" interface
liminal notch glass

umbriel msg action keyboard-layout-next >/dev/null 2>&1 # one language only: nothing to say
sleep 0.3; liminal settings appearance; sleep 2; picture notch-settings; liminal settings
[ $bad = 0 ] && echo "ok   notch" || exit 1
