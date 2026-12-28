/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQml
import org.kde.plasma.core as PlasmaCore

// Plasma's own network icon steps behind the tray's arrow while a cable gives working internet,
// and comes back on Wi-Fi, on mobile data, while connecting and when something is wrong.
// Nothing of Plasma is copied or replaced. If the icon is not found, it simply stays where it is.
QtObject {
    id: root

    property var applet: null       // the Networks widget in the system tray, once it is found
    property bool enabled: true
    readonly property bool cable: isCable(applet?.icon ?? "")

    function isCable(icon: string): bool {
        return /^network-wired-activated(-locked)?(-symbolic)?$/.test(icon);    // -locked: over a VPN. Not: -limited
    }

    function apply(): void {
        if (applet) {
            applet.status = enabled && cable ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.UnknownStatus;
        }
    }

    onAppletChanged: apply()
    onCableChanged: apply()
    onEnabledChanged: apply()
}
