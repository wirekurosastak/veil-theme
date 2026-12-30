/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.kirigami as Kirigami

// The round ground of the small signs on an app icon: the number of windows below, the speaker above it, and the
// notifications on the other side. Same size, same shape. Only the notifications are filled with the accent color: they are news.
Item {
    id: root

    required property Item icon     // the picture itself
    property bool above: false      // on the upper corner of the icon, not the lower one
    property bool leftSide: false   // on the left corner, not the right one
    property bool strong: false     // filled with the accent color
    readonly property color ink: strong ? Kirigami.Theme.backgroundColor : Kirigami.Theme.textColor
    property real contentWidth: 0
    readonly property real iconWidth: Math.round(icon.paintedWidth * icon.scale)     // it is drawn larger under the mouse
    readonly property real iconHeight: Math.round(icon.paintedHeight * icon.scale)
    readonly property real edge: Math.min(iconWidth, iconHeight)

    z: 1
    height: Math.max(12, Math.round(edge * 0.46))
    width: Math.max(height, Math.ceil(contentWidth + height * 0.5))
    x: leftSide ? Math.round((parent.width - iconWidth) / 2 - edge * 0.14) : Math.round((parent.width + iconWidth) / 2 + edge * 0.14 - width)
    y: above ? Math.round((parent.height - iconHeight) / 2) : Math.round((parent.height + iconHeight) / 2 - height)

    // sets the sign apart from the icon
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Math.max(1, root.height / 9)
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.85)
    }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.strong ? Kirigami.Theme.focusColor : Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.highlightColor, 0.38)
        border.width: root.strong ? 0 : 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.38)
    }
}
