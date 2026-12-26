#!/usr/bin/env python3
import json
import os
from pathlib import Path
import subprocess
import sys
import xml.etree.ElementTree as ET

from PyQt6.QtCore import QDateTime, QLocale, QTimeZone

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from umbriel import ask, save, value

XKB = os.environ.get('XKB_CONFIG_ROOT', '/usr/share/X11/xkb')
ENGLISH = QLocale('en_US')


def run(*args, timeout=15):
    p = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
    if p.returncode: raise RuntimeError(p.stderr.strip() or 'Could not change system settings')
    return p.stdout


def layouts():
    result = {}
    for rules in ('evdev.xml', 'evdev.extras.xml'):
        for layout in ET.parse(f'{XKB}/rules/{rules}').iterfind('layoutList/layout'):
            name = layout.findtext('configItem/name')
            if name == 'custom': continue
            result.setdefault(name, {'id': name, 'label': layout.findtext('configItem/description'),
                                     'listed': rules == 'evdev.xml'})
            for variant in layout.iterfind('variantList/variant'):
                identifier = f"{name}({variant.findtext('configItem/name')})"
                result[identifier] = {'id': identifier, 'label': variant.findtext('configItem/description')}
    return list(result.values())


def languages(names=()):
    result = [item for item in layouts() if item.get('listed') or item['id'] == 'us(colemak_dh)' or item['label'] in names]
    return sorted(result, key=lambda item: item['label'].casefold())


def chosen():
    """The languages in use, as the list names them: 'us', 'us(colemak_dh)'."""
    settings = ask('config-dump')['effective']
    names = value(settings, 'input.keyboard.layout', 'us').split(',')
    variants = value(settings, 'input.keyboard.variant', '').split(',')
    variants += [''] * (len(names) - len(variants))
    return [f'{n}({v})' if v else n for n, v in zip(names, variants)]


def zone(identifier, now):
    tz = QTimeZone(identifier.encode())
    offset = tz.offsetFromUtc(now)
    label = tz.displayName(now, QTimeZone.NameType.LongName, ENGLISH)
    return {'id': identifier, 'label': label, 'minutes': offset // 60,
            'offset': f'GMT{"-" if offset < 0 else "+"}{abs(offset) // 3600:02}:{abs(offset) // 60 % 60:02}',
            'search': label + ' ' + tz.abbreviation(now)}


def timezones(current):
    with open(os.environ.get('TZDIR', '/usr/share/zoneinfo') + '/zone.tab') as table:
        identifiers = sorted(line.split('\t')[2].strip() for line in table if not line.startswith('#'))
    now = QDateTime.currentDateTimeUtc()
    groups = {}
    for i in [current, 'UTC', *identifiers]:
        z = zone(i, now)
        groups.setdefault((z['label'], z['minutes'], QTimeZone(i.encode()).offsetFromUtc(now.addMonths(6))), z)
    labels = [z['label'] for z in groups.values()]
    for z in groups.values():
        if labels.count(z['label']) > 1: z['label'] += ' – ' + z['id'].rpartition('/')[2].replace('_', ' ')
    return sorted(groups.values(), key=lambda z: (z['minutes'], z['label']))


def pointer(settings, device):
    base = f'input.{device}.'
    return {'speed': (value(settings, base + 'sensitivity', 0) + 1) / 2, 'scroll': value(settings, base + 'scroll_factor', 1),
            'acceleration': value(settings, base + 'accel_profile') != 'flat',
            'natural': value(settings, base + 'natural_scroll', False)}


def status():
    labels = {item['id']: item['label'] for item in layouts()}
    selected = chosen()
    timezone = bytes(QTimeZone.systemTimeZoneId()).decode()
    settings = ask('config-dump')['effective']
    devices = run('udevadm', 'info', '--export-db', '--subsystem-match=input')
    return {'selectedLanguages': selected, 'languageNames': [labels.get(i, i) for i in selected],
            'timezone': timezone, 'timezoneLabel': zone(timezone, QDateTime.currentDateTimeUtc())['label'],
            'pointers': {device: pointer(settings, device) for device in ('mouse', 'touchpad')},
            'pointerDevice': 'touchpad' if 'ID_INPUT_TOUCHPAD=1' in devices else 'mouse'}


def load():
    result = status()
    return dict(result, languages=languages(result['languageNames']), timezones=timezones(result['timezone']))


def toggle_language(identifier):
    if identifier not in {item['id'] for item in layouts()}: raise ValueError('Unknown keyboard language')
    selected = chosen()
    if identifier in selected: selected.remove(identifier)
    else: selected.append(identifier)
    if not selected: raise ValueError('Keep at least one keyboard language')
    names, variants = zip(*(i.rstrip(')').partition('(')[::2] for i in selected))
    save({'input.keyboard.layout': ','.join(names), 'input.keyboard.variant': ','.join(variants)})
    return status()


def set_timezone(identifier):
    run('sudo', '-n', '/usr/bin/timedatectl', 'set-timezone', identifier)
    return status()


def set_mouse(pointers):
    changes = {}
    for device, wanted in json.loads(pointers).items():
        changes |= {f'input.{device}.sensitivity': round(wanted['speed'] * 2 - 1, 2),
                    f'input.{device}.scroll_factor': round(max(wanted['scroll'], .1), 2),
                    f'input.{device}.accel_profile': 'adaptive' if wanted['acceleration'] else 'flat',
                    f'input.{device}.natural_scroll': wanted['natural']}
    save(changes)
    return status()


if __name__ == '__main__':
    try:
        action, *args = sys.argv[1:]
        print(json.dumps({'load': load, 'keyboard': toggle_language, 'timezone': set_timezone, 'mouse': set_mouse}[action](*args)))
    except Exception as error:
        print(json.dumps({'error': str(error)}))
        sys.exit(1)
