/*
    SPDX-FileCopyrightText: 2026 wirekurosastak
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// An invisible widget: it watches the mouse over its panel and lifts the app icon under it,
// and its neighbours a little, like a dock. If a Plasma update changes the panel's structure,
// no icons are found and the panel simply behaves as usual.
//
// It also keeps the icon positions that the window manager knows up to date. Plasma's taskbar does not
// always report them again after the icons shift, for example when a pinned app opens, and then the
// minimize animation (such as Magic Lamp) flies to the wrong icon.
//
// And it shows how many windows an app has, see WindowCount.qml, and looks after the network icon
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
            if (!child.visible) {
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
                findIcons(child, found);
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

    function update(): void {
        for (const l of lifts) {
            if (!l.target) {
                continue;
            }
            if (!hover.hovered) {
                l.amount = 0;
                continue;
            }
            const base = l.target.parent;
            const center = base.mapToItem(surface, l.target.x + l.target.width / 2, l.target.y + l.target.height / 2);
            const distance = vertical ? Math.abs(hover.point.position.y - center.y) : Math.abs(hover.point.position.x - center.x);
            const reach = (vertical ? surface.width : surface.height) * 1.3;
            l.amount = distance < reach ? (1 + Math.cos(Math.PI * distance / reach)) / 2 : 0;
        }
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
    readonly property bool smoothAnimations: Plasmoid.configuration.smoothAnimations
    onWheelOpacityChanged: apps.item?.run(wheelOpacity ? "wheel-on" : "wheel-off")
    onSmoothAnimationsChanged: apps.item?.run(smoothAnimations ? "smooth-on" : "smooth-off")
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
            if (root.smoothAnimations && known === "") {
                apps.item?.run("smooth-on");
            }
            if (root.wheelOpacity && !Plasmoid.configuration.wheelSet) {
                apps.item?.run("wheel-first");
            }
            Plasmoid.configuration.wheelSet = true;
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
            root.update();
        }
    }

    // Follow the mouse once per drawn frame. A fast mouse reports far more often than that.
    // Watch the position, not the handler's point: Qt reports a resting mouse again after every frame, and that would never end.
    readonly property point mouse: hover.point.position
    property bool moved: false
    onMouseChanged: moved = true
    FrameAnimation {
        running: root.moved && hover.hovered
        onTriggered: {
            root.moved = false;
            root.update();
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
            root.update();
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
            readonly property Item task: root.taskOf(target)
            property Item count: null
            readonly property Connections moves: Connections {
                target: liftObject.task
                function onXChanged(): void { settle.restart(); }
                function onYChanged(): void { settle.restart(); }
            }
            property real amount: 0
            Behavior on amount {
                NumberAnimation {
                    duration: Kirigami.Units.shortDuration
                    easing.type: Easing.OutCubic
                }
            }
            readonly property Translate shift: Translate {
                x: Plasmoid.location === PlasmaCore.Types.LeftEdge ? root.lift * liftObject.amount
                    : Plasmoid.location === PlasmaCore.Types.RightEdge ? -root.lift * liftObject.amount : 0
                y: Plasmoid.location === PlasmaCore.Types.TopEdge ? root.lift * liftObject.amount
                    : root.vertical ? 0 : -root.lift * liftObject.amount
            }

            onAmountChanged: {
                if (target) {
                    target.scale = 1 + root.zoom * amount;
                }
            }
            Component.onCompleted: {
                target.transform = [shift];
                if (task) {
                    // Plasma only draws icons in fixed sizes, 32 and then 48. Let them follow the size of the panel.
                    icon.roundToIconSize = false;
                    icon.anchors.margins = Qt.binding(() => Math.round(Math.min(target?.width ?? 0, target?.height ?? 0) * 0.1));
                    icon.active = false;    // growing is enough: Plasma would also turn it pale under the mouse
                    count = countComponent.createObject(target, {icon: icon, task: task, enabled: Qt.binding(() => Plasmoid.configuration.windowCount)});
                }
            }

            function release(): void {
                count?.destroy();
                if (icon && task) {
                    icon.roundToIconSize = true;
                    icon.anchors.margins = 0;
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

    Component.onDestruction: {
        network.enabled = false;
        middle.active = false;
        for (const l of lifts) {
            l.release();
        }
    }
}
