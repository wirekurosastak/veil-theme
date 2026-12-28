import QtQuick
import org.kde.ksvg as KSvg
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3

// Prints the margins Plasma reads from every frame of the active Plasma style. check.py compares them with Breeze.
Item {
    readonly property var frames: ({
        "widgets/tasks": ["normal", "hover", "focus", "attention", "minimized", "progress"],
        "widgets/tabbar": ["south-active-tab", "north-active-tab", "west-active-tab", "east-active-tab"],
        "widgets/viewitem": ["normal", "hover", "selected"], "widgets/listitem": ["normal", "hover", "pressed", "section"],
        "widgets/button": ["normal", "pressed", "hover", "focus", "toolbutton-hover", "toolbutton-pressed", "toolbutton-focus", "shadow"],
        "widgets/lineedit": ["base", "hover", "focus", "focusframe"], "widgets/plasmoidheading": ["header", "footer"],
        "widgets/frame": ["plain", "raised", "sunken"], "widgets/menubaritem": ["normal", "hover", "pressed"], "widgets/pager": ["normal", "hover", "active"],
        "widgets/panel-background": ["", "thick"], "widgets/background": [""], "widgets/translucentbackground": [""], "dialogs/background": [""],
        "widgets/tooltip": [""], "solid/widgets/tooltip": [""], "solid/widgets/panel-background": [""], "solid/dialogs/background": [""]
    })

    Component {
        id: component
        KSvg.FrameSvgItem { width: 100; height: 100 }
    }

    Component.onCompleted: {
        for (const image in frames) {
            for (const prefix of frames[image]) {
                const f = component.createObject(this, {imagePath: image, prefix: prefix});
                const sides = m => [m.left, m.top, m.right, m.bottom].map(v => v.toFixed(1)).join(" ");
                console.warn(`FRAME ${image}/${prefix} margins ${sides(f.margins)} insets ${sides(f.inset)}`);
                f.destroy();
            }
        }
        Qt.quit();
    }
}
