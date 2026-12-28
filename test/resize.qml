import QtQuick
import QtQuick.Window
import org.kde.ksvg as KSvg
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3

// How smooth is a popup that changes its size, like the one of the system tray? Prints the frame times of the active Plasma style.
Window {
    id: window
    width: 1200; height: 760; visible: true; color: "#203040"
    property var times: []
    property double last: 0

    KSvg.FrameSvgItem {
        id: popup
        imagePath: "dialogs/background"
        x: 40; y: 30; width: 420; height: 360
        KSvg.FrameSvgItem { imagePath: "widgets/plasmoidheading"; prefix: "header"; width: parent.width; height: 44 }
        KSvg.FrameSvgItem { imagePath: "widgets/viewitem"; prefix: "hover"; x: 10; y: 60; width: parent.width - 20; height: parent.height / 6 }
        SequentialAnimation on width { loops: Animation.Infinite; NumberAnimation { to: 1080; duration: 700; easing.type: Easing.InOutQuad } NumberAnimation { to: 420; duration: 700; easing.type: Easing.InOutQuad } }
        SequentialAnimation on height { loops: Animation.Infinite; NumberAnimation { to: 690; duration: 530 } NumberAnimation { to: 360; duration: 530 } }
    }
    onFrameSwapped: { const now = Date.now(); if (last) times.push(now - last); last = now; }
    Timer {
        interval: 6000; running: true
        onTriggered: {
            const t = window.times.slice(20).sort((a, b) => a - b), sum = t.reduce((a, b) => a + b, 0);
            console.warn(`RESIZE ${(1000 * t.length / sum).toFixed(0)} fps, typical frame ${t[Math.floor(t.length / 2)]} ms, slowest 5% ${t[Math.floor(t.length * .95)]} ms`);
            Qt.quit();
        }
    }
}
