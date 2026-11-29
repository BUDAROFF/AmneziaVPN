import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"

PageType {
    id: root

    FlickableType {
        id: flickable

        anchors.top: parent.top

        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            spacing: 0

            NavigationBarType {
                id: navigationBar

                Layout.fillWidth: true

                title: qsTr("KillSwitch")
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                spacing: 8

                ListItemType {
                    Layout.fillWidth: true

                    visible: GC.isDesktop()
                    enabled: !ConnectionController.isConnected

                    text: qsTr("KillSwitch")

                    onClicked: {
                        killSwitchSwitch.toggle()
                        killSwitchSwitch.toggled()
                    }

                    SwitchType {
                        id: killSwitchSwitch

                        focusPolicy: Qt.NoFocus

                        checked: SettingsController.isKillSwitchEnabled

                        onToggled: {
                            if (!ConnectionController.isConnected) {
                                SettingsController.isKillSwitchEnabled = checked
                            } else {
                                PageController.showNotificationMessage(qsTr("KillSwitch settings cannot be changed during an active connection"))
                                killSwitchSwitch.checked = SettingsController.isKillSwitchEnabled
                            }
                        }
                    }
                }

                BodyTextType {
                    Layout.fillWidth: true

                    text: qsTr("Enable to ensure network traffic goes through a secure VPN tunnel, preventing accidental exposure of your IP and DNS queries if the connection drops")
                    color: AmneziaStyle.color.textSecondary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 24
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 24 + PageController.safeAreaBottomMargin

                spacing: 24

                ListItemType {
                    id: dnsExceptionsButton

                    Layout.fillWidth: true

                    showSeparator: false
                    text: qsTr("DNS Exceptions")
                    subtitle: qsTr("DNS servers listed here will remain accessible when KillSwitch is active.")
                    trailingIconSource: "qrc:/images/controls/chevron-right.svg"

                    onClicked: {
                        PageController.goToPage(PageEnum.PageSettingsKillSwitchExceptions)
                    }
                }
            }
        }
    }
}
