/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// An invisible widget: it watches the mouse over its panel and lifts the app icon under it, like a dock. If a Plasma update changes the panel's structure,
// no icons are found and the panel simply behaves as usual.
//
// It also keeps the icon positions that the window manager knows up to date. Plasma's taskbar does not
// always report them again after the icons shift, for example when a pinned app opens, and then the
// minimize animation (such as Magic Lamp) flies to the wrong icon.
//
// And it shows how many windows and notifications an app has, see WindowCount.qml and UnreadCount.qml, and looks after the network icon
// in the system tray, see NetworkIcon.qml. RoundPopups.qml keeps popups round, MiddleMenu.qml the start menu in the middle. Apps.qml is for Konsole, Kate and the title bars.
PlasmoidItem {
    id: root

    readonly property real zoom: Plasmoid.configuration.zoom / 100   // growth of the icon right under the mouse
    readonly property real lift: 2      // pixels it moves away from the screen edge
    readonly property var plugins: ["org.kde.plasma.icontasks", "org.kde.plasma.taskmanager",
        "org.kde.plasma.kickoff", "org.kde.plasma.kicker", "org.kde.plasma.kickerdash"]
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property Item surface: Window.window?.contentItem ?? null
    property list<QtObject> lifts
    property Item taskList: null

    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    fullRepresentation: Item {}

    function findIcons(item: Item, found: var): void {
        for (const child of item.children) {
            if (!child.visible || child.indicatorScale !== undefined) {     // the small speaker is not an app icon
                continue;
            }
            if (child.roundToIconSize !== undefined && child.source !== undefined && Math.min(child.width, child.height) >= 20) {
                // The taskbar keeps the icon and its badge in one box: move them together
                found.push({target: child.anchors.fill === item ? item : child, icon: child});
                return;
            }
            findIcons(child, found);
        }
    }

    function findApplets(item: Item, found: var): void {
        for (const child of item.children) {
            const name = child.plasmoid?.pluginName ?? "";
            if (name === "org.kde.plasma.kickoff") {
                middle.launcher = child;
            }
            if (plugins.includes(name)) {
                const icons = [];
                findIcons(child, icons);
                for (const i of icons) {
                    found.push({target: i.target, icon: i.icon, applet: child});
                }
                continue;
            }
            if (name === "org.kde.plasma.networkmanagement") {
                network.applet = child.plasmoid;
            }
            findApplets(child, found);
        }
    }

    function rescan(): void {
        const found = [];
        if (surface) {
            findApplets(surface, found);
        }
        const kept = [];
        for (const l of lifts) {
            if (l.target && found.some(f => f.target === l.target)) {
                kept.push(l);
            } else {
                l.release();
            }
        }
        for (const f of found) {
            if (!kept.some(l => l.target === f.target)) {
                kept.push(liftComponent.createObject(root, f));
            }
        }
        lifts = kept;
    }

    function taskOf(item: Item): Item {
        while (item && !(item.tasksRoot && item.model)) {
            item = item.parent;
        }
        return item;
    }

    function publishPositions(): void {
        const task = lifts.map(l => l.task).find(t => t) ?? null;
        taskList = task?.parent ?? null;
        if (taskList && typeof task.tasksRoot.publishIconGeometries === "function") {
            task.tasksRoot.publishIconGeometries(taskList.children);
        }
    }

    // The part of a widget that knows whether the mouse is on it. The panel as a whole loses the mouse while a tooltip is shown.
    function sensorOf(item: Item): Item {
        const items = [item];
        while (items.length) {
            const next = items.shift();
            if (next.containsMouse !== undefined) {
                return next;
            }
            items.push(...next.children);
        }
        return null;
    }

    RoundPopups {}

    MiddleMenu {
        id: middle
        parent: root.surface ?? root
        active: Plasmoid.configuration.middleMenu
    }

    // After the start the colors are looked after, in case they are missing. The wheel is set up once, then only when its box changes.
    readonly property bool appColors: Plasmoid.configuration.appColors
    readonly property bool wheelOpacity: Plasmoid.configuration.wheelOpacity
    onAppColorsChanged: if (appColors) apps.item?.run("colors")
    readonly property bool lockScreen: Plasmoid.configuration.lockScreen
    onLockScreenChanged: apps.item?.run(lockScreen ? "lock-on" : "lock-off")
    readonly property bool smoothAnimations: Plasmoid.configuration.smoothAnimations
    // Plasma puts notifications at the right end of the panel. Under a short one in the middle that looks like a mistake.
    readonly property bool middleNotices: Plasmoid.configuration.middleNotices
    readonly property string noticePlace: Plasmoid.location === PlasmaCore.Types.TopEdge ? "TopCenter" : "BottomCenter"
    onMiddleNoticesChanged: apps.item?.run(middleNotices ? "notices-on " + noticePlace : "notices-off")
    onNoticePlaceChanged: if (middleNotices) apps.item?.run("notices-move " + noticePlace)
    onWheelOpacityChanged: apps.item?.run(wheelOpacity ? "wheel-on" : "wheel-off")
    onSmoothAnimationsChanged: apps.item?.run(smoothAnimations ? "smooth-on" : "smooth-off")
    readonly property bool glassApps: Plasmoid.configuration.glassApps
    onGlassAppsChanged: apps.item?.run(glassApps ? "style-on" : "style-off")
    // A new color scheme means a new theme. It arrives in steps, so wait for the last one.
    // (Kirigami's colors stay black in an invisible widget.)
    SystemPalette {
        id: colors
        onPaletteChanged: themeChange.restart()
    }
    Timer {
        id: themeChange
        interval: 1500
        running: true
        onTriggered: {
            if (root.appColors && known !== String(colors.window)) {
                apps.item?.run(known === "" ? "colors" : "follow");
            }
            if (root.lockScreen && known !== String(colors.window)) {
                apps.item?.run("lock-on");
            }
            if (root.glassApps && known !== String(colors.window)) {
                apps.item?.run("style-on");
            }
            if (root.smoothAnimations && known === "") {
                apps.item?.run("smooth-on");
            }
            if (root.wheelOpacity && !Plasmoid.configuration.wheelSet) {
                apps.item?.run("wheel-first");
            }
            Plasmoid.configuration.wheelSet = true;
            if (root.middleNotices && !Plasmoid.configuration.noticesSet) {
                apps.item?.run("notices-first " + root.noticePlace);
            }
            Plasmoid.configuration.noticesSet = true;
            known = String(colors.window);
        }
        property string known: ""
    }
    Loader {
        id: apps
        source: "Apps.qml"
    }

    NetworkIcon {
        id: network
        enabled: Plasmoid.configuration.quietNetwork
    }

    HoverHandler {
        id: hover
        parent: root.surface ?? root
        onHoveredChanged: {
            if (hovered) {
                root.rescan();
            }
        }
    }

    // Report the positions once the icons have settled
    Timer {
        id: settle
        interval: 700
        running: true
        onTriggered: {
            root.rescan();
            root.publishPositions();
            if ((!root.taskList || !network.applet) && tries++ < 20) {
                restart();   // the panel is still loading
            }
        }
        property int tries: 0
    }

    Connections {
        target: root.taskList
        function onChildrenChanged(): void { settle.restart(); }
        function onWidthChanged(): void { settle.restart(); }
    }

    Connections {
        target: root.surface
        function onWidthChanged(): void { settle.restart(); }
        function onHeightChanged(): void { settle.restart(); }
    }

    Component {
        id: liftComponent

        QtObject {
            id: liftObject

            required property Item target
            required property Item icon
            required property Item applet
            readonly property Item task: root.taskOf(target)
            readonly property Item sensor: root.sensorOf(task ?? applet)
            property Item count: null
            property Item unread: null
            property Item line: null
            // For the number of notifications Plasma draws a picture of the icon with a hole in it, and the number in the hole.
            // UnreadCount.qml shows the number instead: hide all of that, and bring the icon itself back.
            readonly property Item plainUnread: task ? icon?.parent?.item ?? null : null
            onPlainUnreadChanged: showPlainUnread(false)
            function showPlainUnread(shown: bool): void {
                const picture = [...(plainUnread?.children ?? [])].find(c => c.sourceItem === icon && c.hideSource !== undefined);
                if (picture) {
                    picture.hideSource = shown && root.GraphicsInfo.api !== GraphicsInfo.Software;
                    plainUnread.visible = shown;
                }
            }
            // The speaker of an app that plays sound. It goes together with Plasma's own.
            readonly property Item speaker: applet.plasmoid?.pluginName === "org.kde.plasma.icontasks" ? task?.audioStreamIcon ?? null : null
            onSpeakerChanged: if (ready) addSpeaker()
            property bool ready: false      // the handler also runs while this object is still being made
            property Item speakerBadge: null
            readonly property Connections moves: Connections {
                target: liftObject.task
                function onXChanged(): void { settle.restart(); }
                function onYChanged(): void { settle.restart(); }
            }
            property real amount: sensor?.containsMouse ? 1 : 0      // grows exactly where a click reaches the icon
            Behavior on amount {
                NumberAnimation {
                    duration: Kirigami.Units.longDuration * 0.75
                    easing.type: Easing.OutCubic
                }
            }
            // A picture that is only stretched gets blurry. While the icon is large it is drawn in that size, and made smaller on the way there.
            readonly property bool large: amount > 0 && root.zoom > 0
            readonly property bool fills: icon?.anchors.fill === target
            property real growth: root.zoom     // in whole pixels, so that the large picture fits exactly
            onLargeChanged: large ? sharpen() : rest()
            function sharpen(): void {
                if (!ready || !large || !fills || !icon || !target) {
                    return;
                }
                const box = Math.min(target.width, target.height);
                const small = task ? box - 2 * Math.round(box * 0.1) : Math.min(icon.paintedWidth, icon.paintedHeight);    // the size in rest()
                if (small <= 0) {
                    return;     // too early, see resized
                }
                const size = small + 2 * Math.round(small * root.zoom / 2);
                icon.roundToIconSize = false;
                icon.anchors.margins = (box - size) / 2;
                icon.scale = small / size;
                growth = size / small - 1;
                grow();
            }
            // The button of an app that starts is new, and the mouse is on it before it has its size
            readonly property Connections resized: Connections {
                target: liftObject.target
                function onWidthChanged(): void { liftObject.sharpen(); }
                function onHeightChanged(): void { liftObject.sharpen(); }
            }
            function grow(): void {
                if (target) {
                    target.scale = 1 + growth * amount;
                }
            }
            function rest(): void {
                if (!fills || !icon || !target) {
                    return;
                }
                icon.scale = 1;
                icon.roundToIconSize = !task;
                // Plasma only draws icons in fixed sizes, 32 and then 48. Let those of apps follow the size of the panel.
                icon.anchors.margins = task ? Qt.binding(() => Math.round(Math.min(target?.width ?? 0, target?.height ?? 0) * 0.1)) : 0;
            }
            readonly property Translate shift: Translate {
                x: Plasmoid.location === PlasmaCore.Types.LeftEdge ? root.lift * liftObject.amount
                    : Plasmoid.location === PlasmaCore.Types.RightEdge ? -root.lift * liftObject.amount : 0
                y: Plasmoid.location === PlasmaCore.Types.TopEdge ? root.lift * liftObject.amount
                    : root.vertical ? 0 : -root.lift * liftObject.amount
            }

            onAmountChanged: grow()
            Component.onCompleted: {
                target.transform = [shift];
                if (task) {
                    rest();
                    icon.active = false;    // growing is enough: Plasma would also turn it pale under the mouse
                    count = countComponent.createObject(target, {icon: icon, task: task, enabled: Qt.binding(() => Plasmoid.configuration.windowCount)});
                    unread = unreadComponent.createObject(target, {icon: icon, task: task});
                    line = lineComponent.createObject(task, {icon: icon, task: task});
                }
                ready = true;
                addSpeaker();
                sharpen();
            }

            function addSpeaker(): void {
                if (speakerBadge && speakerBadge.speaker !== speaker) {
                    speakerBadge.release();
                    speakerBadge = null;
                }
                if (speaker && !speakerBadge) {
                    speakerBadge = speakerComponent.createObject(target, {icon: icon, speaker: speaker, task: task});
                }
            }

            function release(): void {
                count?.destroy();
                unread?.destroy();
                showPlainUnread(true);
                line?.release();
                speakerBadge?.release();
                if (icon && fills) {
                    icon.scale = 1;
                    icon.roundToIconSize = true;
                    icon.anchors.margins = 0;
                }
                if (icon && task) {
                    icon.active = Qt.binding(() => task.highlighted);
                }
                if (target) {
                    target.scale = 1;
                    target.transform = [];
                }
                destroy();
            }
        }
    }

    Component {
        id: countComponent
        WindowCount {}
    }

    Component {
        id: unreadComponent
        UnreadCount {}
    }

    Component {
        id: lineComponent
        ProgressLine {}
    }

    Component {
        id: speakerComponent
        SpeakerBadge {}
    }

    Component.onDestruction: {
        network.enabled = false;
        middle.active = false;
        for (const l of lifts) {
            l.release();
        }
    }
}
