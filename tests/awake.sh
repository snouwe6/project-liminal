# shellcheck shell=bash disable=SC2154
# "Stay awake" holds off the dark screen, shows that it does, and is over with one tap. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/awake.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
on() { qs -p "$LIMINAL_SHELL" ipc call awake state; }
# The screen fades for five seconds before it goes dark; that is what is looked for.
dark() { [ -n "$(umbriel layers --json | jq -r '.[] | select(.namespace == "liminal-idle-fade") | .namespace')" ] && echo fades || echo lit; }
settings=${XDG_CONFIG_HOME:-$HOME/.config}/liminal; mkdir -p "$settings"

liminal awake; sleep 0.6; is "on" "$(on)" true; picture awake
liminal sidebar; sleep 1; picture awake-folded; liminal sidebar; sleep 1
liminal launcher "allow sleep"; sleep 0.5
is "the launcher offers the way back" "$(qs -p "$LIMINAL_SHELL" ipc call launcher state | jq -r '.rows[0].title')" "Allow sleep"
wtype -k Escape; sleep 0.3
wlrctl pointer move -3000 -3000; wlrctl pointer move 88 812; sleep 0.3; wlrctl pointer click; sleep 0.4
is "one tap ends it" "$(on)" false; liminal awake on
is "nothing of it on the drive" "$(grep -rl awake "$settings" | grep -c .)" 0

# The dark screen after two seconds; the shell reads that as it starts.
echo '{"pluggedIn":{"display":2},"battery":{"display":2}}' > "$settings/idle.json"
qs -p "$LIMINAL_SHELL" kill; sleep 1; qs -p "$LIMINAL_SHELL" >>"$out/shell.log" 2>&1 &
sleep 1.8; is "off after a restart" "$(on)" false
liminal awake on; wtype -k Shift_L; sleep 4; is "nobody there: the screen stays lit" "$(dark)" lit
liminal awake off; is "off" "$(on)" false
wtype -k Shift_L; sleep 4; is "without it the screen goes dark" "$(dark)" fades
[ $bad = 0 ] && echo "ok   awake" || exit 1
