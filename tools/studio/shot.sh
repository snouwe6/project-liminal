#!/usr/bin/env bash
# Starts the shell in an Umbriel without a screen, runs the steps, takes pictures.
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT [steps.sh]
# In steps.sh: "picture NAME" takes one, "liminal ..." asks the shell.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../.." && pwd) out=$(realpath -m "$1") steps=${2:-}
mkdir -p "$out"; rm -f "$out"/*.png "$out"/*.log
work=$(mktemp -d); export HOME=$work XDG_RUNTIME_DIR=$work/run XDG_CONFIG_HOME=$work/config XDG_CACHE_HOME=$work/cache
trap 'kill $(jobs -p) 2>/dev/null; wait 2>/dev/null; rm -rf "$work"' EXIT
mkdir -m 700 "$XDG_RUNTIME_DIR"; mkdir -p "$XDG_CONFIG_HOME/umbriel" "$HOME"/.local/share/{fonts,applications}
cp "$repo"/system/usr/share/fonts/liminal/* "$HOME/.local/share/fonts/"

build=${STUDIO_CACHE:-/tmp/liminal-studio}/native
cmake -S "$repo/shell/native" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release >"$out/build.log" 2>&1
ninja -C "$build" >>"$out/build.log" 2>&1 || { tail -30 "$out/build.log"; exit 1; }
# Installed as in the image, not used from the build folder: that once hid a missing half.
DESTDIR=$work/installed cmake --install "$build" --prefix /usr >>"$out/build.log"
if readelf -d "$work"/installed/usr/lib/qt6/qml/Liminal/System/*.so | grep -F "$build"; then
  echo "BROKEN: the installed module still needs the build folder"; exit 1
fi
mkdir -p "$work/qml/Liminal"; ln -s "$work/installed/usr/lib/qt6/qml/Liminal/System" "$repo"/shell/modules/Liminal/* "$work/qml/Liminal/"
# Shaders are kept compiled in the repository; this makes them anew when their source changed.
for f in "$repo"/shell/*.frag; do [ "$f.qsb" -nt "$f" ] || qsb --qt6 -o "$f.qsb" "$f"; done
export QML_IMPORT_PATH=$work/qml QML2_IMPORT_PATH=$work/qml

cat > "$XDG_CONFIG_HOME/umbriel/config.toml" <<T
[include]
files = ["$repo/system/usr/share/liminal/umbriel/default.toml"]
[output."HEADLESS-1"]
mode = "1920x1200@60"
scale = 1.3333
T
export XDG_CONFIG_DIRS=$repo/system/etc/xdg
export WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 XDG_CURRENT_DESKTOP=umbriel QT_QPA_PLATFORM=wayland
eval "$(dbus-launch --sh-syntax)"; trap 'kill $DBUS_SESSION_BUS_PID $(jobs -p) 2>/dev/null; wait 2>/dev/null; rm -rf "$work"' EXIT
umbriel config validate >"$out/validate.log" 2>&1 || { echo "BROKEN: Umbriel refuses the settings"; cat "$out/validate.log"; exit 1; }
umbriel --overrides "$work/overrides.toml" >"$out/umbriel.log" 2>&1 &
for _ in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/wayland-0" ] && break; sleep 0.1; done
export WAYLAND_DISPLAY=wayland-0 UMBRIEL_SOCKET=$XDG_RUNTIME_DIR/umbriel-wayland-0.sock
# A keyboard that stays: without one, each typed key would plug one in and pull it out again.
wtype -s 600000 &
# Sound, into a loudspeaker and from a microphone that only pretend.
pipewire >"$out/sound.log" 2>&1 & sleep 0.5; wireplumber >>"$out/sound.log" 2>&1 & sleep 0.5
for kind in Sink Source; do
  pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=pretend-$kind node.description=\"Pretend $kind\" media.class=Audio/$kind object.linger=true audio.position=[FL FR] }" >>"$out/sound.log" 2>&1
done
# In $work/bin steps can put programs that only pretend.
mkdir "$work/bin"; export LIMINAL_SHELL=$repo/shell PATH=$work/bin:$repo/system/usr/bin:$PATH
qs -p "$repo/shell" >"$out/shell.log" 2>&1 &
cp "$repo"/shell/*.qsb "$out/"
picture() { grim "$out/$1.png"; }
sleep "${WAIT:-3}"
# shellcheck disable=SC1090
if [ -n "$steps" ]; then source "$steps"; else picture desktop; fi
grep -aE "WARN|ERROR|rror:" "$out/shell.log" | sed -E 's/\x1b\[[0-9;]*m//g' | sort | uniq -c | sort -rn | head -40 || true
