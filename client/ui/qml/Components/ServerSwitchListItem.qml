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

    signal activationRequested()
    signal deactivationRequested()
    signal settingsRequested()

    interactive: false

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
