# shellcheck shell=bash disable=SC2154
# The keyboard on the screen types into the window that has the focus. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/keyboard.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
board() { qs -p "$LIMINAL_SHELL" ipc call keyboard "$@"; }
tap() { for key in "$@"; do wlrctl pointer move -4000 -4000; read -r x y <<<"$(board place "$key")"; wlrctl pointer move "$x" "$y"; sleep 0.05; wlrctl pointer click; sleep 0.12; done; }
height() { umbriel windows --json | jq -r '.[0].h'; }
kitty --class writer sh -c 'cat > "$0"' "$out/written" >/dev/null 2>&1 & sleep 1.5; tall=$(height)

liminal keyboard; sleep 1; is "opens" "$(board state)" true; picture keyboard
is "the window makes room" "$([ "$(height)" -lt $((tall - 150)) ] && echo yes)" yes
tap h e y space shift m e symbols 4 @ letters x backspace enter; sleep 0.5
is "it types what it shows" "$(cat "$out/written")" "hey Me4@"
tap shift shift a b shift c enter; sleep 0.5; is "twice: capitals stay" "$(tail -n 1 "$out/written")" ABc
tap shift; picture keyboard-capitals; tap shift symbols; picture keyboard-symbols; tap letters
tap ctrl d; sleep 0.8; is "Ctrl goes with the next letter" "$(umbriel windows --json | jq length)" 0

liminal launcher; sleep 0.5; tap w i; sleep 0.4; picture keyboard-launcher
is "and into the launcher, which stays open" "$(qs -p "$LIMINAL_SHELL" ipc call launcher state | jq -r '"\(.open) \(.rows[0].title)"')" "true Wi-Fi"
wtype -k Escape; sleep 0.4
tap hide; sleep 0.5; is "goes away" "$(board state)" false
# To look at: a bright and a loud picture.
python3 - "$work" <<'P'
import sys
from PIL import Image
Image.radial_gradient("L").resize((1920, 1200)).point(lambda v: 255 - v // 6).convert("RGB").save(sys.argv[1] + "/bright.png")
Image.effect_noise((60, 38), 160).resize((1920, 1200), 0).convert("RGB").save(sys.argv[1] + "/loud.png")
P
mkdir -p "$XDG_CONFIG_HOME/liminal"
for look in bright loud; do
  qs -p "$LIMINAL_SHELL" kill; python3 "$LIMINAL_SHELL/modules/Liminal/Wallpaper/control.py" set custom "$work/$look.png" >/dev/null
  qs -p "$LIMINAL_SHELL" >>"$out/shell.log" 2>&1 & sleep 2.5; liminal keyboard; sleep 0.8; picture "keyboard-$look"
done
[ $bad = 0 ] && echo "ok   keyboard" || exit 1
