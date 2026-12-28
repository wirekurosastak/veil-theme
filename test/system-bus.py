#!/usr/bin/env python3
"""A stand-in for the system bus of the test session, so that testing never reaches the real one.

Dozens of test sessions asking the real NetworkManager, logind and polkit for permissions can keep those busy for minutes.
Here only the few questions that shape the picture are answered: may the user sleep, restart and shut down?"""
import dbus, dbus.mainloop.glib, dbus.service
from gi.repository import GLib

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SystemBus()                      # DBUS_SYSTEM_BUS_ADDRESS points at the lab's own bus
NAME, MANAGER = 'org.freedesktop.login1', 'org.freedesktop.login1.Manager'


class Login(dbus.service.Object):
    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature='ss', out_signature='v')
    def Get(self, interface, name):
        return False

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature='s', out_signature='a{sv}')
    def GetAll(self, interface):
        return dbus.Dictionary({'IdleHint': False}, signature='sv')


def answer(name):
    def method(self):
        return 'yes' if name in ('CanPowerOff', 'CanReboot', 'CanSuspend') else 'na'
    method.__name__ = name
    return dbus.service.method(MANAGER, in_signature='', out_signature='s')(method)


questions = {n: answer(n) for n in ('CanPowerOff', 'CanReboot', 'CanSuspend', 'CanHibernate', 'CanHybridSleep', 'CanSuspendThenHibernate')}
Login = type('Login', (Login,), {**questions, '__module__': __name__})
owner = dbus.service.BusName(NAME, bus)
login = Login(bus, '/org/freedesktop/login1')
GLib.MainLoop().run()
