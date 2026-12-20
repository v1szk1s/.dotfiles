import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Item {
    id: wifiWidget

    // ---- Config ----
    property string device: ""
    property int pollIntervalMs: 5000

    // ---- State ----
    property string state: "disabled"
    property string ssid: ""
    property string detectedDevice: ""
    property bool hovered: false

    implicitWidth: row.implicitWidth + 12
    implicitHeight: 24

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            id: icon
            font.pixelSize: 16
            text: {
                if (wifiWidget.state === "disabled") return "󰤭"
                if (wifiWidget.state === "disconnected") return "󰤯"
                if (wifiWidget.state === "connecting") return "󰤨"
                return "󰤥"
            }
            color: wifiWidget.state === "connected" ? "#a6e3a1"
                 : wifiWidget.state === "connecting" ? "#f9e2af"
                 : wifiWidget.state === "disconnected" ? "#f38ba8"
                 : "#6c7086"
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        // hoverEnabled: true
        // onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: openImpala.running = true
    }

    // Detect the first managed Wi-Fi device if none was configured.
    Process {
        id: deviceDetect
        command: [
            "sh", "-c",
            "nmcli -t -f DEVICE,TYPE device | " +
            "awk -F: '$2 == \"wifi\" { print $1; exit }'"
        ]
        running: wifiWidget.device === ""
        stdout: StdioCollector {
            onStreamFinished: {
                wifiWidget.detectedDevice = this.text.trim()
                statusPoll.running = true
            }
        }
    }

    // Poll NetworkManager status.
    Process {
        id: statusPoll

        property string dev:
            wifiWidget.device !== ""
                ? wifiWidget.device
                : wifiWidget.detectedDevice

        command: [
            "sh", "-c",
            "dev=" + (wifiWidget.device !== ""
                ? "'" + wifiWidget.device + "'"
                : "'" + wifiWidget.detectedDevice + "'") + "; " +

            "[ -z \"$dev\" ] && exit 1; " +

            "wifi_enabled=$(nmcli -t -f WIFI general); " +
            "if [ \"$wifi_enabled\" != \"enabled\" ]; then " +
            "  echo 'STATE=disabled'; exit 0; " +
            "fi; " +

            "line=$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device | " +
            "awk -F: -v d=\"$dev\" '$1 == d && $2 == \"wifi\" { print; exit }'); " +

            "[ -z \"$line\" ] && exit 1; " +

            "state=$(printf '%s' \"$line\" | cut -d: -f3); " +
            "connection=$(printf '%s' \"$line\" | cut -d: -f4); " +

            "echo \"STATE=$state\"; " +
            "echo \"SSID=$connection\""
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                var st = "disconnected"
                var ssid = ""

                for (var i = 0; i < lines.length; i++) {
                    var l = lines[i]

                    if (l.indexOf("STATE=") === 0)
                        st = l.substring(6).trim()

                    if (l.indexOf("SSID=") === 0)
                        ssid = l.substring(5).trim()
                }

                if (st === "disabled") {
                    wifiWidget.state = "disabled"
                } else if (st === "connecting" || st === "configuring") {
                    wifiWidget.state = "connecting"
                } else if (st === "connected" && ssid !== "" && ssid !== "--") {
                    wifiWidget.state = "connected"
                    wifiWidget.ssid = ssid
                } else {
                    wifiWidget.state = "disconnected"
                }
            }
        }
    }

    Timer {
        interval: wifiWidget.pollIntervalMs
        running: true
        repeat: true
        onTriggered: statusPoll.running = true
    }

    Component.onCompleted: {
        if (wifiWidget.device !== "")
            statusPoll.running = true
    }

    Process {
        id: openImpala
        command: [root.terminal, "-T", "[float] Wifi", "-e", "impala"]
    }
}
