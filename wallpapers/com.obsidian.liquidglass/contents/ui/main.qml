import QtQuick
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

WallpaperItem {
    id: root

    // Matches Nordic Gunmetal deep background so Plasma tinting stays coherent
    accentColor: "#8ec2ff"

    property bool enableAudio: Boolean(root.configuration.enableAudio)
    property bool enableSystem: Boolean(root.configuration.enableSystem)
    property bool enableCursor: Boolean(root.configuration.enableCursor)
    property bool enableTimeBattery: Boolean(root.configuration.enableTimeBattery)
    property bool pauseOnMaximized: Boolean(root.configuration.pauseOnMaximized)
    property bool enableSpotifyColor: Boolean(root.configuration.enableSpotifyColor)
    property bool showSpotifyPill: Boolean(root.configuration.showSpotifyPill)
    property real intensity: Number(root.configuration.intensity || 1.0)

    // Live smoothed telemetry targets
    property real targetBass: 0.0
    property real targetMid: 0.0
    property real targetTreble: 0.0
    property real targetCpu: 0.1
    property real targetProfile: 0.5
    property real targetNight: 0.35
    property real batteryPct: 100
    property bool onAc: true

    // Spotify MPRIS2 targets
    property bool spotifyPlaying: false
    property string spotifyTitle: ""
    property string spotifyArtist: ""
    property string spotifyArtId: ""
    property real targetAccentR: 0.557
    property real targetAccentG: 0.761
    property real targetAccentB: 1.000

    property real targetMouseX: 0.5
    property real targetMouseY: 0.5
    property bool mouseActive: false

    // Maximized / fullscreen window detection on current desktop
    property bool hasCoveringWindow: false

    TaskManager.VirtualDesktopInfo {
        id: vdInfo
    }

    TaskManager.ActivityInfo {
        id: activityInfo
    }

    TaskManager.TasksModel {
        id: tasksModel
        sortMode: TaskManager.TasksModel.SortVirtualDesktop
        groupMode: TaskManager.TasksModel.GroupDisabled
        activity: activityInfo.currentActivity
        filterByActivity: true
        filterMinimized: true

        onCountChanged: Qt.callLater(root.updateWindowCoverage)
        onDataChanged: Qt.callLater(root.updateWindowCoverage)
        onRowsInserted: Qt.callLater(root.updateWindowCoverage)
        onRowsRemoved: Qt.callLater(root.updateWindowCoverage)

        Component.onCompleted: {
            if (tasksModel.hasOwnProperty("filterByCurrentVirtualDesktop")) {
                tasksModel.filterByCurrentVirtualDesktop = true;
            } else {
                tasksModel.virtualDesktop = Qt.binding(function() {
                    return vdInfo.currentDesktop;
                });
                tasksModel.filterByVirtualDesktop = true;
            }
        }
    }

    function updateWindowCoverage() {
        var covered = false;
        for (var i = 0; i < tasksModel.count; i++) {
            var idx = tasksModel.index(i, 0);
            var isWin = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsWindow);
            if (!isWin) continue;
            var isMin = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsMinimized);
            if (isMin) continue;
            var isMax = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsMaximized);
            var isFs  = tasksModel.data(idx, TaskManager.AbstractTasksModel.IsFullScreen);
            if (isMax || isFs) {
                covered = true;
                break;
            }
        }
        hasCoveringWindow = covered;
    }

    readonly property bool paused: pauseOnMaximized && hasCoveringWindow
    readonly property bool lowBatteryThrottle: enableTimeBattery && !onAc && batteryPct <= 25

    function pollTelemetry() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "http://127.0.0.1:38421/state.json");
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && (xhr.status === 200 || xhr.status === 0)) {
                if (!xhr.responseText || xhr.responseText.length < 2) return;
                try {
                    var d = JSON.parse(xhr.responseText);
                    if (typeof d.bass === "number") targetBass = d.bass;
                    if (typeof d.mid === "number") targetMid = d.mid;
                    if (typeof d.treble === "number") targetTreble = d.treble;
                    if (typeof d.cpu === "number") targetCpu = d.cpu;
                    if (typeof d.profile === "number") targetProfile = d.profile;
                    if (typeof d.night === "number") targetNight = d.night;
                    if (typeof d.battery === "number") batteryPct = d.battery;
                    if (typeof d.on_ac === "boolean") onAc = d.on_ac;
                    if (typeof d.spotify_playing === "boolean") spotifyPlaying = d.spotify_playing;
                    if (typeof d.spotify_title === "string") spotifyTitle = d.spotify_title;
                    if (typeof d.spotify_artist === "string") spotifyArtist = d.spotify_artist;
                    if (typeof d.spotify_art_id === "string") spotifyArtId = d.spotify_art_id;
                    if (typeof d.accent_r === "number") {
                        var useSpotify = root.enableSpotifyColor && (root.spotifyPlaying || root.spotifyTitle.length > 0);
                        if (useSpotify) {
                            targetAccentR = d.accent_r;
                            targetAccentG = d.accent_g;
                            targetAccentB = d.accent_b;
                        } else if (typeof d.base_accent_r === "number") {
                            targetAccentR = d.base_accent_r;
                            targetAccentG = d.base_accent_g;
                            targetAccentB = d.base_accent_b;
                        } else {
                            targetAccentR = d.accent_r;
                            targetAccentG = d.accent_g;
                            targetAccentB = d.accent_b;
                        }
                        if (root.paused) {
                            shader.uSpotifyAccent = Qt.vector4d(targetAccentR, targetAccentG, targetAccentB, 1.0);
                        }
                    }
                } catch (e) {
                }
            }
        };
        xhr.send();
    }

    Timer {
        id: telemetryTimer
        interval: root.paused ? 1500 : (lowBatteryThrottle ? 250 : 50)
        repeat: true
        running: root.enableAudio || root.enableSystem || root.enableTimeBattery
        triggeredOnStart: true
        onTriggered: root.pollTelemetry()
    }

    FrameAnimation {
        id: frameAnim
        running: !root.paused
        property real accumDt: 0.0
        onTriggered: {
            var dt = Math.min(0.05, frameTime);
            if (root.lowBatteryThrottle) {
                accumDt += dt;
                if (accumDt < 0.05) return; // cap to ~20 FPS on low battery
                dt = accumDt;
                accumDt = 0.0;
            }

            // Smooth telemetry values cleanly
            var audioBlend = Math.min(1.0, dt * 14.0);
            var sysBlend = Math.min(1.0, dt * 3.0);

            var tb = root.enableAudio ? root.targetBass : 0.0;
            var tm = root.enableAudio ? root.targetMid : 0.0;
            var tt = root.enableAudio ? root.targetTreble : 0.0;

            shader.uBass   += (tb - shader.uBass) * audioBlend;
            shader.uMid    += (tm - shader.uMid) * audioBlend;
            shader.uTreble += (tt - shader.uTreble) * audioBlend;

            var tc = root.enableSystem ? root.targetCpu : 0.12;
            var tp = root.enableSystem ? root.targetProfile : 0.5;
            var tn = root.enableTimeBattery ? root.targetNight : 0.35;

            shader.uCpu     += (tc - shader.uCpu) * sysBlend;
            shader.uProfile += (tp - shader.uProfile) * sysBlend;
            shader.uNight   += (tn - shader.uNight) * sysBlend;

            var mx = root.enableCursor ? root.targetMouseX : 0.5;
            var my = root.enableCursor ? root.targetMouseY : 0.5;
            var mouseBlend = Math.min(1.0, dt * 12.0);
            var oldMx = shader.uMouse.x;
            var oldMy = shader.uMouse.y;
            var newMx = oldMx + (mx - oldMx) * mouseBlend;
            var newMy = oldMy + (my - oldMy) * mouseBlend;
            shader.uMouse = Qt.vector2d(newMx, newMy);

            var safeDt = Math.max(0.008, dt);
            var vxInst = (newMx - oldMx) / safeDt;
            var vyInst = (newMy - oldMy) / safeDt;
            var spdInst = Math.min(1.0, Math.sqrt(vxInst * vxInst + vyInst * vyInst) * 0.55);
            if (!root.enableCursor) {
                vxInst = 0.0;
                vyInst = 0.0;
                spdInst = 0.0;
            }
            var oldE = shader.uMouseVel.z;
            var eBlend = (spdInst > oldE) ? Math.min(1.0, dt * 14.0) : Math.min(1.0, dt * 2.4);
            var newE = oldE + (spdInst - oldE) * eBlend;
            var targetPresence = (root.enableCursor && root.mouseActive) ? 1.0 : 0.0;
            var newP = shader.uMouseVel.w + (targetPresence - shader.uMouseVel.w) * Math.min(1.0, dt * 5.0);
            var vBlend = Math.min(1.0, dt * 8.0);
            shader.uMouseVel = Qt.vector4d(
                shader.uMouseVel.x + (Math.max(-2.0, Math.min(2.0, vxInst)) - shader.uMouseVel.x) * vBlend,
                shader.uMouseVel.y + (Math.max(-2.0, Math.min(2.0, vyInst)) - shader.uMouseVel.y) * vBlend,
                newE,
                newP
            );

            // Smooth transition to live palette or Spotify album accent color
            var spBlend = Math.min(1.0, dt * 3.0);
            var targetMix = 1.0;
            shader.uSpotifyAccent = Qt.vector4d(
                shader.uSpotifyAccent.x + (root.targetAccentR - shader.uSpotifyAccent.x) * spBlend,
                shader.uSpotifyAccent.y + (root.targetAccentG - shader.uSpotifyAccent.y) * spBlend,
                shader.uSpotifyAccent.z + (root.targetAccentB - shader.uSpotifyAccent.z) * spBlend,
                shader.uSpotifyAccent.w + (targetMix - shader.uSpotifyAccent.w) * spBlend
            );

            // Dynamic flow speed reacts smoothly to profile + CPU + audio
            var speedMult = 0.45 + shader.uProfile * 0.55 + shader.uCpu * 0.45 + shader.uBass * 0.55;
            if (root.lowBatteryThrottle) speedMult *= 0.55;
            shader.uTime += dt * speedMult;
        }
    }

    ShaderEffect {
        id: shader
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("liquidglass.frag.qsb")

        property real uTime: 0.0
        property real uBass: 0.0
        property real uMid: 0.0
        property real uTreble: 0.0
        property real uCpu: 0.12
        property real uProfile: 0.5
        property real uNight: 0.35
        property real uIntensity: root.intensity
        property vector2d uResolution: Qt.vector2d(width, height)
        property vector2d uMouse: Qt.vector2d(0.5, 0.5)
        property vector4d uSpotifyAccent: Qt.vector4d(0.557, 0.761, 1.0, 1.0)
        property vector4d uMouseVel: Qt.vector4d(0.0, 0.0, 0.0, 0.0)
    }

    // Minimalist passive Spotify "Now Playing" Nordic Gunmetal capsule above the bottom dock
    Rectangle {
        id: spotifyPill
        readonly property bool activeTrack: root.showSpotifyPill && root.spotifyPlaying && root.spotifyTitle.length > 0
        readonly property color liveBorder: root.enableSpotifyColor
            ? Qt.rgba(shader.uSpotifyAccent.x, shader.uSpotifyAccent.y, shader.uSpotifyAccent.z, 0.72)
            : Qt.rgba(0.557, 0.761, 1.0, 0.65)

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 86
        height: 54
        width: Math.min(440, Math.max(220, pillRow.implicitWidth + 28))
        radius: 16
        color: "#cc0f141e"
        border.width: 1
        border.color: liveBorder
        opacity: activeTrack ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation { duration: 350 }
        }

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 11

            Rectangle {
                width: 38
                height: 38
                radius: 7
                color: "#141b28"
                border.width: 1
                border.color: spotifyPill.liveBorder
                anchors.verticalCenter: parent.verticalCenter

                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    source: root.spotifyArtId.length > 0
                        ? ("http://127.0.0.1:38421/art.jpg?v=" + root.spotifyArtId)
                        : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    text: root.spotifyTitle
                    color: "#eef4ff"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: Math.min(290, implicitWidth)
                }

                Text {
                    text: root.spotifyArtist
                    color: "#9db0ca"
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    width: Math.min(290, implicitWidth)
                }
            }

            Rectangle {
                width: 7
                height: 7
                radius: 3.5
                anchors.verticalCenter: parent.verticalCenter
                color: root.enableSpotifyColor
                    ? Qt.rgba(shader.uSpotifyAccent.x, shader.uSpotifyAccent.y, shader.uSpotifyAccent.z, 0.95)
                    : "#8ec2ff"
                scale: 0.85 + Math.min(0.65, shader.uBass * 0.8)
            }
        }
    }

    Item {
        id: cursorOverlay
        parent: root.Window.contentItem ? root.Window.contentItem : root
        anchors.fill: parent
        z: 99999
        enabled: root.enableCursor && !root.paused

        HoverHandler {
            id: globalHover
            enabled: cursorOverlay.enabled
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            blocking: false
            grabPermissions: PointerHandler.TakeOverForbidden
            onPointChanged: {
                if (cursorOverlay.width > 0 && cursorOverlay.height > 0) {
                    root.targetMouseX = Math.max(0.0, Math.min(1.0, point.position.x / cursorOverlay.width));
                    root.targetMouseY = Math.max(0.0, Math.min(1.0, point.position.y / cursorOverlay.height));
                    root.mouseActive = true;
                }
            }
            onHoveredChanged: {
                if (!hovered) root.mouseActive = false;
            }
        }
    }

    Component.onCompleted: {
        updateWindowCoverage();
        pollTelemetry();
    }
}
