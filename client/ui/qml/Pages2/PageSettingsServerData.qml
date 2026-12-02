import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import SortFilterProxyModel 0.2

import PageEnum 1.0
import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "../Components"
import "../Config"

PageType {
    id: root

    property bool isServerWithWriteAccess: ServersUiController.isProcessedServerHasWriteAccess()
    property bool isAwgInstalled: false
    property bool isAwgKernelModuleUsed: false

    function refreshAwgKernelModuleUsage() {
        root.isAwgInstalled = false
        if (root.isServerWithWriteAccess) {
            InstallController.refreshAwgKernelModuleUsage(ServersUiController.processedServerId)
        }
    }

    Component.onCompleted: root.refreshAwgKernelModuleUsage()

    function rebootServer() {
        if (ServersUiController.isDefaultServerCurrentlyProcessed() && ConnectionController.isConnected) {
            PageController.showNotificationMessage(qsTr("Cannot reboot server during active connection"))
        } else {
            PageController.showBusyIndicator(true)
            InstallController.rebootServer(ServersUiController.processedServerId)
            PageController.showBusyIndicator(false)
        }
    }

    Connections {
        target: InstallController

        function onScanServerFinished(isInstalledContainerFound) {
            var message = ""
            if (isInstalledContainerFound) {
                message = qsTr("All installed containers have been added to the application")
            } else {
                message = qsTr("No new installed containers found")
            }

            PageController.showNotificationMessage(message)
        }

        function onRebootServerFinished(finishedMessage) {
            PageController.showNotificationMessage(finishedMessage)
        }

        function onUpdateServerPackagesFinished(finishedMessage) {
            PageController.closePage()

            var descriptionText = qsTr("Some updates, such as a new kernel, take effect only after a reboot. Do you want to reboot the server now?")
            var yesButtonText = qsTr("Reboot")
            var noButtonText = qsTr("Not now")

            var noButtonFunction = function() {

            }

            Dialogs.askQuestion(finishedMessage, descriptionText, yesButtonText, noButtonText, root.rebootServer, noButtonFunction)
        }

        function onAwgKernelModuleUsageRefreshed(serverId, isAwgInstalled, isKernelModuleUsed) {
            if (serverId !== ServersUiController.processedServerId) {
                return
            }
            root.isAwgInstalled = isAwgInstalled
            root.isAwgKernelModuleUsed = isKernelModuleUsed
        }

        function onInstallAwgKernelModuleFinished(finishedMessage) {
            PageController.closePage()
            PageController.showNotificationMessage(finishedMessage)
            root.refreshAwgKernelModuleUsage()
        }
    }

    Connections {
        target: SettingsController
        function onChangeSettingsFinished(finishedMessage) {
            PageController.showNotificationMessage(finishedMessage)
        }
    }

    Connections {
        target: ServersUiController

        function onProcessedServerIdChanged() {
            root.isServerWithWriteAccess = ServersUiController.isProcessedServerHasWriteAccess()
            root.refreshAwgKernelModuleUsage()
        }
    }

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

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: root.isServerWithWriteAccess

                text: qsTr("Check the server for previously installed Amnezia services")
                subtitle: qsTr("Add them to the application if they were not displayed")

                onClicked: {
                    PageController.showBusyIndicator(true)
                    InstallController.scanServerForInstalledContainers(ServersUiController.processedServerId)
                    PageController.showBusyIndicator(false)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: root.isServerWithWriteAccess && root.isAwgInstalled
                interactive: !root.isAwgKernelModuleUsed

                text: qsTr("AmneziaWG kernel module")
                subtitle: root.isAwgKernelModuleUsed
                          ? qsTr("Installed: AmneziaWG runs in the Linux kernel")
                          : qsTr("Not installed: AmneziaWG runs in userspace and loads the CPU more. Tap to install")
                subtitleColor: root.isAwgKernelModuleUsed ? AmneziaStyle.color.statusSuccess : AmneziaStyle.color.textTertiary
                trailingIconSource: root.isAwgKernelModuleUsed ? "qrc:/images/controls/check.svg" : ""

                onClicked: {
                    if (root.isAwgKernelModuleUsed) {
                        return
                    }

                    var headerText = qsTr("Do you want to install the AmneziaWG kernel module?")
                    var descriptionText = qsTr("Packages will be installed from the Amnezia repository. It may take several minutes. The AmneziaWG service will restart, and connected users will reconnect within seconds.")
                    var yesButtonText = qsTr("Continue")
                    var noButtonText = qsTr("Cancel")

                    var yesButtonFunction = function() {
                        PageController.goToPage(PageEnum.PageDeinstalling, true, {
                                                    "headerText": qsTr("Installing the kernel module on %1"),
                                                    "progressText": qsTr("It may take several minutes")
                                                })
                        InstallController.installAwgKernelModule(ServersUiController.processedServerId)
                    }
                    var noButtonFunction = function() {

                    }

                    Dialogs.askQuestion(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: root.isServerWithWriteAccess

                text: qsTr("Update server packages")
                subtitle: qsTr("Install system updates with the distribution's package manager")
                destructive: true

                onClicked: {
                    var headerText = qsTr("Do you want to update packages on the server?")
                    var descriptionText = qsTr("The update may take several minutes. Amnezia services on the server may restart briefly. The server will not be rebooted.")
                    var yesButtonText = qsTr("Continue")
                    var noButtonText = qsTr("Cancel")

                    var yesButtonFunction = function() {
                        PageController.goToPage(PageEnum.PageDeinstalling, true, {
                                                    "headerText": qsTr("Updating packages on %1"),
                                                    "progressText": qsTr("It may take several minutes")
                                                })
                        InstallController.updateServerPackages(ServersUiController.processedServerId)
                    }
                    var noButtonFunction = function() {

                    }

                    Dialogs.askQuestion(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: root.isServerWithWriteAccess

                text: qsTr("Reboot server")
                destructive: true

                onClicked: {
                    var headerText = qsTr("Do you want to reboot the server?")
                    var descriptionText = qsTr("The reboot process may take approximately 30 seconds. Are you sure you wish to proceed?")
                    var yesButtonText = qsTr("Continue")
                    var noButtonText = qsTr("Cancel")

                    var noButtonFunction = function() {

                    }

                    Dialogs.askQuestion(headerText, descriptionText, yesButtonText, noButtonText, root.rebootServer, noButtonFunction)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                text: qsTr("Remove server from application")
                destructive: true

                onClicked: {
                    var headerText = qsTr("Do you want to remove the server from application?")
                    var descriptionText = qsTr("All installed AmneziaVPN services will still remain on the server.")
                    var yesButtonText = qsTr("Continue")
                    var noButtonText = qsTr("Cancel")

                    var yesButtonFunction = function() {
                        if (ServersUiController.isDefaultServerCurrentlyProcessed() && ConnectionController.isConnected) {
                            PageController.showNotificationMessage(qsTr("Cannot remove server during active connection"))
                        } else {
                            PageController.showBusyIndicator(true)
                            InstallController.removeServer(ServersUiController.processedServerId)
                            PageController.showBusyIndicator(false)
                        }
                    }
                    var noButtonFunction = function() {

                    }

                    Dialogs.askQuestion(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: root.isServerWithWriteAccess

                text: qsTr("Clear server from Amnezia software")
                destructive: true

                onClicked: {
                    var headerText = qsTr("Do you want to clear server from Amnezia software?")
                    var descriptionText = qsTr("All users whom you shared a connection with will no longer be able to connect to it.")
                    var yesButtonText = qsTr("Continue")
                    var noButtonText = qsTr("Cancel")

                    var yesButtonFunction = function() {
                        if (ServersUiController.isDefaultServerCurrentlyProcessed() && ConnectionController.isConnected) {
                            PageController.showNotificationMessage(qsTr("Cannot clear server from Amnezia software during active connection"))
                        } else {
                            PageController.goToPage(PageEnum.PageDeinstalling)
                            InstallController.removeAllContainers(ServersUiController.processedServerId)
                        }
                    }
                    var noButtonFunction = function() {

                    }

                    Dialogs.askQuestion(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
                }
            }

            ListItemType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                visible: ServersUiController.isServerFromApi(ServersUiController.processedServerId)

                text: qsTr("Reset API config")
                destructive: true

                onClicked: {
                    var headerText = qsTr("Do you want to reset API config?")
                    var descriptionText = ""
                    var yesButtonText = qsTr("Continue")
                    var noButtonText = qsTr("Cancel")

                    var yesButtonFunction = function() {
                        if (ServersUiController.isDefaultServerCurrentlyProcessed() && ConnectionController.isConnected) {
                            PageController.showNotificationMessage(qsTr("Cannot reset API config during active connection"))
                        } else {
                            PageController.showBusyIndicator(true)
                            SubscriptionUiController.removeApiConfig(ServersUiController.processedServerId)
                            PageController.showBusyIndicator(false)
                        }
                    }
                    var noButtonFunction = function() {

                    }

                    Dialogs.askQuestion(headerText, descriptionText, yesButtonText, noButtonText, yesButtonFunction, noButtonFunction)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 + PageController.safeAreaBottomMargin
            }
        }
    }
}
