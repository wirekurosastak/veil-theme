/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.kirigami as Kirigami

// The number of open windows of an app, on the lower corner of its icon. Shown from two windows up.
// It ends above the line of the running app, so the two never touch.
Item {
    id: root

    required property Item icon     // the picture itself
    required property Item task     // the taskbar button it belongs to
    readonly property int count: task?.childCount ?? 0
    readonly property real edge: Math.min(icon.paintedWidth, icon.paintedHeight)

    visible: enabled && count > 1 && edge >= 16
    z: 1
    height: Math.max(12, Math.round(edge * 0.46))
    width: Math.max(height, Math.ceil(number.implicitWidth + height * 0.5))
    x: Math.round((parent.width + icon.paintedWidth) / 2 + edge * 0.14 - width)
    y: Math.round((parent.height + icon.paintedHeight) / 2 - height)

    // sets the number apart from the icon
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Math.max(1, root.height / 9)
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.85)
    }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.highlightColor, 0.38)
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.38)
    }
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
