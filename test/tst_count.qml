import QtQuick
import QtTest
import "../widgets/wirekurosastak.dock/contents/ui"

// The number of open windows on a taskbar icon. Run: QT_QPA_PLATFORM=offscreen qmltestrunner-qt6 -input test/tst_count.qml
TestCase {
    name: "WindowCount"
    when: windowShown
    visible: true
    width: 100; height: 100

    Item { id: fakeTask; property int childCount: 0 }
    Item {
        id: box
        width: 38; height: 38
        Item { id: fakeIcon; anchors.fill: parent; property real paintedWidth: 28; property real paintedHeight: 28 }
        WindowCount { id: count; icon: fakeIcon; task: fakeTask }
    }

    function test_shows_from_two_up() {
        for (const [windows, shown] of [[0, false], [1, false], [2, true], [12, true]]) {
            fakeTask.childCount = windows;
            compare(count.visible, shown, `${windows} windows`);
        }
        count.enabled = false;
        compare(count.visible, false, "switched off in the settings");
        count.enabled = true;
    }

    function test_stays_above_the_line() {
        fakeTask.childCount = 3;
        verify(count.y + count.height <= (box.height + fakeIcon.paintedHeight) / 2, "ends at the lower edge of the icon");
        compare(count.width, count.height, "round for one digit");
    }
}
