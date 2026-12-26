"""Asks Umbriel, and saves what the settings pages change.

Umbriel keeps those changes in a file of its own (~/.local/state/liminal/umbriel.toml), checks
them before saving and refuses what it doesn't understand. The person's own config.toml is
never written.
"""
import json
import os
import socket


def ask(command, **fields):
    path = os.environ.get("UMBRIEL_SOCKET") or "{}/umbriel-{}.sock".format(
        os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"])
    with socket.socket(socket.AF_UNIX) as s:
        s.settimeout(5)
        s.connect(path)
        s.sendall(json.dumps({"cmd": command, **fields}).encode() + b"\n")
        answer = json.loads(s.makefile().readline())
    if "err" in answer:
        raise RuntimeError(answer["err"])
    return answer["ok"]


def save(changes):
    """Saves {"input.touchpad.tap": True, ...}; None goes back to the default."""
    ask("config-overrides", set={k: v for k, v in changes.items() if v is not None},
        unset=[k for k, v in changes.items() if v is None])


def value(settings, key, default=None):
    for part in key.split("."):
        settings = settings.get(part, {}) if isinstance(settings, dict) else {}
    return default if isinstance(settings, dict) or settings in (None, "") else settings
