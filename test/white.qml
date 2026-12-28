import QtQuick
import QtQuick.Window
Window { visible: true; visibility: Window.Maximized; color: "white"; title: "White"
 Text { anchors.fill: parent; anchors.margins: 20; wrapMode: Text.Wrap; font.pixelSize: 15; color: "#222"; text: "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. ".repeat(90) } }
