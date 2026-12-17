import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root
    property var parentLayout
    property bool cfg_enableAudio: true
    property bool cfg_enableSystem: true
    property bool cfg_enableCursor: true
    property bool cfg_enableTimeBattery: true
    property bool cfg_pauseOnMaximized: true
    property bool cfg_enableSpotifyColor: true
    property bool cfg_showSpotifyPill: true
    property double cfg_intensity: 1.0

    Kirigami.FormLayout {
        twinFormLayouts: parentLayout

        CheckBox {
            Kirigami.FormData.label: "Audio en tiempo real (cava):"
            text: "Deformar picos de montañas, neblina y brillo de crestas con la música"
            checked: cfg_enableAudio
            onToggled: cfg_enableAudio = checked
        }

        CheckBox {
            Kirigami.FormData.label: "Power profile & CPU load:"
            text: "Ajustar velocidad del terreno y color según Quiet / Balanced / Performance"
            checked: cfg_enableSystem
            onToggled: cfg_enableSystem = checked
        }

        CheckBox {
            Kirigami.FormData.label: "Cursor sobre el terreno:"
            text: "Deformar cordilleras, parallax 3D y revelar curvas topográficas"
            checked: cfg_enableCursor
            onToggled: cfg_enableCursor = checked
        }

        CheckBox {
            Kirigami.FormData.label: "Hora y batería:"
            text: "Atenuar de noche y bajar FPS en batería baja"
            checked: cfg_enableTimeBattery
            onToggled: cfg_enableTimeBattery = checked
        }

        CheckBox {
            Kirigami.FormData.label: "Color desde Spotify:"
            text: "Teñir crestas, horizonte y curvas topográficas con la portada"
            checked: cfg_enableSpotifyColor
            onToggled: cfg_enableSpotifyColor = checked
        }

        CheckBox {
            Kirigami.FormData.label: "Cápsula Spotify:"
            text: "Mostrar canción actual sobre el dock en el escritorio"
            checked: cfg_showSpotifyPill
            onToggled: cfg_showSpotifyPill = checked
        }

        CheckBox {
            Kirigami.FormData.label: "Ahorro de GPU:"
            text: "Pausar animación al maximizar ventanas o jugar"
            checked: cfg_pauseOnMaximized
            onToggled: cfg_pauseOnMaximized = checked
        }

        RowLayout {
            Kirigami.FormData.label: "Intensidad visual:"
            spacing: 12

            Slider {
                id: intensitySlider
                from: 0.4
                to: 1.6
                stepSize: 0.05
                value: cfg_intensity
                onMoved: cfg_intensity = value
            }

            Label {
                text: Math.round(intensitySlider.value * 100) + "%"
            }
        }
    }
}
