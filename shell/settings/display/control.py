#!/usr/bin/env python3
"""Screens: what is connected, and changing size, speed, turn and place."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from umbriel import ask, save

SCALES = [1, 1.25, 1.3333, 1.5, 1.6667, 1.75, 2, 2.25, 2.5, 3]
TURNS = ["normal", "90", "180", "270"]


def key(name, setting):
    return f'output."{name}".{setting}'


def identity(o):
    return " ".join(o.get(k) or "Unknown" for k in ("make", "model", "serial"))


def monitor(o):
    mode = next(m for m in o["modes"] if m["current"])
    sizes = sorted({(m["width"], m["height"]) for m in o["modes"]}, reverse=True)
    rates = sorted({m["refresh_mhz"] for m in o["modes"]
                    if (m["width"], m["height"]) == (mode["width"], mode["height"])}, reverse=True)
    scale = round(o["scale"], 4)
    return {
        "name": o["name"], "identity": identity(o),
        "label": "Built-in screen" if o["name"].startswith("eDP") else o.get("model") or o["name"],
        "width": mode["width"], "height": mode["height"], "refresh": mode["refresh_mhz"],
        "scale": scale, "scales": sorted({*SCALES, scale}),
        "resolutions": [{"label": f"{w} x {h}", "value": f"{w}x{h}"} for w, h in sizes],
        "rates": [{"label": f"{r / 1000:.3f}".rstrip("0").rstrip(".") + " Hz", "value": str(r)} for r in rates],
        "vrrSupported": o["adaptive_sync"] is not None, "vrrEnabled": bool(o["adaptive_sync"]),
        "logical": {**o["position"], **o["logical_size"]},
    }


def status():
    outputs = sorted((o for o in ask("outputs") if o["enabled"]), key=lambda o: o["name"])
    startup = ask("config-dump")["effective"].get("output", {})
    first = next((o["name"] for o in outputs if startup.get(o["name"], {}).get("focus_at_startup")), "")
    return {
        "monitors": [monitor(o) for o in outputs],
        "geometry": [{"name": o["name"], "identity": identity(o), **o["position"], **o["logical_size"]} for o in outputs],
        "primary": first or (outputs[0]["name"] if outputs else ""),
    }


def change(field, name, wanted, _identity=""):
    now = next(m for m in status()["monitors"] if m["name"] == name)
    if field == "scale":
        changes = {key(name, "scale"): float(wanted)}
    elif field == "resolution":
        changes = {key(name, "mode"): wanted}
    elif field == "refresh":
        changes = {key(name, "mode"): f'{now["width"]}x{now["height"]}@{int(wanted) / 1000:.3f}'}
    elif field == "vrr":
        changes = {key(name, "vrr"): "fullscreen" if wanted == "on" else "disabled"}
    elif field == "rotate":
        turn = next(o["transform"] for o in ask("outputs") if o["name"] == name)
        step = 1 if wanted == "counterclockwise" else -1
        changes = {key(name, "transform"): TURNS[(TURNS.index(turn) + step) % 4] if turn in TURNS else "normal"}
    elif field == "primary":
        changes = {key(m["name"], "focus_at_startup"): m["name"] == name or None for m in status()["monitors"]}
    else:
        raise ValueError("Unknown setting: " + field)
    if field in ("scale", "resolution", "rotate"):  # the size changes: let Umbriel place them anew
        changes |= {key(m["name"], "position"): None for m in status()["monitors"]}
    save(changes)
    return status()


def arrange(request):
    save({key(p["name"], "position"): [round(p["x"]), round(p["y"])] for p in json.loads(request)["positions"]})
    return status()


if __name__ == "__main__":
    try:
        action, *args = sys.argv[1:]
        print(json.dumps(status() if action == "status" else arrange(*args) if action == "arrange" else change(action, *args)))
    except Exception as error:
        print(json.dumps({"error": str(error)}))
        sys.exit(1)
