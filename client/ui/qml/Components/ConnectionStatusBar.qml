import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2/TextTypes"

Rectangle {
    id: root

    readonly property bool isConnected: ConnectionController.isConnected && !ConnectionController.isConnectionInProgress
    readonly property bool isConnecting: ConnectionController.isConnectionInProgress

    implicitHeight: 28

    color: AmneziaStyle.color.bgSurface

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right

        height: 1
        color: AmneziaStyle.color.borderFaint
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        spacing: 6

        Repeater {
            model: [
                { color: AmneziaStyle.color.statusDestructive, active: !root.isConnected && !root.isConnecting },
                { color: AmneziaStyle.color.statusWarning, active: root.isConnecting },
                { color: AmneziaStyle.color.statusInfo, active: root.isConnected }
            ]

            delegate: Rectangle {
                required property var modelData

                Layout.alignment: Qt.AlignVCenter

                width: 10
                height: 10
                radius: 5

                color: modelData.active ? modelData.color : AmneziaStyle.color.iconTertiary

                Behavior on color {
                    ColorAnimation { duration: 150 }
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        CaptionTextType {
            Layout.alignment: Qt.AlignVCenter

            text: "↓ " + ConnectionController.downloadSpeedText
            color: root.isConnected ? AmneziaStyle.color.textSecondary : AmneziaStyle.color.textQuaternary
            wrapMode: Text.NoWrap
        }

        CaptionTextType {
            Layout.leftMargin: 12
            Layout.alignment: Qt.AlignVCenter

            text: "↑ " + ConnectionController.uploadSpeedText
            color: root.isConnected ? AmneziaStyle.color.textSecondary : AmneziaStyle.color.textQuaternary
            wrapMode: Text.NoWrap
        }
    }
}
