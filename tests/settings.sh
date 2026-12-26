# shellcheck shell=bash disable=SC2154
# What the settings pages change really arrives in Umbriel. Steps for the studio:
#   nix develop ./tools/studio -c tools/studio/shot.sh OUT tests/settings.sh
set +e; bad=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: wanted '$3', got '$2'"; bad=1; fi; }
now() { umbriel config dump | jq -r "(.ok // .).effective.$1"; }
page() { python3 "$repo/shell/settings/$1.py" "${@:2}" | tee "$work/answer"; jq -r '.error // empty | "BAD  error: " + .' "$work/answer" >&2; }
keys() { jq -r --arg l "$1" '.binds[] | select(.label == $l) | .keys | join("+")' | head -1; }

page display/control scale HEADLESS-1 1.5 >/dev/null;  is "screen size" "$(now 'output["HEADLESS-1"].scale')" 1.5
page display/control scale HEADLESS-1 1.3333 >/dev/null
page system/control mouse '{"touchpad":{"speed":0.7,"scroll":0.8,"acceleration":true,"natural":true}}' >/dev/null
is "touchpad speed" "$(now input.touchpad.sensitivity)" 0.4
is "no language chosen means us" "$(page system/control load | jq -r '.selectedLanguages[0]')" us
page system/control keyboard de >/dev/null;            is "second language" "$(now input.keyboard.layout)" us,de
page system/control keyboard de >/dev/null;            is "and away again" "$(now input.keyboard.layout)" us

before=$(page system/keybinds load)
is "shortcuts have names" "$(keys 'Close window' <<<"$before")" Mod+W
is "every shortcut is listed once" "$(jq '[.binds[].id] | length == (unique | length)' <<<"$before")" true
is "keys have names" "$(jq -r '.names["25"]' <<<"$before")" W
id=$(jq -r '.binds[] | select(.label == "Close window") | .id' <<<"$before")
is "new shortcut" "$(page system/keybinds bind "$id" Mod+Shift+Q | keys 'Close window')" Mod+Shift+Q
is "arrives in Umbriel" "$(now 'keybinds["Mod+Shift+Q"] | if type == "object" then .action else . end')" window-close
is "the old one is free" "$(now 'keybinds["Mod+W"]')" unbind
is "taken: asks first" "$(page system/keybinds bind "$id" Mod+K | jq -r .conflict)" "Show all shortcuts"
after=$(page system/keybinds bind "$id" Mod+K force)
is "taken over" "$(keys 'Close window' <<<"$after")" Mod+K
is "the other has none now" "$(keys 'Show all shortcuts' <<<"$after")" ""
is "reset" "$(page system/keybinds reset | jq -c .binds)" "$(jq -c .binds <<<"$before")"
is "nothing left behind" "$(umbriel config dump | jq -c '(.ok // .).overrides.keybinds // {}')" "{}"

liminal settings keybinds; sleep 2; picture settings
[ $bad = 0 ] && echo "ok   all settings" || exit 1
