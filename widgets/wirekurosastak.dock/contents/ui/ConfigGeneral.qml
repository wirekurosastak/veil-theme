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
    property alias cfg_middleNotices: noticesCheckBox.checked
    property alias cfg_quietNetwork: networkCheckBox.checked
    property alias cfg_middleMenu: menuCheckBox.checked
    property alias cfg_appColors: colorsCheckBox.checked
    property alias cfg_glassApps: glassCheckBox.checked
    property alias cfg_lockScreen: lockCheckBox.checked
    property alias cfg_wheelOpacity: wheelCheckBox.checked
    property alias cfg_smoothAnimations: smoothCheckBox.checked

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
            id: menuCheckBox
            Kirigami.FormData.label: i18nc("@label", "Start menu:")
            text: i18nc("@option:check", "Open it over the middle of the panel")
        }

        QtControls.CheckBox {
            id: noticesCheckBox
            Kirigami.FormData.label: i18nc("@label", "Notifications:")
            text: i18nc("@option:check", "Show them in the middle of the screen")
        }

        QtControls.CheckBox {
            id: networkCheckBox
            Kirigami.FormData.label: i18nc("@label", "System tray:")
            text: i18nc("@option:check", "Show the network icon only on Wi-Fi or without internet")
        }

        QtControls.CheckBox {
            id: colorsCheckBox
            Kirigami.FormData.label: i18nc("@label", "Colors:")
            text: i18nc("@option:check", "Add the Veil colors to Konsole, KWrite and Kate, and let Konsole follow the theme")
        }

        QtControls.CheckBox {
            id: glassCheckBox
            Kirigami.FormData.label: i18nc("@label", "App style:")
            text: i18nc("@option:check", "Glass in Dolphin, KWrite and other KDE apps (from the next login)")
        }

        QtControls.CheckBox {
            id: lockCheckBox
            Kirigami.FormData.label: i18nc("@label", "Lock screen:")
            text: i18nc("@option:check", "Use the Veil wallpaper, unless you chose a picture yourself")
        }

        QtControls.CheckBox {
            id: wheelCheckBox
            Kirigami.FormData.label: i18nc("@label", "Transparency:")
            text: i18nc("@option:check", "Scroll on a title bar to change it, for any window")
        }

        QtControls.CheckBox {
            id: smoothCheckBox
            Kirigami.FormData.label: i18nc("@label", "Animations:")
            text: i18nc("@option:check", "Use the refresh rate of each monitor (from the next login)")
        }
    }
}
