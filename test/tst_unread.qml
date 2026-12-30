import QtQuick
import QtTest
import "../widgets/wirekurosastak.dock/contents/ui"

// The number of notifications on a taskbar icon. Run: QT_QPA_PLATFORM=offscreen qmltestrunner-qt6 -input test/tst_unread.qml
TestCase {
    name: "UnreadCount"
    when: windowShown
    visible: true
    width: 100; height: 100

    QtObject { id: launcher; property int count: 0; property bool countVisible: false }
    Item { id: fakeTask; property int childCount: 3; property QtObject smartLauncherItem: launcher }
    Item { id: early; property int childCount: 0; property QtObject smartLauncherItem: null }     // Plasma fills it in a little later
    Item {
        id: box
        width: 38; height: 38
        Item { id: fakeIcon; anchors.fill: parent; property real paintedWidth: 28; property real paintedHeight: 28 }
        WindowCount { id: windows; icon: fakeIcon; task: fakeTask }
        UnreadCount { id: unread; icon: fakeIcon; task: fakeTask }
        UnreadCount { id: earlyUnread; icon: fakeIcon; task: early }
    }

    function test_shows_when_plasma_says_so() {
        compare(earlyUnread.visible, false, "no launcher yet");
        launcher.count = 5;
        launcher.countVisible = false;
        compare(unread.visible, false);
        launcher.countVisible = true;
        compare(unread.visible, true);
    }

    function test_never_touches_the_number_of_windows() {
        launcher.countVisible = true;
        for (const n of [1, 12, 99, 340]) {
            launcher.count = n;
            const apart = unread.x + unread.width <= windows.x || unread.y + unread.height <= windows.y;
            verify(apart, `${n} notifications`);
            verify(unread.x < windows.x, "on the other side");
        }
        launcher.count = 5;
        compare(unread.width, unread.height, "round for one digit");
        compare(unread.height, windows.height, "same size as the number of windows");
    }
}
