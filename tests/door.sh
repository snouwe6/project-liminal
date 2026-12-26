# shellcheck shell=bash disable=SC2154
# The lock screen's door in all its states. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/door.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
door() { qs -p "$work/copy/shell/door.qml" ipc call door "$@" 2>/dev/null; }
mkdir "$work/copy"; cp -r "$repo/shell" "$repo/wallpapers" "$work/copy/"; cp "$repo/tests/door.qml" "$work/copy/shell/"
kitty sh -c 'ls --color=always -R "$0" | head -60; exec sleep 60' "$repo/shell" >/dev/null 2>&1 &
sleep 1.5; picture desktop
qs -p "$work/copy/shell/door.qml" >"$out/door.log" 2>&1 & sleep 3
picture door-rest
door type 7; sleep 0.6; picture door-typed; is "seven marks" "$(door state)" "open 7"
door reveal zebra71; sleep 0.4; picture door-shown; door reveal ""
door ask; sleep 0.4; picture door-asking; is "nothing is typed while it is asked" "$(door type 3; door state)" "asking 7"
door wrong; sleep 0.12; picture door-wrong; sleep 0.7; is "shut again, and empty" "$(door state)" "open 0"
door several; door type 40; sleep 0.6; picture door-long
door ask; door right; sleep 0.3; is "right" "$(door state)" "right 40"
for far in 0 0.35 1; do door open $far; sleep 0.4; picture "door-open-$far"; done
is "open, it shows the desktop and nothing else" "$(python3 - "$out/desktop.png" "$out/door-open-1.png" <<'P'
import sys
from PIL import Image, ImageChops
a, b = (Image.open(p).convert("RGB").crop((0, 150, 1920, 1200)) for p in sys.argv[1:])
print("yes" if (ImageChops.difference(a, b).convert("L").point(lambda v: 255 * (v > 24)).histogram()[255]) < 3000 else "no")
P
)" yes
# The studio has no portal; everything else is ours.
complaints=$(grep -aE "WARN|ERROR" "$out/door.log" | grep -v "host portal" | sort -u)
is "no complaints" "$complaints" ""
# To look at: small words on a bright and a loud picture, clear and frosted.
python3 - "$work" <<'P'
import sys
from PIL import Image
Image.radial_gradient("L").resize((1920, 1200)).point(lambda v: 255 - v // 6).convert("RGB").save(sys.argv[1] + "/bright.png")
Image.effect_noise((60, 38), 160).resize((1920, 1200), 0).convert("RGB").save(sys.argv[1] + "/loud.png")
P
mkdir -p "$XDG_CONFIG_HOME/liminal"
for look in bright:clear bright:frosted loud:clear loud:frosted; do
  qs -p "$work/copy/shell/door.qml" kill 2>/dev/null
  python3 "$LIMINAL_SHELL/modules/Liminal/Wallpaper/control.py" set custom "$work/${look%:*}.png" >/dev/null
  echo "{\"kind\":\"${look#*:}\"}" > "$XDG_CONFIG_HOME/liminal/glass.json"
  qs -p "$work/copy/shell/door.qml" >>"$out/door.log" 2>&1 & sleep 2; door type 5; sleep 0.5; picture "door-${look/:/-}"
done
[ $bad = 0 ] && echo "ok   door" || exit 1
