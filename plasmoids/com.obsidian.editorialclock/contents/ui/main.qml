import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Layout.minimumWidth: 320
    Layout.minimumHeight: 120
    implicitWidth: 600
    implicitHeight: 190

    readonly property int clockPx: Plasmoid.configuration.clockSize || 100
    readonly property bool showDateLine: Plasmoid.configuration.showDate !== undefined ? Plasmoid.configuration.showDate : true
    readonly property bool showDividerLine: Plasmoid.configuration.showDivider !== undefined ? Plasmoid.configuration.showDivider : true
    readonly property real clockAlpha: Plasmoid.configuration.clockOpacity !== undefined ? Plasmoid.configuration.clockOpacity : 0.95

    property string timeText: Qt.formatTime(new Date(), "HH:mm")
    property string dateText: ""

    function updateDateTime() {
        var now = new Date();
        root.timeText = Qt.formatTime(now, "HH:mm");
        var days = ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"];
        var months = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
        root.dateText = days[now.getDay()] + ", " + now.getDate() + " de " + months[now.getMonth()];
    }

    Component.onCompleted: updateDateTime()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateDateTime()
    }

    fullRepresentation: Item {
        implicitWidth: 600
        implicitHeight: 190

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6

            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: timeMain.implicitWidth
                implicitHeight: timeMain.implicitHeight

                Text {
                    x: 0
                    y: 2
                    text: root.timeText
                    color: "#000000"
                    opacity: 0.35 * root.clockAlpha
                    font.family: "Outfit"
                    font.pixelSize: root.clockPx
                    font.weight: Font.Light
                    font.letterSpacing: -2
                    renderType: Text.NativeRendering
                }

                Text {
                    id: timeMain
                    text: root.timeText
                    color: "#f4f6f9"
                    opacity: root.clockAlpha
                    font.family: "Outfit"
                    font.pixelSize: root.clockPx
                    font.weight: Font.Light
                    font.letterSpacing: -2
                    renderType: Text.NativeRendering
                }
            }

            Item {
                visible: root.showDateLine
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: dateMain.implicitWidth
                implicitHeight: dateMain.implicitHeight

                Text {
                    x: 0
                    y: 1
                    text: root.dateText
                    color: "#000000"
                    opacity: 0.45 * root.clockAlpha
                    font.family: "Outfit"
                    font.pixelSize: 14
                    font.weight: Font.Normal
                    font.letterSpacing: 0.3
                    renderType: Text.NativeRendering
                }

                Text {
                    id: dateMain
                    text: root.dateText
                    color: "#cddaf0"
                    opacity: 0.90 * root.clockAlpha
                    font.family: "Outfit"
                    font.pixelSize: 14
                    font.weight: Font.Normal
                    font.letterSpacing: 0.3
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
