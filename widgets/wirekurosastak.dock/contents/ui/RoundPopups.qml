/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// When a window touches the panel, Plasma puts popups right on the panel and cuts off their corners there.
// This keeps the small gap they have over a floating panel, so they stay round.
QtObject {
    readonly property int gap: PlasmaCore.Types.ContainmentPrefersFloatingApplets

    function keep(): void {
        const panel = Plasmoid.containment;
        if (panel && !(panel.containmentDisplayHints & gap)) {
            panel.containmentDisplayHints |= gap;
        }
    }

    readonly property Connections hints: Connections {
        target: Plasmoid.containment
        function onContainmentDisplayHintsChanged(): void { keep(); }
    }

    Component.onCompleted: keep()
}
