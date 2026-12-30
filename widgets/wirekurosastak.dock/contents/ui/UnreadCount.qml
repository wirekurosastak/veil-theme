/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.kirigami as Kirigami

// The notifications of an app, for example unread messages, on the other side of its icon than the number of windows.
// Plasma puts them right above that number, or on top of it while the app plays sound. That one is hidden.
Badge {
    id: root

    required property Item task     // the taskbar button it belongs to
    readonly property int count: task?.smartLauncherItem?.count ?? 0

    above: true
    leftSide: true
    strong: true
    visible: (task?.smartLauncherItem?.countVisible ?? false) && edge >= 16
    contentWidth: number.implicitWidth

    Text {
        id: number
        anchors.centerIn: parent
        text: root.count > 99 ? "99+" : root.count
        color: root.ink
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(root.height * 0.77)
        font.weight: Font.DemiBold
        renderType: Text.QtRendering
    }
}
