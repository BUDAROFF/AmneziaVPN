#include "connectionUiController.h"

#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS) || defined(MACOS_NE)
    #include <QGuiApplication>
#else
    #include <QApplication>
#endif

#include "amneziaApplication.h"
#include "core/controllers/serversController.h"
#include "core/models/containerConfig.h"
#include "core/utils/containerEnum.h"

ConnectionUiController::ConnectionUiController(ConnectionController* connectionController,
                                                ServersController* serversController,
                                                QObject *parent)
    : QObject(parent),
      m_connectionController(connectionController),
      m_serversController(serversController)
{
    connect(m_connectionController, &ConnectionController::connectionStateChanged, this, &ConnectionUiController::onConnectionStateChanged);

    connect(this, &ConnectionUiController::connectButtonClicked, this, &ConnectionUiController::toggleConnection, Qt::QueuedConnection);

    m_reconnectTimer.setSingleShot(true);
    m_reconnectTimer.setInterval(700);
    connect(&m_reconnectTimer, &QTimer::timeout, this, &ConnectionUiController::reconnect);

    m_splitTunnelingUpdateTimer.setSingleShot(true);
    m_splitTunnelingUpdateTimer.setInterval(700);
    connect(&m_splitTunnelingUpdateTimer, &QTimer::timeout, m_connectionController, &ConnectionController::updateSplitTunneling);

    m_state = Vpn::ConnectionState::Disconnected;
}

void ConnectionUiController::openConnection()
{
    const QString serverId = m_serversController->getDefaultServerId();
    if (serverId.isEmpty()) {
        m_connectionController->setConnectionState(Vpn::ConnectionState::Disconnected);
        return;
    }

    ErrorCode errorCode = m_connectionController->openConnection(serverId);

    if (errorCode != ErrorCode::NoError) {
        notifyConnectionBlocked(errorCode);
        return;
    }
}

void ConnectionUiController::closeConnection()
{
    m_connectionController->closeConnection();
}

void ConnectionUiController::connectToServer(const QString &serverId)
{
    if (serverId.isEmpty()) {
        return;
    }

    const bool isActive = isConnected() || isConnectionInProgress();
    if (isActive && m_serversController->getDefaultServerId() == serverId) {
        return;
    }

    m_serversController->setDefaultServer(serverId);

    if (isActive) {
        reconnect();
    } else {
        toggleConnection();
    }
}

void ConnectionUiController::reconnect()
{
    if (m_state == Vpn::ConnectionState::Preparing) {
        m_isReconnectPending = true;
        return;
    }

    if (!isConnected() && !isConnectionInProgress()) {
        return;
    }

    m_isReconnectPending = true;
    closeConnection();
}

void ConnectionUiController::scheduleReconnect()
{
    if (isConnected() || isConnectionInProgress()) {
        m_reconnectTimer.start();
    }
}

void ConnectionUiController::scheduleSplitTunnelingUpdate()
{
    if (isConnected()) {
        m_splitTunnelingUpdateTimer.start();
    }
}

ErrorCode ConnectionUiController::getLastConnectionError()
{
    return m_connectionController->lastConnectionError();
}

void ConnectionUiController::onConnectionStateChanged(Vpn::ConnectionState state)
{
    m_state = state;

    if (state != Vpn::ConnectionState::Connected) {
        resetTrafficSpeed();
    }

    m_isConnected = false;
    m_connectionStateText = tr("Connecting...");
    switch (state) {
    case Vpn::ConnectionState::Connected: {
        amnApp->networkManager()->clearConnectionCache();

        m_isConnectionInProgress = false;
        m_isConnected = true;
        m_connectionStateText = tr("Connected");
        if (m_isReconnectPending) {
            QMetaObject::invokeMethod(this, &ConnectionUiController::reconnect, Qt::QueuedConnection);
        }
        break;
    }
    case Vpn::ConnectionState::Connecting: {
        m_isConnectionInProgress = true;
        break;
    }
    case Vpn::ConnectionState::Reconnecting: {
        m_isConnectionInProgress = true;
        m_connectionStateText = tr("Reconnecting...");
        break;
    }
    case Vpn::ConnectionState::Disconnected: {
        m_isConnectionInProgress = false;
        m_connectionStateText = tr("Connect");
        if (m_isReconnectPending) {
            m_isReconnectPending = false;
            QMetaObject::invokeMethod(this, &ConnectionUiController::toggleConnection, Qt::QueuedConnection);
        }
        break;
    }
    case Vpn::ConnectionState::Disconnecting: {
        m_isConnectionInProgress = true;
        m_connectionStateText = tr("Disconnecting...");
        break;
    }
    case Vpn::ConnectionState::Preparing: {
        m_isConnectionInProgress = true;
        m_connectionStateText = tr("Preparing...");
        break;
    }
    case Vpn::ConnectionState::Error: {
        m_isReconnectPending = false;
        m_isConnectionInProgress = false;
        m_connectionStateText = tr("Connect");
        emit connectionErrorOccurred(getLastConnectionError());
        break;
    }
    case Vpn::ConnectionState::Unknown: {
        m_isConnectionInProgress = false;
        m_connectionStateText = tr("Connect");
        emit connectionErrorOccurred(getLastConnectionError());
        break;
    }
    }
    emit connectionStateChanged();
}

