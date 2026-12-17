// Applies Obsidian Peaks wallpaper, Editorial Clock, and floating bottom-left / bottom-right docks.
// Safe to run via: qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat tools/apply-layout.js)"

var allDesktops = desktops();
for (var i = 0; i < allDesktops.length; i++) {
    var d = allDesktops[i];
    d.wallpaperPlugin = "com.obsidian.peaks";
    d.currentConfigGroup = ["Wallpaper", "com.obsidian.peaks", "General"];
    d.writeConfig("showSpotifyPill", false);

    // Add Editorial Clock on primary desktop if not already present
    if (i === 0) {
        var hasClock = false;
        var widgets = d.widgets();
        for (var j = 0; j < widgets.length; j++) {
            if (widgets[j].type === "com.obsidian.editorialclock") {
                hasClock = true;
                break;
            }
        }
        if (!hasClock) {
            d.addWidget("com.obsidian.editorialclock");
        }
    }
}

function hasPanelWidget(pluginId) {
    var pList = panels();
    for (var i = 0; i < pList.length; i++) {
        var wList = pList[i].widgets();
        for (var j = 0; j < wList.length; j++) {
            if (wList[j].type === pluginId) {
                return true;
            }
        }
    }
    return false;
}

if (!hasPanelWidget("com.obsidian.sysdock")) {
    var leftDock = new Panel();
    leftDock.location = "bottom";
    leftDock.alignment = "left";
    leftDock.floating = true;
    leftDock.height = 50;
    leftDock.lengthMode = "fit";
    leftDock.hiding = "dodgewindows";
    leftDock.opacity = "translucent";
    leftDock.addWidget("com.obsidian.sysdock");
}

if (!hasPanelWidget("com.obsidian.mediadock")) {
    var rightDock = new Panel();
    rightDock.location = "bottom";
    rightDock.alignment = "right";
    rightDock.floating = true;
    rightDock.height = 50;
    rightDock.lengthMode = "fit";
    rightDock.hiding = "dodgewindows";
    rightDock.opacity = "translucent";
    rightDock.addWidget("com.obsidian.mediadock");
}
