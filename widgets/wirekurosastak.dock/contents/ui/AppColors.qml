/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import org.kde.plasma.plasma5support as P5Support

// A global theme cannot bring colors for Konsole, KWrite and Kate, so this copies them into place.
P5Support.DataSource {
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../apps/apply.sh").toString().replace("file://", ""))

    engine: "executable"
    connectedSources: ["sh '" + script.replace(/'/g, "'\\''") + "'"]
    onNewData: source => disconnectSource(source)
}
