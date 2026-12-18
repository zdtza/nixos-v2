pragma Singleton

// Shared BlueZ state and actions for every per-screen BluetoothPanel panel.
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io

Item {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: !!adapter
    // Quickshell can start before it receives BlueZ's Powered update. A
    // connected device is definitive evidence that the adapter is powered, so
    // do not render Bluetooth as off while that initial property is stale.
    readonly property bool powered: available && (adapter.enabled || connectedDevices.length > 0)
    readonly property var deviceObjects: Bluetooth.devices ? Bluetooth.devices.values : []
    readonly property var devices: sortedDevices()
    readonly property var connectedDevices: devices.filter(device => isConnected(device))
    readonly property string icon: !powered ? "󰂲" : connectedDevices.length > 0 ? "󰂱" : "󰂯"

    property int scannerUsers: 0
    // Discovery never finishes on its own, so a refresh counts as searching
    // for a fixed window after discovery restarts.
    readonly property bool refreshing: powered && refreshTimer.running
    property bool scannerActive: false
    property var connectedAddresses: ({})
    property bool connectionSnapshotReady: false

    // Quickshell 0.3 can miss BlueZ Connected property changes, leaving its BluetoothDevice.connected cache stale until shell restart.
    Process {
        id: connectionStatusProcess
        command: ["bluetoothctl", "devices", "Connected"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.updateConnectedAddresses(text)
        }
    }

    Timer {
        interval: 1500
        repeat: true
        running: root.available
        triggeredOnStart: true
        onTriggered: if (!connectionStatusProcess.running)
            connectionStatusProcess.running = true
    }

    // BluetoothDevice.pair() delegates authentication to BlueZ.
    Process {
        running: true
        stdinEnabled: true
        command: ["sh", "-c",
            "exec bluetoothctl --agent NoInputNoOutput >/dev/null 2>&1"]
    }

    function sortedDevices(): var {
        const rows = deviceObjects.filter(device => device && device.adapter === adapter);
        rows.sort((a, b) => {
            const aConnected = isConnected(a);
            const bConnected = isConnected(b);
            if (aConnected !== bConnected) return aConnected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            return deviceLabel(a).localeCompare(deviceLabel(b));
        });
        return rows;
    }

    function updateConnectedAddresses(output: string): void {
        const addresses = {};
        const matches = String(output).match(/[0-9a-f]{2}(?::[0-9a-f]{2}){5}/gi) || [];
        for (const address of matches)
            addresses[address.toUpperCase()] = true;
        connectedAddresses = addresses;
        connectionSnapshotReady = true;
    }

    function isConnected(device: var): bool {
        if (!device) return false;
        if (!connectionSnapshotReady) return device.connected;
        return connectedAddresses[String(device.address).toUpperCase()] === true;
    }

    function deviceLabel(device: var): string {
        if (!device) return "Unknown device";
        return device.name || device.deviceName || device.address || "Unknown device";
    }

    function deviceIcon(device: var): string {
        const icon = String(device && device.icon ? device.icon : "").toLowerCase();
        if (icon.includes("head") || icon.includes("audio")) return "󰋋";
        if (icon.includes("keyboard")) return "󰌌";
        if (icon.includes("mouse")) return "󰍽";
        if (icon.includes("phone")) return "󰏲";
        if (icon.includes("game")) return "󰊴";
        return "󰂯";
    }

    function toggle(): void {
        if (available) adapter.enabled = !adapter.enabled;
    }

    function activate(device: var): void {
        if (!powered || !device || isConnected(device) || device.pairing) return;
        if (device.paired) {
            // Explicit selection is consent to trust device for future reconnects.
            device.trusted = true;
            device.connect();
        } else {
            // Trust only once pairing succeeds: BlueZ never expires a trusted
            // device, so a failed attempt would leave it listed forever.
            device.pair();
        }
    }

    // Trust a device as soon as a pairing started here completes.
    Instantiator {
        model: root.deviceObjects

        Connections {
            required property var modelData
            target: modelData
            function onPairedChanged(): void {
                if (modelData.paired && !modelData.trusted)
                    modelData.trusted = true;
            }
        }
    }

    function disconnect(device: var): void {
        if (device && isConnected(device)) device.disconnect();
    }

    function forget(device: var): void {
        if (device && device.paired) device.forget();
    }

    function refresh(): void {
        if (!powered || refreshing) return;
        refreshTimer.restart();
        // The discovery timer below starts it again while the panel is open.
        if (adapter.discovering) adapter.discovering = false;
    }

    function stopRefresh(): void {
        refreshTimer.stop();
    }

    Timer {
        id: refreshTimer
        interval: 8000
    }

    function acquireScanner(): void {
        scannerUsers++;
        updateScanner();
    }

    function releaseScanner(): void {
        scannerUsers = Math.max(0, scannerUsers - 1);
        updateScanner();
    }

    function updateScanner(): void {
        if (!adapter) return;
        const shouldScan = scannerUsers > 0 && adapter.enabled;
        if (!shouldScan && scannerActive) {
            scannerActive = false;
            if (adapter.discovering) adapter.discovering = false;
        }
    }

    // BlueZ may report Enabled briefly before discovery is ready.
    Timer {
        interval: 750
        repeat: true
        running: root.scannerUsers > 0 && root.adapter && root.adapter.enabled
            && root.adapter.state === BluetoothAdapterState.Enabled
            && !root.adapter.discovering
        onTriggered: {
            root.scannerActive = true;
            root.adapter.discovering = true;
        }
    }

    onAdapterChanged: {
        scannerActive = false;
        updateScanner();
    }

    // Stop discovery when the adapter itself is powered off.
    Connections {
        target: root.adapter
        function onEnabledChanged(): void { root.updateScanner(); }
    }
}
