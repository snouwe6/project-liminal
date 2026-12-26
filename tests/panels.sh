# shellcheck shell=bash disable=SC2154
# Opens every panel over a full window, as `liminal` does, and takes its picture. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/panels.sh
set +e; bad=0
kitty sh -c 'ls --color=always -R "$0" | head -60; exec sleep 60' "$repo/shell" >/dev/null 2>&1 &
sleep 1.5
memory() { awk '/^Pss:/{print int($2/1024) " MB"}' "/proc/$(pgrep -n -x -P $$ 'qs|quickshell|.quickshell-wra')/smaps_rollup"; }
echo "memory at rest: $(memory)"
note() { python3 -c 'import dbus, sys
dbus.Interface(dbus.SessionBus().get_object("org.freedesktop.Notifications", "/org/freedesktop/Notifications"), "org.freedesktop.Notifications").Notify("Studio", 0, "", sys.argv[1], sys.argv[2], [], {}, 4000)' "$@"; }
note "Sam" "The tickets for Friday are here. Shall we meet at seven?"; sleep 0.8; picture panel-toast
note "Calendar" "Dentist tomorrow at 9:30"; sleep 0.5
for name in wifi sound bluetooth calendar battery notifications; do
  if liminal "$name" >/dev/null; then sleep 1; picture "panel-$name"; liminal "$name"; sleep 0.5; echo "ok   $name"; else echo "BAD  $name"; bad=1; fi
done
liminal volume up; sleep 0.5; liminal sidebar; sleep 1; liminal volume up; liminal brightness up; sleep 0.4; picture panel-volume; liminal sidebar; sleep 0.5
echo "memory afterwards: $(memory)"
if grep -a "Could not load icon" "$out/shell.log" | head -3; then echo "BAD  a missing icon is shown as pink squares"; bad=1; else echo "ok   every icon is there"; fi
[ $bad = 0 ] || exit 1
