import QtQuick
import QtQuick.Layouts
import qs.services

// WallpaperGrid: miniaturas de los fondos (3 columnas). Clic = aplicar.
// El actual lleva borde del acento. `limit` muestra solo los primeros N.

GridLayout {
    id: root

    property int limit: -1
    property real thumbHeight: 64

    columns: 3
    columnSpacing: 8
    rowSpacing: 8

    Repeater {
        model: root.limit < 0 ? Wallpapers.model : Math.min(root.limit, Wallpapers.model.count)
        delegate: Rectangle {
            id: cell
            required property int index
            // Con un número como modelo no hay roles: se piden al FolderListModel.
            readonly property string path: Wallpapers.model.get(index, "filePath") ?? ""
            readonly property bool on: path === Wallpapers.current
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: root.thumbHeight
            radius: 12
            color: Theme.surface2
            border.width: on ? 3 : 1
            border.color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.18)
            clip: true

            Image {
                anchors.fill: parent
                anchors.margins: cell.border.width
                source: cell.path ? "file://" + cell.path : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                // Miniatura: decodificar pequeño ahorra memoria con 80 fondos.
                sourceSize.width: 320
            }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Theme.alpha(Theme.overlay, ma.containsMouse ? 0.12 : 0)
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Wallpapers.applying ? Qt.BusyCursor : Qt.PointingHandCursor
                onClicked: Wallpapers.apply(cell.path)
            }
        }
    }
}
