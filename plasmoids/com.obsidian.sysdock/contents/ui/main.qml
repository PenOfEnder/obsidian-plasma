import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property string profileName: "Balanced"
    property bool hasPowerProfile: true
    property int cpuTemp: 0
    property int gpuTemp: 0
    property int batteryPct: 100
    property bool hasBattery: true
    property bool onAc: true
    property bool loaded: false
    property real accR: 0.557
    property real accG: 0.761
    property real accB: 1.000
    property color accentColor: Qt.rgba(accR, accG, accB, 1.0)

    function pollTelemetry() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "http://127.0.0.1:38421/state.json");
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE && (xhr.status === 200 || xhr.status === 0)) {
                try {
                    var d = JSON.parse(xhr.responseText);
                    if (typeof d.profile_name === "string" && d.profile_name.length > 0) root.profileName = d.profile_name;
                    if (typeof d.has_power_profile === "boolean") root.hasPowerProfile = d.has_power_profile;
                    if (typeof d.cpu_temp === "number") root.cpuTemp = d.cpu_temp;
                    if (typeof d.gpu_temp === "number") root.gpuTemp = d.gpu_temp;
                    if (typeof d.battery === "number") root.batteryPct = d.battery;
                    if (typeof d.has_battery === "boolean") root.hasBattery = d.has_battery;
                    if (typeof d.on_ac === "boolean") root.onAc = d.on_ac;
                    if (typeof d.base_accent_r === "number") {
                        root.accR = d.base_accent_r;
                        root.accG = d.base_accent_g;
                        root.accB = d.base_accent_b;
                    }
                    root.loaded = true;
                } catch (e) {}
            }
        };
        xhr.send();
    }

    function cycleProfile() {
        var xhr = new XMLHttpRequest();
        xhr.open("POST", "http://127.0.0.1:38421/cycle-profile");
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                refreshAfterClick.restart();
            }
        };
        xhr.send();
    }

    Timer {
        id: refreshAfterClick
        interval: 350
        repeat: false
        onTriggered: root.pollTelemetry()
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollTelemetry()
    }

    fullRepresentation: Item {
        implicitWidth: tufRow.implicitWidth + 16
        implicitHeight: 44
        Layout.minimumWidth: tufRow.implicitWidth + 16
        Layout.preferredWidth: tufRow.implicitWidth + 16
        Layout.maximumWidth: 340
        Layout.minimumHeight: 40
        Layout.preferredHeight: 44
        Layout.fillHeight: true

        RowLayout {
            id: tufRow
            anchors.centerIn: parent
            spacing: 10

            // Clickable power profile switcher (asusctl or powerprofilesctl)
            QQC2.AbstractButton {
                id: profBtn
                visible: root.hasPowerProfile
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: profContent.implicitWidth + 14
                implicitHeight: 30
                focusPolicy: Qt.TabFocus
                hoverEnabled: true
                Accessible.name: "Power profile: " + root.profileName + ". Click to cycle."
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: 400
                QQC2.ToolTip.text: "Power profile (" + root.profileName + ") - click to switch"

                onClicked: root.cycleProfile()

                background: Rectangle {
                    radius: 8
                    color: {
                        if (profBtn.down) return Qt.rgba(root.accR, root.accG, root.accB, 0.24);
                        if (profBtn.hovered) return Qt.rgba(255, 255, 255, 0.11);
                        if (root.profileName === "Performance") return Qt.rgba(root.accR, root.accG, root.accB, 0.15);
                        return Qt.rgba(255, 255, 255, 0.05);
                    }
                    border.width: profBtn.activeFocus ? 1 : 0
                    border.color: root.accentColor
                }

                contentItem: RowLayout {
                    id: profContent
                    anchors.centerIn: parent
                    spacing: 6

                    Kirigami.Icon {
                        implicitWidth: 15
                        implicitHeight: 15
                        source: root.profileName === "Quiet"
                            ? "battery-profile-powersave"
                            : (root.profileName === "Performance" ? "battery-profile-performance" : "battery-profile-balanced")
                        color: root.profileName === "Performance"
                            ? root.accentColor
                            : (root.profileName === "Quiet" ? "#9db0ca" : "#e2eaf6")
                        isMask: true
                    }

                    Text {
                        text: root.profileName
                        color: root.profileName === "Performance" ? "#ffffff" : "#e6e6eb"
                        font.family: "Outfit"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }

            // Quiet hairline divider
            Rectangle {
                visible: root.hasPowerProfile
                Layout.alignment: Qt.AlignVCenter
                width: 1
                height: 18
                color: Qt.rgba(255, 255, 255, 0.12)
            }

            // GPU & CPU temperatures
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 8

                Row {
                    visible: !root.loaded || root.gpuTemp > 0
                    spacing: 3
                    Text {
                        text: "GPU"
                        color: "#9a9ba6"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        anchors.baseline: gpuVal.baseline
                        renderType: Text.NativeRendering
                    }
                    Text {
                        id: gpuVal
                        text: root.gpuTemp > 0 ? (root.gpuTemp + "°") : "--°"
                        color: root.gpuTemp >= 82 ? "#f5b971" : "#e4edf9"
                        font.family: "IBM Plex Mono"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                Row {
                    spacing: 3
                    Text {
                        text: "CPU"
                        color: "#9a9ba6"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        anchors.baseline: cpuVal.baseline
                        renderType: Text.NativeRendering
                    }
                    Text {
                        id: cpuVal
                        text: root.cpuTemp > 0 ? (root.cpuTemp + "°") : "--°"
                        color: root.cpuTemp >= 85 ? "#f5b971" : "#e4edf9"
                        font.family: "IBM Plex Mono"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Quiet hairline divider
            Rectangle {
                visible: root.hasBattery
                Layout.alignment: Qt.AlignVCenter
                width: 1
                height: 18
                color: Qt.rgba(255, 255, 255, 0.12)
            }

            // Battery % + AC indicator
            RowLayout {
                visible: root.hasBattery
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                Kirigami.Icon {
                    implicitWidth: 15
                    implicitHeight: 15
                    source: root.onAc ? "battery-charging" : (root.batteryPct <= 20 ? "battery-caution" : "battery-good")
                    color: (!root.onAc && root.batteryPct <= 20) ? "#f5b971" : (root.onAc ? root.accentColor : "#d4d4dc")
                    isMask: true
                }

                Text {
                    text: root.loaded ? (root.batteryPct + "%") : "--%"
                    color: (!root.onAc && root.batteryPct <= 20) ? "#f5b971" : "#e4edf9"
                    font.family: "IBM Plex Mono"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
