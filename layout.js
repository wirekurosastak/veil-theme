loadTemplate("org.kde.plasma.desktop.defaultPanel")

panels().forEach(function (panel) {
    panel.lengthMode = "fit";
    panel.floating = true;
    panel.height = 2 * Math.ceil(gridUnit * 2.75 / 2);    // a little taller than Plasma's 2.5
    panel.opacity = "translucent";
    // Lifts the icon under the mouse, and shows the network icon only on Wi-Fi or without internet
    if (knownWidgetTypes.indexOf("wirekurosastak.dock") >= 0) {
        var dock = panel.addWidget("wirekurosastak.dock");
        dock.currentConfigGroup = ["General"];
        dock.writeConfig("appColors", true);    // Konsole, KWrite and Kate too
        dock.writeConfig("middleMenu", true);
    }
    panel.widgets("org.kde.plasma.systemtray").forEach(setUpTray);
});

desktopsForActivity(currentActivity()).forEach(function (desktop) {
    desktop.wallpaperPlugin = "org.kde.image";
});

// Notifications, clipboard, media player, removable devices and KDE Connect stay behind the tray's arrow
function setUpTray(tray) {
    var hide = ["org.kde.plasma.notifications", "org.kde.plasma.clipboard", "org.kde.plasma.mediacontroller", "org.kde.plasma.devicenotifier", "org.kde.kdeconnect"];
    tray.currentConfigGroup = ["General"];
    var hidden = String(tray.readConfig("hiddenItems") || "").split(",").filter(function (x) {
        return x.length > 0 && hide.indexOf(x) < 0;
    });
    tray.writeConfig("hiddenItems", hidden.concat(hide).join(","));
    tray.reloadConfig();
}
