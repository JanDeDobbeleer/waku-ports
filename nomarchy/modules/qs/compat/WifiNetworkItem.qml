import QtQuick
import waku.services as S

// One scanned Wi-Fi network, with the surface of Quickshell.Networking's WifiNetwork that the panel uses.
QtObject {
    id: net

    property string name: ""
    property real signalStrength: 0
    property int security: WifiSecurityType.Open
    property bool connected: false
    property bool known: false
    property bool hidden: false
    readonly property bool stateChanging: false

    signal connectionFailed(int reason)

    function connect() {
        if (!S.Network.connectTo(net.name))
            net.connectionFailed(ConnectionFailReason.NoSecrets)
    }

    function connectWithPsk(passphrase: string): void {
        if (!S.Network.connectTo(net.name, passphrase))
            net.connectionFailed(ConnectionFailReason.WifiClientFailed)
    }

    function connectHidden(ssid: string, passphrase: string): void {
        if (!S.Network.connectHidden(ssid, passphrase))
            net.connectionFailed(ConnectionFailReason.WifiClientFailed)
    }

    property Connections connectionWatch: Connections {
        target: S.Network
        function onWifiConnectionFailed(ssid: string, reason: string): void {
            if (ssid !== net.name) return
            if (reason === "invalidCredential")
                net.connectionFailed(ConnectionFailReason.WifiAuthTimeout)
            else if (reason === "networkNotAvailable")
                net.connectionFailed(ConnectionFailReason.WifiNetworkLost)
            else if (reason === "accessRevoked")
                net.connectionFailed(ConnectionFailReason.WifiAccessDenied)
            else if (reason === "unsupportedAuthenticationProtocol")
                net.connectionFailed(ConnectionFailReason.WifiUnsupportedAuth)
            else
                net.connectionFailed(ConnectionFailReason.WifiClientFailed)
        }
    }

    function disconnect() {
        if (!S.Network.disconnectWifi(net.name))
            net.connectionFailed(ConnectionFailReason.WifiClientFailed)
    }

    function forget() {
        if (!S.Network.forgetWifi(net.name))
            net.connectionFailed(ConnectionFailReason.WifiClientFailed)
    }
}
