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

liminal volume up; sleep 0.5; is "volume is said" "$(state '.level > 0')" true; picture notch-volume
liminal volume mute; sleep 0.4; is "muted is said" "$(state .detail)" Muted; liminal volume mute
liminal mic; sleep 0.3; is "microphone off is said" "$(state .text)" "Microphone off"; liminal mic
sleep 3; pw-record --target pretend-Source /dev/null >/dev/null 2>&1 & recorder=$!
sleep 1.2; is "who listens is said" "$(state .detail)" "is listening"; sleep 3
is "and stays marked" "$(state .height)" 22; picture notch-listening
kill $recorder; sleep 0.8; is "until it stops" "$(state '"\(.height) \(.text)"')" "$rest "

# Opened: by the pointer, a command or a key. A player that only pretends notes its buttons.
to() { wlrctl pointer move -9000 -9000; wlrctl pointer move "$1" "$2"; sleep 0.2; }
python3 "$repo/tests/player.py" "$work/pressed" "file://$repo/wallpapers/storm.jpg" &
sleep 1; is "a new song is said" "$(state .text)" "Clair de lune"; picture notch-song
to 720 2; wlrctl pointer click; sleep 0.7
is "a click opens it" "$(state .open)" true; picture notch-open
size=$(state '.height | floor'); to "$(state .next.x)" "$(state .next.y)"; wlrctl pointer click; sleep 0.4
is "next song" "$(cat "$work/pressed" 2>/dev/null)" next
is "and stays open" "$(state .open)" true
to 200 700; wlrctl pointer click; sleep 0.6; is "a click beside it closes" "$(state .open)" false
liminal notch; sleep 0.6; wtype -k Escape; sleep 0.5; is "Escape closes it" "$(state .open)" false; liminal notch; sleep 0.6
is "a command opens it" "$(state .open)" true
picture notch-open-again
is "the glass does not show its own old shape" "$(python3 - "$out/notch-open.png" "$out/notch-open-again.png" <<'P'
import sys
from PIL import Image, ImageChops
one, two = (Image.open(p).convert('RGB').crop((860, 0, 1060, 60)) for p in sys.argv[1:])
print('same' if max(high for _, high in ImageChops.difference(one, two).getextrema()) < 12 else 'different')
P
)" same
is "as large as before" "$(state '.height | floor')" "$size"
liminal say "Not now"; sleep 0.3; is "news waits while it is open" "$(state '.height | floor')" "$size"
liminal notch; sleep 0.6; is "and closes it" "$(state .open)" false
for look in black interface; do liminal notch $look; liminal notch; sleep 0.7; picture "notch-open-$look"; liminal notch; sleep 0.4; done
liminal notch glass

liminal settings appearance; sleep 2; picture notch-settings; liminal settings
[ $bad = 0 ] && echo "ok   notch" || exit 1
