#!/usr/bin/env python3
"""A music player that only pretends: for tests. Writes every button pressed on it to the file given."""
import sys
import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

ROOT, PLAYER = 'org.mpris.MediaPlayer2', 'org.mpris.MediaPlayer2.Player'
DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName('org.mpris.MediaPlayer2.pretend', bus)


class Player(dbus.service.Object):
    song = {'mpris:trackid': dbus.ObjectPath('/song/1'), 'xesam:title': 'Clair de lune',
            'xesam:artist': dbus.Array(['Claude Debussy'], signature='s'), 'xesam:album': 'Suite bergamasque',
            'mpris:artUrl': sys.argv[2]}
    status = 'Playing'

    def values(self, interface):
        if interface == ROOT:
            return {'Identity': 'Pretend', 'CanQuit': False, 'CanRaise': False, 'HasTrackList': False, 'DesktopEntry': 'pretend',
                    'SupportedUriSchemes': dbus.Array([], signature='s'), 'SupportedMimeTypes': dbus.Array([], signature='s')}
        yes = dict.fromkeys(('CanGoNext', 'CanGoPrevious', 'CanPlay', 'CanPause', 'CanControl'), True)
        return {**yes, 'CanSeek': False, 'PlaybackStatus': self.status, 'Metadata': dbus.Dictionary(self.song, signature='sv'),
                'Rate': 1.0, 'MinimumRate': 1.0, 'MaximumRate': 1.0, 'Volume': 1.0, 'Position': dbus.Int64(0)}

    @dbus.service.method(dbus.PROPERTIES_IFACE, 'ss', 'v')
    def Get(self, interface, key):
        return self.values(interface)[key]

    @dbus.service.method(dbus.PROPERTIES_IFACE, 's', 'a{sv}')
    def GetAll(self, interface):
        return self.values(interface)

    @dbus.service.signal(dbus.PROPERTIES_IFACE, 'sa{sv}as')
    def PropertiesChanged(self, interface, changed, gone):
        pass

    def pressed(self, button):
        with open(sys.argv[1], 'a') as file:
            print(button, file=file)

    @dbus.service.method(PLAYER)
    def Next(self):
        self.pressed('next')

    @dbus.service.method(PLAYER)
    def Previous(self):
        self.pressed('previous')

    @dbus.service.method(PLAYER)
    def Pause(self):
        self.PlayPause()

    @dbus.service.method(PLAYER)
    def Play(self):
        self.PlayPause()

    @dbus.service.method(PLAYER)
    def PlayPause(self):
        self.pressed('play')
        self.status = 'Paused' if self.status == 'Playing' else 'Playing'
        self.PropertiesChanged(PLAYER, {'PlaybackStatus': self.status}, [])


Player(bus, '/org/mpris/MediaPlayer2')
GLib.MainLoop().run()
