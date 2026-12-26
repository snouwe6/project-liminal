#!/usr/bin/env python3
"""Run session actions, and never sleep before the screen is really locked."""
from pathlib import Path
import subprocess
import sys
import time


def run(action):
    if action in ('reboot', 'shutdown'):
        subprocess.run(['systemctl', 'reboot' if action == 'reboot' else 'poweroff'], check=True)
        return
    if action not in ('lock', 'suspend'):
        raise ValueError('Unsupported session action')
    method = 'lock' if action == 'lock' else 'lockAndSuspend'
    installed = Path('/usr/share/liminal/shell/lockscreen')
    local = Path(__file__).resolve().parents[2] / 'lockscreen'
    # Reuse an existing installed or source instance before starting one.
    paths = list(dict.fromkeys((installed, local)))
    for path in paths:
        result = subprocess.run(['qs', '-p', str(path), 'ipc', 'call', 'lockscreen', method],
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if result.returncode == 0:
            return
    path = installed if installed.is_dir() else local
    subprocess.run(['qs', '-d', '-p', str(path)], check=True)
    if action == 'lock':
        return
    for _ in range(30):
        result = subprocess.run(['qs', '-p', str(path), 'ipc', 'call', 'lockscreen', method],
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if result.returncode == 0:
            return
        time.sleep(0.1)
    raise RuntimeError('The lock screen did not start; refusing to suspend')


if __name__ == '__main__':
    run(sys.argv[1])
