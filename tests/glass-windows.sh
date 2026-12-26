# shellcheck shell=bash disable=SC2154
# The kind of glass also counts for programs you can see through. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/glass-windows.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
# Compares a spot with nothing on it in two pictures: x0 y0 x1 y1 clear frosted.
softer() { python3 - "$@" <<'P'
import sys
from PIL import Image, ImageChops, ImageStat
spot = tuple(map(int, sys.argv[1:5]))
clear, frosted = (Image.open(p).convert("L").crop(spot) for p in sys.argv[5:])
def fine(picture):  # how much neighbouring points differ
    w, h = picture.size
    return ImageStat.Stat(ImageChops.difference(picture.crop((1, 0, w, h)), picture.crop((0, 0, w - 1, h)))).mean[0]
softer, light = fine(frosted) / fine(clear), ImageStat.Stat(frosted).mean[0] / ImageStat.Stat(clear).mean[0]
print("yes" if softer < 0.6 and light < 1.15 else f"{softer:.2f} of the detail, {light:.2f} of the light")
P
}

python3 - "$work" <<'P'
import sys
from PIL import Image
Image.effect_noise((60, 38), 160).resize((1920, 1200), 0).convert("RGB").save(sys.argv[1] + "/loud.png")
P
python3 "$LIMINAL_SHELL/modules/Liminal/Wallpaper/control.py" set custom "$work/loud.png" >/dev/null
again() { qs -p "$LIMINAL_SHELL" kill; sleep 1; qs -p "$LIMINAL_SHELL" >>"$out/shell.log" 2>&1 & sleep 5; }
again # a file that was not there yet is not watched
kitty sh -c 'echo hello; exec sleep 60' >/dev/null 2>&1 &
sleep 2; picture window-clear
liminal glass frosted; sleep 1; picture window-frosted
again; picture window-again
liminal glass clear; sleep 1; picture window-back
side=(1300 200 1850 900) # empty, right in the terminal
is "a see-through window is frosted too" "$(softer "${side[@]}" "$out"/window-{clear,frosted}.png)" yes
is "after a new start as well" "$(softer "${side[@]}" "$out"/window-{clear,again}.png)" yes
is "and clear again" "$(softer "${side[@]}" "$out"/window-{clear,back}.png | cut -c1-4)" 1.00
[ $bad = 0 ] && echo "ok   glass of windows" || exit 1
