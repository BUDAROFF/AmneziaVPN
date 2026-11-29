import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: PageController.safeAreaTopMargin
        anchors.bottomMargin: 12

        spacing: 0

        HomeInfoButton {
            id: loggingButton

            Layout.alignment: Qt.AlignHCenter

            visible: SettingsController.isLoggingEnabled
            largeText: true
            text: qsTr("Logging enabled")

            onClicked: PageController.goToPage(PageEnum.PageSettingsLogging)
        }

        HomeInfoButton {
            id: devGatewayButton

            Layout.alignment: Qt.AlignHCenter

            visible: SettingsController.isDevModeEnabled && SettingsController.isDevGatewayEnv
            largeText: true
            text: qsTr("Dev gateway enabled")

            onClicked: PageController.goToPage(PageEnum.PageDevMenu)
        }

        SectionHeaderType {
            Layout.fillWidth: true
            Layout.topMargin: 24
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 16

            headerText: qsTr("Servers")
        }

        ServersListView {
            id: serversListView

            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        SwitchRowType {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 12

            visible: GC.isDesktop()

            text: qsTr("KillSwitch (internet only through VPN)")
            checked: SettingsController.isKillSwitchEnabled

            onToggled: {
                SettingsController.isKillSwitchEnabled = checked
                checked = Qt.binding(function() { return SettingsController.isKillSwitchEnabled })
                ConnectionController.scheduleReconnect()
            }
        }

        HomeInfoButton {
            id: splitTunnelingButton

            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width - 32
            Layout.topMargin: 12

            property bool isSplitTunnelingEnabled: IpSplitTunnelingController.isSplitTunnelingEnabled || AppSplitTunnelingController.isSplitTunnelingEnabled ||
                                                   ServersUiController.isDefaultServerDefaultContainerHasSplitTunneling

            text: isSplitTunnelingEnabled ? qsTr("Split tunneling enabled") : qsTr("Split tunneling disabled")

            leftImageSource: "qrc:/images/controls/split-tunneling.svg"
            rightImageSource: "qrc:/images/controls/chevron-down.svg"

            onClicked: homeSplitTunnelingDrawer.open()

            HomeSplitTunnelingDrawer {
                id: homeSplitTunnelingDrawer

                parent: root
            }
        }
    }
}
