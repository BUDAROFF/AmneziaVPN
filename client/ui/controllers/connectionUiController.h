#ifndef CONNECTIONUICONTROLLER_H
#define CONNECTIONUICONTROLLER_H

#include <QObject>
#include <QElapsedTimer>
#include <QTimer>

#include "core/controllers/connectionController.h"
#include "core/utils/errorCodes.h"
#include "core/utils/routeModes.h"
#include "core/utils/commonStructs.h"
#include "core/protocols/vpnProtocol.h"
#include "core/controllers/serversController.h"

class ConnectionUiController : public QObject
{
    Q_OBJECT

public:
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStateChanged)
    Q_PROPERTY(bool isConnectionInProgress READ isConnectionInProgress NOTIFY connectionStateChanged)
    Q_PROPERTY(QString connectionStateText READ connectionStateText NOTIFY connectionStateChanged)
    Q_PROPERTY(QString downloadSpeedText READ downloadSpeedText NOTIFY trafficSpeedChanged)
    Q_PROPERTY(QString uploadSpeedText READ uploadSpeedText NOTIFY trafficSpeedChanged)

    explicit ConnectionUiController(ConnectionController* connectionController,
                                    ServersController* serversController,
                                    QObject *parent = nullptr);

    ~ConnectionUiController() = default;

    bool isConnected() const;
    bool isConnectionInProgress() const;
    QString connectionStateText() const;
    QString downloadSpeedText() const;
    QString uploadSpeedText() const;

public slots:
    void toggleConnection();

    void openConnection();
    void closeConnection();
    void connectToServer(const QString &serverId);
    void reconnect();
    void scheduleReconnect();
    void scheduleSplitTunnelingUpdate();

    bool isRevokeBlockedDuringActiveConnection(const QString &serverId, int containerIndex, const QString &clientId) const;

    ErrorCode getLastConnectionError();
    void onConnectionStateChanged(Vpn::ConnectionState state);
    void onBytesChanged(quint64 receivedBytes, quint64 sentBytes);

    void onTranslationsUpdated();

signals:
    void connectionStateChanged();
    void trafficSpeedChanged();

    void connectionErrorOccurred(ErrorCode errorCode);

    void connectButtonClicked();
    void preparingConfig();
    void prepareConfig();
    void unsupportedConnectDrawerRequested();
    void noInstalledContainers();

private:
    Vpn::ConnectionState getCurrentConnectionState();
    void notifyConnectionBlocked(ErrorCode errorCode);
    void resetTrafficSpeed();
    QString formatSpeed(double bitsPerSecond) const;

    ConnectionController* m_connectionController;
    ServersController* m_serversController;

    QElapsedTimer m_trafficTimer;
    double m_downloadBitsPerSecond = 0;
    double m_uploadBitsPerSecond = 0;

    QTimer m_reconnectTimer;
    QTimer m_splitTunnelingUpdateTimer;
    bool m_isReconnectPending = false;

    bool m_isConnected = false;
    bool m_isConnectionInProgress = false;
    QString m_connectionStateText = tr("Connect");

    Vpn::ConnectionState m_state;
};

#endif
