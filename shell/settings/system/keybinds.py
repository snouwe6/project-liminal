#!/usr/bin/env python3
"""Shortcuts: what there is, and changing one.

The defaults come from the configuration files. A change is kept beside them by Umbriel: the
default chord becomes "unbind" and the new chord gets its action. So "reset" only has to
forget the changes, and a default that improves later still arrives.
"""
import ctypes
import json
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from control import chosen
from umbriel import ask, save

MODIFIERS = {'mod': 'Mod', 'super': 'Mod', 'win': 'Mod', 'ctrl': 'Ctrl', 'control': 'Ctrl', 'shift': 'Shift', 'alt': 'Alt'}

# In the order of the page. An action that isn't here is shown by its own name under "Yours".
NAMES = {
    'Programs': {
        'spawn liminal launcher': 'Search and start',
        'spawn kitty --single-instance': 'Terminal', 'scratchpad-toggle terminal': 'Terminal from above',
        'spawn strata': 'Files', 'spawn ardia': 'Browser',
        'spawn liminal settings': 'Settings', 'spawn liminal sidebar': 'Fold the sidebar', 'spawn liminal notch': 'Open the notch',
        'spawn liminal lock': 'Lock the screen', 'cheatsheet-toggle': 'Show all shortcuts',
    },
    'Windows': {
        'spawn liminal clipboard': 'Clipboard', 'window-close': 'Close window', 'window-move-to-scratchpad hidden': 'Hide window',
        'scratchpad-toggle hidden': 'Show hidden windows', 'window-toggle-fullscreen': 'Full screen',
        'window-toggle-maximize': 'Fill the desktop', 'window-cycle-primary-extent': 'Wider',
        'window-cycle-primary-extent-back': 'Narrower', 'window-switcher-hold': 'Switch between windows',
        'window-switcher-hold reverse': 'Switch backwards', 'window-focus-next': 'Next window',
    },
    'Desktops': {
        'overview-toggle': 'Overview', 'workspace-previous': 'Desktop before', 'workspace-next': 'Desktop after',
        **{f'workspace-switch --index {n}': f'Go to desktop {n}' for n in range(1, 10)},
        **{f'window-move-to-workspace --index {n}': f'Move window to desktop {n}' for n in range(1, 10)},
    },
    'Screenshots': {
        'screenshot-output': 'Whole screen', 'screenshot-region': 'Part of the screen', 'screenshot-window': 'One window',
    },
}
LABELS = {action: (section, label) for section, actions in NAMES.items() for action, label in actions.items()}
# Moving with the arrows and the keys with a picture on them work as everywhere: not worth a row.
UNLISTED = re.compile(r'window-(focus|move)-or-output-')


class RuleNames(ctypes.Structure):
    _fields_ = [(name, ctypes.c_char_p) for name in ('rules', 'model', 'layout', 'variant', 'options')]


def key_names():
    """What each key on this keyboard is called: {25: "W", 133: "Mod", ...}."""
    selected = chosen()
    layout, variant = zip(*(value.rstrip(')').partition('(')[::2] for value in selected))
    xkb = ctypes.CDLL('libxkbcommon.so.0')
    xkb.xkb_context_new.restype = xkb.xkb_keymap_new_from_names.restype = ctypes.c_void_p
    xkb.xkb_keymap_new_from_names.argtypes = [ctypes.c_void_p, ctypes.POINTER(RuleNames), ctypes.c_int]
    symbols = ctypes.POINTER(ctypes.c_uint32)
    xkb.xkb_keymap_key_get_syms_by_level.argtypes = [ctypes.c_void_p] + [ctypes.c_uint32] * 3 + [ctypes.POINTER(symbols)]
    rules = RuleNames(layout=','.join(layout).encode(), variant=','.join(variant).encode())
    keymap = xkb.xkb_keymap_new_from_names(xkb.xkb_context_new(0), ctypes.byref(rules), 0)
    if not keymap: raise RuntimeError('Could not read the keyboard layout')
    result = {}
    for code in range(8, 256):
        found = []
        for index in range(len(selected)):
            pointer = symbols()
            if xkb.xkb_keymap_key_get_syms_by_level(keymap, code, index, 0, ctypes.byref(pointer)) == 1: found.append(pointer[0])
        if not found: continue
        buffer = ctypes.create_string_buffer(64)
        xkb.xkb_keysym_get_name(next((s for s in found if 0x20 < s < 0x7f), found[0]), buffer, 64)
        name = buffer.value.decode()
        side = name[:-2].lower() if name.endswith(('_L', '_R')) else ''
        result[code] = MODIFIERS.get(side, name.upper() if len(name) == 1 else name)
    return result


def signature(chord):
    """Ctrl+Shift+a and shift+ctrl+A are the same."""
    *modifiers, key = chord.split('+')
    return frozenset(MODIFIERS.get(m.lower(), m).lower() for m in modifiers), key.lower()


def action(value):
    return value if isinstance(value, str) else value.get('action', '')


def shortcuts():
    """Every default with the chord it has now: [{id, action, value, now}]; id is the default chord."""
    dump = ask('config-dump')
    changed = {signature(chord): (chord, action(value)) for chord, value in dump['overrides'].get('keybinds', {}).items()}
    result = []
    for chord, value in dump['base'].get('keybinds', {}).items():
        now = chord
        if signature(chord) in changed and changed[signature(chord)][1] != action(value):
            now = next((c for c, a in changed.values() if a == action(value)), None)
        result.append({'id': chord, 'action': action(value), 'value': value, 'now': now})
    return result


def listed(shortcut):
    key = shortcut['id'].split('+')[-1]
    return not (UNLISTED.match(shortcut['action']) or key.startswith('XF86') or re.match('wheel|mouse|touchpad', key, re.I)
                or isinstance(shortcut['value'], dict) and shortcut['value'].get('submap'))


def name(shortcut):
    done = shortcut['action']
    return LABELS.get(done) or ('Yours', done.removeprefix('spawn ').replace('-', ' ').capitalize())


def load():
    order = list(LABELS.values())
    rows = [{'id': s['id'], 'section': name(s)[0], 'label': name(s)[1], 'keys': s['now'].split('+') if s['now'] else []}
            for s in shortcuts() if listed(s)]
    place = {pair: i for i, pair in enumerate(order)}
    rows.sort(key=lambda r: place.get((r['section'], r['label']), len(place)))
    return {'binds': rows, 'names': key_names()}


def bind(identifier, chord, force=''):
    if not re.fullmatch(r'(\w+\+)*\w+', chord): raise ValueError('Invalid shortcut')
    everything = shortcuts()
    target = next(s for s in everything if s['id'] == identifier)
    other = next((s for s in everything if s is not target and s['now'] and signature(s['now']) == signature(chord)), None)
    if other and not force: return {'conflict': name(other)[1]}
    if other: other['now'] = None
    target['now'] = target['id'] if signature(chord) == signature(target['id']) else chord
    moved = [s for s in everything if s['now'] != s['id']]
    write({s['id']: 'unbind' for s in moved} | {s['now']: s['value'] for s in moved if s['now']})
    return load()


def write(changes):
    old = ask('config-dump')['overrides'].get('keybinds', {})
    save({f'keybinds."{chord}"': value for chord, value in (dict.fromkeys(old) | changes).items()})


def reset():
    write({})
    return load()


if __name__ == '__main__':
    try:
        command, *args = sys.argv[1:]
        print(json.dumps({'load': load, 'bind': bind, 'reset': reset}[command](*args)))
    except Exception as error:
        print(json.dumps({'error': str(error)}))
        sys.exit(1)
