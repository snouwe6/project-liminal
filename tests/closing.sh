# shellcheck shell=bash disable=SC2154
# Every panel closes with Escape, and gives the keyboard back to the window it was opened over.
# The notch and the launcher have this in their own tests. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/closing.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
state() { qs -p "$LIMINAL_SHELL" ipc call panel state; }
typed() { tr -d '\n' < "$out/typed" 2>/dev/null; }
kitty sh -c 'exec cat > "$0"' "$out/typed" >/dev/null 2>&1 & sleep 1.5
notify() { python3 -c 'import dbus, sys
dbus.Interface(dbus.SessionBus().get_object("org.freedesktop.Notifications", "/org/freedesktop/Notifications"), "org.freedesktop.Notifications").Notify("Studio", 0, "", sys.argv[1], "text", [], {}, 1000)' "$1"; }
notify One; notify Two; sleep 1.5

for name in wifi audio bluetooth calendar battery notifications; do
  qs -p "$LIMINAL_SHELL" ipc call panel toggle $name; sleep 0.7; is "$name opens" "$(state)" $name
  wtype -k Escape; sleep 0.5; is "$name closes with Escape" "$(state)" ""
  [ -z "$(state)" ] || { qs -p "$LIMINAL_SHELL" ipc call panel toggle $name; sleep 0.5; }
  wtype "$name"; wtype -k Return; sleep 0.3
  is "and the window has the keyboard again" "$(typed | grep -c "$name")" 1
done
[ $bad = 0 ] && echo "ok   closing" || exit 1
