import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    Mpris.Mpris2Model {
        id: mpris2Model
        onRowsInserted: root.playerCount = mpris2Model.rowCount()
        onRowsRemoved: root.playerCount = mpris2Model.rowCount()
        onModelReset: root.playerCount = mpris2Model.rowCount()
    }

    property int playerCount: 0
    property real displayPosUs: 0
    property color accentColor: "#8ec2ff"

    readonly property var player: mpris2Model.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool isPlaying: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string trackTitle: hasPlayer && player.track && player.track.length > 0
        ? player.track
        : (hasPlayer && player.identity ? player.identity : "Sin reproducción")
    readonly property string artistName: hasPlayer && player.artist ? player.artist : ""
    readonly property string artSource: hasPlayer && player.artUrl ? player.artUrl : ""
    readonly property real trackLengthUs: hasPlayer && player.length > 0 ? player.length : 0
    readonly property real progressRatio: trackLengthUs > 0
        ? Math.max(0.0, Math.min(1.0, displayPosUs / trackLengthUs))
        : 0.0

    onPlayerChanged: {
        playerCount = mpris2Model.rowCount();
        displayPosUs = hasPlayer ? player.position : 0;
    }

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() {
            if (root.hasPlayer) root.displayPosUs = root.player.position;
        }
        function onTrackChanged() {
            if (root.hasPlayer) root.displayPosUs = root.player.position;
        }
    }

    Timer {
        interval: 1000
        running: root.isPlaying && root.trackLengthUs > 0
        repeat: true
        onTriggered: {
            root.displayPosUs = Math.min(root.trackLengthUs, root.displayPosUs + 1000000);
        }
    }

    function pollAccent() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "http://127.0.0.1:38421/state.json");
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && (xhr.status === 200 || xhr.status === 0)) {
                try {
                    var d = JSON.parse(xhr.responseText);
                    if (typeof d.accent_r === "number" && typeof d.accent_g === "number" && typeof d.accent_b === "number") {
                        root.accentColor = Qt.rgba(d.accent_r, d.accent_g, d.accent_b, 1.0);
                    }
                } catch (e) {}
            }
        };
        xhr.send();
    }

    function postAction(path) {
        var xhr = new XMLHttpRequest();
        xhr.open("POST", "http://127.0.0.1:38421" + path);
        xhr.send();
    }

    Timer {
        interval: 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollAccent()
    }

    Component.onCompleted: {
        playerCount = mpris2Model.rowCount();
        if (hasPlayer) displayPosUs = player.position;
        pollAccent();
    }

    component MediaBtn: QQC2.AbstractButton {
        id: btn
        property string iconSource: ""
        property bool primary: false
        property string tipText: ""

        implicitWidth: primary ? 30 : 26
        implicitHeight: primary ? 30 : 26
        focusPolicy: Qt.TabFocus
        hoverEnabled: true

        Accessible.name: tipText
        QQC2.ToolTip.visible: hovered && tipText.length > 0
        QQC2.ToolTip.delay: 450
        QQC2.ToolTip.text: tipText

        background: Rectangle {
            radius: btn.primary ? 15 : 7
            color: {
                if (!btn.enabled) return "transparent";
                if (btn.down) return btn.primary ? "#6b8ab5" : Qt.rgba(142 / 255, 194 / 255, 255 / 255, 0.24);
                if (btn.hovered) return btn.primary ? "#5878a3" : Qt.rgba(255, 255, 255, 0.12);
                return btn.primary ? Qt.rgba(142 / 255, 194 / 255, 255 / 255, 0.16) : "transparent";
            }
            border.width: btn.activeFocus ? 1 : 0
            border.color: root.accentColor
        }

        contentItem: Kirigami.Icon {
            anchors.centerIn: parent
            implicitWidth: btn.primary ? 16 : 15
            implicitHeight: btn.primary ? 16 : 15
            source: btn.iconSource
            color: btn.enabled ? "#f2f6fc" : "#5e6d85"
            isMask: true
        }

        HoverHandler {
            cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor
        }
    }

    fullRepresentation: Item {
        implicitWidth: Math.min(390, contentRow.implicitWidth + 14)
        implicitHeight: 44
        Layout.minimumWidth: Math.min(390, contentRow.implicitWidth + 14)
        Layout.preferredWidth: Math.min(390, contentRow.implicitWidth + 14)
        Layout.maximumWidth: 390
        Layout.minimumHeight: 40
        Layout.preferredHeight: 44
        Layout.fillHeight: true

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
                if (event.angleDelta.y > 0) {
                    root.postAction("/volume-up");
                } else if (event.angleDelta.y < 0) {
                    root.postAction("/volume-down");
                }
            }
        }

        RowLayout {
            id: contentRow
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 7
            spacing: 10

            // Album artwork + raise player on click
            QQC2.AbstractButton {
                id: artBtn
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 34
                implicitHeight: 34
                enabled: root.hasPlayer && root.player.canRaise
                focusPolicy: Qt.TabFocus
                hoverEnabled: true
                Accessible.name: root.hasPlayer ? ("Abrir " + (root.player.identity || "reproductor")) : "Reproductor"
                QQC2.ToolTip.visible: hovered && enabled
                QQC2.ToolTip.delay: 450
                QQC2.ToolTip.text: root.hasPlayer ? ("Abrir " + (root.player.identity || "reproductor") + " (rueda: volumen)") : ""

                onClicked: {
                    if (root.hasPlayer && root.player.canRaise) {
                        root.player.Raise();
                    }
                }

                background: Rectangle {
                    radius: 6
                    color: "#151c29"
                    clip: true
                    border.width: artBtn.activeFocus ? 1 : 0
                    border.color: root.accentColor

                    Image {
                        id: coverImg
                        anchors.fill: parent
                        source: root.artSource
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        visible: status === Image.Ready
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: (root.hasPlayer && root.player.iconName) ? root.player.iconName : "audio-x-generic"
                        color: root.accentColor
                        isMask: true
                        visible: !coverImg.visible
                    }
                }

                HoverHandler {
                    cursorShape: artBtn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                }
            }

            // Track title & artist
            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.maximumWidth: 165
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    color: root.hasPlayer ? "#f2f6fc" : "#8b9bb4"
                    font.family: "Outfit"
                    font.pixelSize: 12
                    font.weight: root.hasPlayer ? Font.Medium : Font.Normal
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.artistName.length > 0
                    text: root.artistName
                    color: "#9db0ca"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    font.weight: Font.Normal
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    renderType: Text.NativeRendering
                }
            }

            // Playback controls + multi-player switcher
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                MediaBtn {
                    iconSource: "media-skip-backward"
                    tipText: "Anterior"
                    enabled: root.hasPlayer && root.player.canGoPrevious
                    onClicked: if (root.hasPlayer) root.player.Previous()
                }

                MediaBtn {
                    primary: true
                    iconSource: root.isPlaying ? "media-playback-pause" : "media-playback-start"
                    tipText: root.isPlaying ? "Pausar" : "Reproducir"
                    enabled: root.hasPlayer && (root.isPlaying ? root.player.canPause : root.player.canPlay)
                    onClicked: {
                        if (!root.hasPlayer) return;
                        if (root.isPlaying) {
                            root.player.Pause();
                        } else {
                            root.player.Play();
                        }
                    }
                }

                MediaBtn {
                    iconSource: "media-skip-forward"
                    tipText: "Siguiente"
                    enabled: root.hasPlayer && root.player.canGoNext
                    onClicked: if (root.hasPlayer) root.player.Next()
                }

                MediaBtn {
                    visible: root.playerCount > 1
                    iconSource: "go-down"
                    tipText: "Cambiar reproductor (" + (mpris2Model.currentIndex + 1) + "/" + root.playerCount + ")"
                    enabled: root.playerCount > 1
                    onClicked: {
                        var total = mpris2Model.rowCount();
                        if (total > 1) {
                            mpris2Model.currentIndex = (mpris2Model.currentIndex + 1) % total;
                        }
                    }
                }
            }
        }

        // Subtle 2px progress bar along the bottom edge
        Rectangle {
            visible: root.hasPlayer && root.trackLengthUs > 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.bottomMargin: 1
            height: 2
            radius: 1
            color: Qt.rgba(255, 255, 255, 0.08)

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * root.progressRatio
                radius: 1
                color: root.accentColor

                Behavior on width {
                    NumberAnimation { duration: 250 }
                }
            }
        }
    }
}
