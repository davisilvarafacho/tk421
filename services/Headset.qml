pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Corsair HS80 RGB Wireless through its USB dongle (1b1c:0a6b). Read only: headset/read.py sends GET requests only (the
// Hs80 class of ../hs80-headset/hs80_client.py) and prints one json line. Read once a minute for the toolbar chip and
// every 30 s while the panel is open. `mock` feeds fake states for visual checks (IPC `headset`). Panel: dropdown/HeadsetPanel.qml.
Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("headset/read.py")

    property bool mock: false
    property string mockState: "battery"   // battery | charging | full | low | silent

    // What the headset reports. `online` is false when the dongle does not get an answer (headset off or out of range).
    property bool online: false
    property string error: "silent"         // silent | no-dongle | permission
    property real battery: 0                // percent
    property int batteryState: 2            // 1 charging, 2 discharging, 3 full
    property bool micMuted: false
    property bool boomUp: false
    property bool sidetoneMuted: false
    property real sidetone: 0
    property real micLevel: 0
    property bool powerSaving: false
    property int shutoffMin: 0
    property real fwHeadset: -1
    property real fwBootloader: -1
    property real fwDongle: -1

    readonly property int percent: Math.round(battery)
    readonly property bool low: online && batteryState === 2 && battery <= 15

    function hex(v) {
        return v < 0 ? "--" : "0x" + (v >>> 0).toString(16).toUpperCase().padStart(8, "0")
    }

    function apply(d) {
        if (!d.ok) {
            online = false
            error = d.error || "silent"
            return
        }
        online = true
        error = ""
        battery = d.battery
        batteryState = d.batteryState ?? 2
        micMuted = d.micMuted ?? false
        boomUp = d.boomUp ?? false
        sidetoneMuted = d.sidetoneMuted ?? false
        sidetone = d.sidetone ?? 0
        micLevel = d.micLevel ?? 0
        powerSaving = d.powerSaving ?? false
        shutoffMin = d.shutoffMin ?? 0
        fwHeadset = d.fwHeadset ?? -1
        fwBootloader = d.fwBootloader ?? -1
        fwDongle = d.fwDongle ?? -1
    }

    function applyMock() {
        const m = mockState
        if (m === "silent") {
            apply({ ok: false, error: "silent" })
            return
        }
        apply({
            ok: true,
            battery: m === "charging" ? 34 : m === "full" ? 100 : m === "low" ? 12 : 78,
            batteryState: m === "charging" ? 1 : m === "full" ? 3 : 2,
            micMuted: m === "low", boomUp: m === "low", sidetoneMuted: m === "full", sidetone: m === "full" ? 0 : 40,
            micLevel: 80, powerSaving: m !== "full", shutoffMin: m === "full" ? 30 : 15,
            fwHeadset: 0x00030A12, fwBootloader: 0x00010004, fwDongle: 0x00020B07
        })
    }

    function refresh() {
        if (mock) {
            applyMock()
            return
        }
        if (!proc.running)
            proc.running = true
    }

    onMockChanged: refresh()
    onMockStateChanged: if (mock) refresh()
    Component.onCompleted: refresh()

    Timer {
        interval: Dropdown.current === "headset" ? 30000 : 60000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Process {
        id: proc

        command: ["python3", root.script]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.apply(JSON.parse(text))
                } catch (e) {
                    root.apply({ ok: false, error: "silent" })
                }
            }
        }
    }

    IpcHandler {
        target: "headset"

        function status(): string {
            return "online=" + root.online + " battery=" + root.percent + " state=" + root.batteryState + " muted=" + root.micMuted
                + " error=" + root.error + " mock=" + root.mock
        }

        function refresh(): void {
            root.refresh()
        }

        function setMock(on: bool): void {
            root.mock = on
        }

        function setMockState(state: string): void {
            if (["battery", "charging", "full", "low", "silent"].indexOf(state) >= 0)
                root.mockState = state
        }
    }
}
