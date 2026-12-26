# shellcheck shell=bash disable=SC2154
# The sign-in screen, with a greetd that only pretends. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/sign-in-look.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
here=$repo/shell/sign-in.qml
state() { qs -p "$here" ipc call sign-in state 2>/dev/null | jq -r "$1"; }
until_is() { for _ in $(seq 40); do [ "$(state "$1")" = "$2" ] && break; sleep 0.2; done; is "$3" "$(state "$1")" "$2"; }

printf '#!/bin/sh\necho "root:x:0:0::/root:/bin/sh"\necho "ada:x:1000:1000:Ada Lovelace:/home/tester:/bin/bash"\necho "nobody:x:65534:65534::/:/usr/bin/nologin"\n' > "$work/bin/getent"; chmod +x "$work/bin/getent"
python3 "$repo/tests/greetd.py" "$work/greetd" "$out/greetd.txt" zebra & sleep 0.3; rm -f "$out/greetd.txt"
GREETD_SOCK=$work/greetd qs -p "$here" >"$out/sign-in.log" 2>&1 & screen=$!
until_is .shown true "shows itself"
is "knows who sits here" "$(state .name)" "Ada Lovelace"; is "one person, no choice" "$(state .people)" 1
is "tells its starter" "$([ -e "$XDG_RUNTIME_DIR/sign-in-shown" ] && echo yes)" yes
sleep 1; picture sign-in
before=$(timeout 1 umbriel subscribe windows | head -1 | jq '.data | length')
wtype horse; sleep 0.3; picture sign-in-typing; wtype -k Return; sleep 0.6; picture sign-in-wrong
until_is .ready true "asks again after a wrong one"; is "greetd said no" "$(xargs < "$out/greetd.txt")" "user ada wrong cancel_session"
# The right one with a finger, on the keys of the screen.
tap() { for key in "$@"; do read -r x y <<<"$(qs -p "$here" ipc call sign-in place "$key")"; wlrctl pointer move -4000 -4000; wlrctl pointer move "$x" "$y"; sleep 0.05; wlrctl pointer click; sleep 0.12; done; }
tap keyboard; sleep 0.8; tap z e b x backspace r; sleep 0.3; picture sign-in-keys; tap a enter
for _ in $(seq 60); do kill -0 $screen 2>/dev/null || break; sleep 0.2; done
is "starts the desktop" "$(xargs < "$out/greetd.txt")" "user ada wrong cancel_session user ada right starts start-umbriel"
kill -9 $screen 2>/dev/null; wait $screen; is "and ends" $? 0
is "without a lock left behind" "$(grep -c "destroyed without unlocking" "$out/sign-in.log")" 0
is "no window came" "$(timeout 1 umbriel subscribe windows | head -1 | jq '.data | length')" "$before"
is "the password is in no log" "$(grep -c "zebra\|horse" "$out/sign-in.log")" 0
grep -aE "WARN|ERROR" "$out/sign-in.log" | head
[ $bad = 0 ] && echo "ok   sign-in"
