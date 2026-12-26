#!/usr/bin/env bash
# start.sh NAME FOLDER COMMAND...  Starts a program in a unit of its own, so that a new start of the
# desktop does not end it. Says so when the program is not there.
name=$1 folder=$2; shift 2
cd "${folder:-$HOME}" 2>/dev/null || cd || exit
command -v -- "$1" >/dev/null || exec liminal say "$name" "is not installed properly"
[ -S "$XDG_RUNTIME_DIR/systemd/private" ] || exec "$@"
exec systemd-run --user --scope --quiet --collect --slice=app.slice --expand-environment=no -- "$@"
