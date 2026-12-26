# shellcheck shell=bash disable=SC2154
# Glass is clear, or frosted for who wants it calmer. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/glass.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
glass() { qs -p "$LIMINAL_SHELL" ipc call glass state 2>/dev/null; }

is "clear from the start" "$(glass)" clear
kitty sh -c 'ls --color=always -R "$0" | head -60; exec sleep 60' "$repo/shell" >/dev/null 2>&1 &
sleep 1.5
for kind in clear frosted; do
  liminal glass $kind; is "$kind" "$(glass)" $kind
  liminal launcher; sleep 1; picture "glass-$kind-launcher"; liminal launcher; sleep 0.5
  liminal settings appearance; sleep 1.5; picture "glass-$kind-settings"; liminal settings; sleep 0.7
done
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
is "frosted glass softens what is behind it, and is no brighter" \
  "$(softer 30 215 200 245 "$out/glass-clear-launcher.png" "$out/glass-frosted-launcher.png")" yes
is "kept" "$(jq -r .kind "$XDG_CONFIG_HOME/liminal/glass.json")" frosted
liminal glass purple 2>/dev/null; is "an unknown kind changes nothing" "$(glass)" frosted
# To look at: a bright and a loud picture behind frosted glass.
python3 - "$work" <<'P'
import sys
from PIL import Image
Image.radial_gradient("L").resize((1920, 1200)).point(lambda v: 255 - v // 6).convert("RGB").save(sys.argv[1] + "/bright.png")
Image.effect_noise((60, 38), 160).resize((1920, 1200), 0).convert("RGB").save(sys.argv[1] + "/loud.png")
P
wallpaper() { python3 "$LIMINAL_SHELL/modules/Liminal/Wallpaper/control.py" set custom "$work/$1.png" >/dev/null; }
wallpaper loud # a file that is not there yet cannot be watched, so once before the start
qs -p "$LIMINAL_SHELL" kill; sleep 1; qs -p "$LIMINAL_SHELL" >>"$out/shell.log" 2>&1 & sleep 5
is "frosted after a new start" "$(glass)" frosted
for picture in bright loud; do
  wallpaper $picture; sleep 2
  liminal settings appearance; sleep 1.5; picture "glass-frosted-$picture"; liminal settings; sleep 0.7
done
liminal glass clear
[ $bad = 0 ] && echo "ok   glass" || exit 1
