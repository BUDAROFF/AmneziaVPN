import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"

ListItemType {
    id: root

    property bool active: false
    property bool showWarning: false
    property bool reorderable: false
    property bool dragging: false

    signal activationRequested()
    signal deactivationRequested()
    signal settingsRequested()
    signal dragStarted(real sceneY)
    signal dragMoved(real sceneY)
    signal dragFinished()

    interactive: false
    icon.source: root.reorderable ? "qrc:/images/controls/menu.svg" : ""
    backgroundColor: root.dragging ? AmneziaStyle.color.bgSurfaceAlt : "transparent"

    MouseArea {
        parent: root.leadingArea
        anchors.fill: parent

        enabled: root.reorderable
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        Accessible.name: qsTr("Drag to reorder")

        onPressed: function(mouse) { root.dragStarted(mapToItem(null, mouse.x, mouse.y).y) }
        onPositionChanged: function(mouse) { root.dragMoved(mapToItem(null, mouse.x, mouse.y).y) }
        onReleased: root.dragFinished()
        onCanceled: root.dragFinished()
    }

    Item {
        Layout.preferredWidth: 48
        Layout.preferredHeight: 48

        visible: root.showWarning

        IconImage {
            anchors.centerIn: parent
            width: 24
            height: 24

            source: "qrc:/images/controls/alert-circle.svg"
            sourceSize: Qt.size(24, 24)
            color: AmneziaStyle.color.statusWarning
        }
    }

    IconButtonType {
        icon.source: "qrc:/images/controls/settings.svg"
        Accessible.name: qsTr("Server settings")

        onClicked: root.settingsRequested()
    }

    SwitchType {
        id: switcher

        Layout.leftMargin: 8

        checked: root.active
        Accessible.name: root.text

        onToggled: {
            if (checked) {
                root.activationRequested()
            } else {
                root.deactivationRequested()
            }
            checked = Qt.binding(function() { return root.active })
        }
    }
}
