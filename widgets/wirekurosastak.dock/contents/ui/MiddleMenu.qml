/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick

// Opens the start menu over the middle of the panel. Plasma opens it over its icon and only keeps it within the panel,
// so it is in the middle of a short panel, and jumps to the side once more apps are open.
Item {
    id: root

    property bool active: false
    property Item launcher: null    // the start menu's place in the panel, once it is found
    property var popup: null
    property Item icon: null        // where Plasma would open it

    anchors.centerIn: parent
    width: 1
    height: 1

    function findPopup(item: Item): var {
        for (const object of item.resources) {
            if (object?.visualParent !== undefined && object.popupDirection !== undefined) {
                return object;
            }
        }
        for (const child of item.children) {
            const found = findPopup(child);
            if (found) {
                return found;
            }
        }
        return null;
    }

    function apply(): void {
        if (!popup && launcher && active) {
            popup = findPopup(launcher);
            icon = popup?.visualParent ?? null;
        }
        if (popup) {
            popup.visualParent = active ? root : icon;
        }
    }

    onActiveChanged: apply()
    onLauncherChanged: {
        popup = null;
        apply();
    }
}
