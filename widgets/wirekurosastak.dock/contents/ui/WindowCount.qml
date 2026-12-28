/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.kirigami as Kirigami

// The number of open windows of an app, on the lower corner of its icon. Shown from two windows up.
// It ends above the line of the running app, so the two never touch.
Badge {
    id: root

    required property Item task     // the taskbar button it belongs to
    readonly property int count: task?.childCount ?? 0

    visible: enabled && count > 1 && edge >= 16
    contentWidth: number.implicitWidth

    Text {
        id: number
        anchors.centerIn: parent
        text: Math.min(root.count, 99)
        color: Kirigami.Theme.textColor
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(root.height * 0.77)
        font.weight: Font.DemiBold
        renderType: Text.QtRendering
    }
}
