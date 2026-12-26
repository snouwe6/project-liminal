# shellcheck shell=bash disable=SC2154
# A hidden window stays in sight: faded at the foot of the map, and in the launcher. One tap brings
# it back to where it was. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/hidden.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
window() { umbriel windows --json | jq -r --arg t "$1" ".[] | select(.title == \$t) | $2"; }
hide() { umbriel msg window-focus "$(window "$1" .id)"; umbriel msg window-move-to-scratchpad hidden; sleep 0.5; }
tap() { wlrctl pointer move -4000 -4000; wlrctl pointer move "$1" "$2"; sleep 0.2; wlrctl pointer click; sleep 0.7; }
for name in first second third; do kitty --title $name sh -c 'exec sleep 90' >/dev/null 2>&1 & sleep 0.7; done
umbriel msg workspace-next; sleep 0.5; picture hidden-none
place=$(window second .workspace)
hide second; hide third; umbriel msg workspace-next; sleep 0.5; picture hidden-two
is "both are away" "$(window second .scratchpad) $(window third .scratchpad)" "hidden hidden"
liminal launcher second; sleep 0.6
is "the launcher finds it" "$(qs -p "$LIMINAL_SHELL" ipc call launcher state | jq -r '.rows[0].title')" second
wtype -k Return; sleep 0.8; picture hidden-back
is "back where it was" "$(window second .workspace)" "$place"
is "with the keyboard" "$(window second .active)" true
is "the other stays away" "$(window third .scratchpad) $(window third .visible)" "hidden false"
read -r x y < <(qs -p "$LIMINAL_SHELL" ipc call panel hidden)
tap "$x" "$y"; is "a tap brings back the other" "$(window third .workspace) $(window third .active)" "$place true"
hide third; liminal sidebar; sleep 0.8; picture hidden-narrow
[ $bad = 0 ] && echo "ok   hidden" || exit 1
