/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// The speaker on an app that plays sound, a twin of the number of windows. Plasma's own has two thin waves in 16 pixels
// and no ground, which looks blurry on top of an icon. That one is hidden.
Badge {
    id: root

    required property Item speaker  // Plasma's own
    required property Item task     // the taskbar button it belongs to
    readonly property color ink: Kirigami.Theme.textColor
    property var plain: []

    above: true
    opacity: speaker?.opacity ?? 0  // Plasma decides when it shows
    visible: opacity > 0 && edge >= 16

    Component.onCompleted: {
        const found = [];
        for (const s of task.children) {        // sometimes Plasma makes two for one app and forgets the first
            if (s.indicatorScale !== undefined) {
                s.enabled = false;
                found.push(...s.children);
            }
        }
        plain = found;
        plain.forEach(c => c.opacity = 0);
    }

    // Right away and not on destruction: that comes later, when a new one may have taken over
    function release(): void {
        for (const c of plain) {
            if (c) {
                c.opacity = 1;
                c.parent.enabled = true;
            }
        }
        destroy();
    }

    TapHandler {
        enabled: root.task.tasksRoot?.plasmoid?.configuration.interactiveMute ?? true
        gesturePolicy: TapHandler.ReleaseWithinBounds   // the click does not reach the window
        onTapped: root.task.toggleMuted()
    }

    Shape {     // drawn on a square of 13, the usual size
        width: 13
        height: 13
        scale: root.height / 13
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.ink
            strokeWidth: -1
            PathSvg { path: "M 2.4 5 H 4 L 6.6 2.8 V 10.2 L 4 8 H 2.4 Z" }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.ink
            strokeWidth: 1.2
            capStyle: ShapePath.RoundCap
            PathSvg { path: root.task.muted ? "M 8.2 5.3 L 10.6 7.7 M 10.6 5.3 L 8.2 7.7" : "M 8.3 4.2 A 3 3 0 0 1 8.3 8.8" }
        }
    }
}
