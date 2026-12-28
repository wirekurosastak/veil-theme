/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Controls as QtControls
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    property alias cfg_zoom: zoomSlider.value
    property alias cfg_windowCount: countCheckBox.checked
    property alias cfg_quietNetwork: networkCheckBox.checked
    property alias cfg_appColors: colorsCheckBox.checked
    property alias cfg_wheelOpacity: wheelCheckBox.checked

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18nc("@label:slider", "Icons grow by:")

            QtControls.Slider {
                id: zoomSlider
                from: 0
                to: 50
                stepSize: 5
                snapMode: QtControls.Slider.SnapAlways
                implicitWidth: Kirigami.Units.gridUnit * 12
            }
            QtControls.Label {
                text: i18nc("@label percentage", "%1%", zoomSlider.value)
                Layout.minimumWidth: Kirigami.Units.gridUnit * 3
            }
        }

        QtControls.CheckBox {
            id: countCheckBox
            Kirigami.FormData.label: i18nc("@label", "Apps:")
            text: i18nc("@option:check", "Show the number of open windows, from two up")
        }

        QtControls.CheckBox {
            id: networkCheckBox
            Kirigami.FormData.label: i18nc("@label", "System tray:")
            text: i18nc("@option:check", "Show the network icon only on Wi-Fi or without internet")
        }

        QtControls.CheckBox {
            id: colorsCheckBox
            Kirigami.FormData.label: i18nc("@label", "Colors:")
            text: i18nc("@option:check", "Add the Veil colors to Konsole, KWrite and Kate")
        }

        QtControls.CheckBox {
            id: wheelCheckBox
            Kirigami.FormData.label: i18nc("@label", "Transparency:")
            text: i18nc("@option:check", "Scroll on a title bar to change it, for any window")
        }
        QtControls.Label {
            text: i18nc("@info", "New Konsole windows then show what is behind them without blur.")
            font: Kirigami.Theme.smallFont
            opacity: 0.75
        }
    }
}
