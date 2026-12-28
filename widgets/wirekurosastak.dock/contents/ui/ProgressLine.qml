/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// The progress of an app, for example while files are copied: a small round bar in the place of the line that marks a running app.
// Plasma fills a box behind the icon instead, which cannot stay round while it is narrow. That one is hidden.
Item {
    id: root

    required property Item icon     // the picture itself
    required property Item task     // the taskbar button it belongs to
    readonly property Item box: [...task.children].find(c => String(c.source ?? "").endsWith("TaskProgressOverlay.qml")) ?? null
    readonly property real progress: Math.max(0, Math.min(100, task.smartLauncherItem?.progress ?? 0)) / 100

    visible: box !== null && (task.smartLauncherItem?.progressVisible ?? false)
    z: 1
    width: Math.round(Math.max(Math.round(icon.paintedWidth * icon.scale), 16) * 1.1)
    height: 4
    x: Math.round((parent.width - width) / 2)
    y: Plasmoid.location === PlasmaCore.Types.TopEdge ? 2 : parent.height - height - 2

    Component.onCompleted: if (box) box.opacity = 0

    // Right away and not on destruction: that comes later, when a new one may have taken over
    function release(): void {
        if (box) {
            box.opacity = 1;
        }
        destroy();
    }

    Rectangle {     // solid, so that the line of the running app does not show through
        anchors.fill: parent
        radius: height / 2
        color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.3)
    }
    Rectangle {
        height: parent.height
        width: height + (parent.width - height) * root.progress
        radius: height / 2
        color: Kirigami.Theme.focusColor
        Behavior on width {
            enabled: root.visible
            NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
        }
    }
}
