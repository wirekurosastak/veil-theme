/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Settings of other programs, which a global theme cannot bring along: see apply.sh.
P5Support.DataSource {
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../apps/apply.sh").toString().replace("file://", ""))

    function run(what: string): void {
        connectSource("sh '" + script.replace(/'/g, "'\\''") + "' " + what);
    }

    engine: "executable"
    onNewData: source => disconnectSource(source)
}