void ConnectionUiController::onTranslationsUpdated()
{
    onConnectionStateChanged(getCurrentConnectionState());
}

void ConnectionUiController::onBytesChanged(quint64 receivedBytes, quint64 sentBytes)
{
    if (!m_isConnected) {
        return;
    }

    const qint64 elapsedMs = m_trafficTimer.isValid() ? m_trafficTimer.restart() : 1000;
    if (!m_trafficTimer.isValid()) {
        m_trafficTimer.start();
    }
    if (elapsedMs <= 0) {
        return;
    }

    m_downloadBitsPerSecond = receivedBytes * 8.0 * 1000.0 / elapsedMs;
    m_uploadBitsPerSecond = sentBytes * 8.0 * 1000.0 / elapsedMs;
    emit trafficSpeedChanged();
}

void ConnectionUiController::resetTrafficSpeed()
{
    m_trafficTimer.invalidate();
    if (m_downloadBitsPerSecond == 0 && m_uploadBitsPerSecond == 0) {
        return;
    }
    m_downloadBitsPerSecond = 0;
    m_uploadBitsPerSecond = 0;
    emit trafficSpeedChanged();
}

QString ConnectionUiController::downloadSpeedText() const
{
    return formatSpeed(m_downloadBitsPerSecond);
}

QString ConnectionUiController::uploadSpeedText() const
{
    return formatSpeed(m_uploadBitsPerSecond);
}

QString ConnectionUiController::formatSpeed(double bitsPerSecond) const
{
    const QStringList units = { tr("bit/s"), tr("Kbit/s"), tr("Mbit/s"), tr("Gbit/s"), tr("Tbit/s") };

    int unitIndex = 0;
    double value = bitsPerSecond;
    while (value >= 1000.0 && unitIndex < units.size() - 1) {
        value /= 1000.0;
        ++unitIndex;
    }

    const int decimals = (unitIndex > 0 && value < 10.0) ? 1 : 0;
    return QString::number(value, 'f', decimals) + " " + units.at(unitIndex);
}

Vpn::ConnectionState ConnectionUiController::getCurrentConnectionState()
{
    return m_state;
}

QString ConnectionUiController::connectionStateText() const
{
    return m_connectionStateText;
}

void ConnectionUiController::toggleConnection()
{
    if (m_state == Vpn::ConnectionState::Preparing) {
        emit preparingConfig();
        return;
    }

    if (isConnectionInProgress()) {
        closeConnection();
    } else if (isConnected()) {
        closeConnection();
    } else {
        const QString serverId = m_serversController->getDefaultServerId();
        if (serverId.isEmpty()) {
            return;
        }

        const ErrorCode errorCode = m_connectionController->isConnectionSupported(serverId);
        if (errorCode != ErrorCode::NoError) {
            notifyConnectionBlocked(errorCode);
            return;
        }

        emit prepareConfig();
    }
}

void ConnectionUiController::notifyConnectionBlocked(ErrorCode errorCode)
{
    if (errorCode == ErrorCode::LegacyApiV1NotSupportedError) {
        emit unsupportedConnectDrawerRequested();
        return;
    }

    if (errorCode == ErrorCode::NoInstalledContainersError) {
        emit noInstalledContainers();
        return;
    }

    emit connectionErrorOccurred(errorCode);
}

bool ConnectionUiController::isConnectionInProgress() const
{
    return m_isConnectionInProgress;
}

bool ConnectionUiController::isConnected() const
{
    return m_isConnected;
}

bool ConnectionUiController::isRevokeBlockedDuringActiveConnection(const QString &serverId, int containerIndex,
                                                                   const QString &clientId) const
{
    if (clientId.isEmpty() || (!isConnected() && !isConnectionInProgress())) {
        return false;
    }

    if (m_serversController->getDefaultServerId() != serverId) {
        return false;
    }

    if (static_cast<int>(m_serversController->getDefaultContainer(serverId)) != containerIndex) {
        return false;
    }

    const auto adminConfig = m_serversController->selfHostedAdminConfig(serverId);
    if (!adminConfig.has_value()) {
        return false;
    }

    const QString connectionClientId =
            adminConfig->containerConfig(static_cast<DockerContainer>(containerIndex)).protocolConfig.clientId();
    if (connectionClientId.isEmpty()) {
        return false;
    }

    return connectionClientId == clientId || connectionClientId.contains(clientId);
}
