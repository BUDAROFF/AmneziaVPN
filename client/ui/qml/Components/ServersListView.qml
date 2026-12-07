import QtQuick
import QtQuick.Controls

import PageEnum 1.0
import Style 1.0

import "../Controls2"

ListViewType {
    id: root

    property int draggedIndex: -1
    property real dragStartY: 0
    property real dragOffset: 0

    signal serverSettingsOpened()

    leftMargin: 16
    rightMargin: 16
    bottomMargin: 16

    model: ServersModel

    function dropIndex() {
        var point = root.contentItem.mapFromItem(null, 0, root.dragStartY + root.dragOffset)
        if (point.y < 0) {
            return 0
        }
        if (point.y >= root.contentHeight) {
            return root.count - 1
        }
        var target = root.indexAt(1, point.y)
        return target < 0 ? root.draggedIndex : target
    }

    function finishDrag() {
        var fromIndex = root.draggedIndex
        var toIndex = root.dropIndex()
        root.draggedIndex = -1
        root.dragOffset = 0
        if (fromIndex >= 0 && toIndex !== fromIndex) {
            ServersUiController.moveServer(fromIndex, toIndex)
        }
    }

    function openServerSettings(serverId) {
        ServersUiController.setProcessedServerId(serverId)

        if (ServersUiController.isServerFromApi(ServersUiController.processedServerId)) {
            if (ServersUiController.isServerCountrySelectionAvailable(ServersUiController.processedServerId)) {
                root.serverSettingsOpened()
                PageController.goToPage(PageEnum.PageSettingsApiAvailableCountries)
            } else {
                PageController.showBusyIndicator(true)
                let result = SubscriptionUiController.getAccountInfo(ServersUiController.processedServerId, false)
                PageController.showBusyIndicator(false)
                if (!result) {
                    return
                }

                root.serverSettingsOpened()
                PageController.goToPage(PageEnum.PageSettingsApiServerInfo)
            }
        } else {
            root.serverSettingsOpened()
            PageController.goToPage(PageEnum.PageSettingsServerInfo)
        }
    }

    delegate: ServerSwitchListItem {
        readonly property bool subscriptionAlert: isServerFromGatewayApi && (isSubscriptionExpired || isSubscriptionExpiringSoon)
        readonly property bool isSelected: serverId === ServersUiController.defaultServerId

        width: root.width - root.leftMargin - root.rightMargin
        z: index === root.draggedIndex ? 1 : 0
        dragging: index === root.draggedIndex
        transform: Translate { y: index === root.draggedIndex ? root.dragOffset : 0 }

        reorderable: root.count > 1

        text: name
        subtitle: {
            if (subscriptionAlert) {
                return isSubscriptionExpired ? qsTr("Subscription expired. Please renew") : qsTr("Subscription expiring soon")
            }
            if (isSelected && (ConnectionController.isConnected || ConnectionController.isConnectionInProgress)) {
                return ConnectionController.connectionStateText + " · " + serverDescription
            }
            return serverDescription
        }
        subtitleColor: subscriptionAlert
                       ? (isSubscriptionExpired ? AmneziaStyle.color.statusDestructive : AmneziaStyle.color.statusWarning)
                       : AmneziaStyle.color.textTertiary
        showWarning: ServersUiController.serverHasOutdatedAwgContainer(serverId)
        showSeparator: index < root.count - 1

        active: isSelected && (ConnectionController.isConnected || ConnectionController.isConnectionInProgress)

        onActivationRequested: ConnectionController.connectToServer(serverId)
        onDeactivationRequested: ConnectionController.toggleConnection()
        onSettingsRequested: root.openServerSettings(serverId)
        onDragStarted: function(sceneY) {
            root.draggedIndex = index
            root.dragStartY = sceneY
            root.dragOffset = 0
        }
        onDragMoved: function(sceneY) { root.dragOffset = sceneY - root.dragStartY }
        onDragFinished: root.finishDrag()
    }
}
