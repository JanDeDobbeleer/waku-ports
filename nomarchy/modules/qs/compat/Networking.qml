pragma Singleton
import QtQuick
import Quickshell
import waku.services as S
import "NetworkingUtils.js" as NetworkingUtils

// Quickshell.Networking over the engine's `Network` service. Windows has no NetworkManager, so the
// backend reports NetworkManager (the panel needs one). `devices` holds the Wi-Fi interface (when
// Windows reports a Wi-Fi radio) and each wired adapter.
Singleton {
    id: root

    readonly property int backend: NetworkBackendType.NetworkManager

    property bool wifiEnabled: S.Network.wifiEnabled
    onWifiEnabledChanged: if (wifiEnabled !== S.Network.wifiEnabled) S.Network.setWifiEnabled(wifiEnabled)
    Connections {
        target: S.Network
        function onWifiChanged() { root.wifiEnabled = S.Network.wifiEnabled }
    }
    readonly property bool wifiHardwareEnabled: S.Network.wifiAvailable

    // Constrained or local access may indicate a portal, but does not confirm one.
    readonly property int connectivity: !S.Network.available ? NetworkConnectivity.Unknown
        : S.Network.connectivity === 3 ? NetworkConnectivity.Full
        : S.Network.connectivity === 2 ? NetworkConnectivity.Limited
        : S.Network.connectivity === 1 ? NetworkConnectivity.Limited : NetworkConnectivity.None
    readonly property bool canCheckConnectivity: true
    property bool connectivityCheckEnabled: true
    function checkConnectivity() { S.Network.refreshConnectivity() }

    property WifiDeviceItem wifi: WifiDeviceItem {}

    property Instantiator wired: Instantiator {
        // Only the adapter carrying the connection: the rest are Wi-Fi Direct, Hyper-V and VPN virtuals.
        model: NetworkingUtils.wiredAdapters(S.Network.kind, S.Network.adapters)
        delegate: WiredDeviceItem {
            required property var modelData
            name: NetworkingUtils.adapterName(modelData)
            connected: NetworkingUtils.adapterConnected(modelData) && S.Network.kind === "ethernet"
        }
        onObjectAdded: Qt.callLater(root.collect)
        onObjectRemoved: Qt.callLater(root.collect)
    }

    // A binding, not a rebuild on a signal: the service reports wifiAvailable=false for the first second
    // after start, then true, and no signal the shell hears says so. `wired.count` makes it follow the
    // wired adapters too; collect() stays as the hook the Instantiator calls.
    readonly property var list: {
        var out = []
        if (S.Network.wifiAvailable) out.push(root.wifi)
        for (let i = 0; i < NetworkingUtils.count(wired); ++i) out.push(NetworkingUtils.objectAt(wired, i))
        return out
    }
    function collect() {}

    readonly property var devices: ({ values: root.list })
}
