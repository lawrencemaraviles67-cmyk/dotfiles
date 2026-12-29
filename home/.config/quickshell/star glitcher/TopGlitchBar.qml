import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string clockText: "--:--:--"
    property string dateText: "SYNCING"
    property string cpuText: "00%"
    property string memText: "00%"

    implicitHeight: 46

    Process {
        id: telemetryProc
        command: ["sh", "-c", "date '+%H:%M:%S|%Y.%m.%d'; awk '/^cpu / {u=$2+$4; t=$2+$4+$5; if (t>0) printf \"%.0f%%\\n\", u*100/t}' /proc/stat; free | awk '/Mem:/ {printf \"%.0f%%\\n\", $3*100/$2}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                if (lines.length >= 3) {
                    const dt = lines[0].split("|");
                    if (dt.length >= 2) {
                        root.clockText = dt[0];
                        root.dateText = dt[1];
                    }
                    root.cpuText = lines[1].trim();
                    root.memText = lines[2].trim();
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: telemetryProc.running = true
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        color: Qt.rgba(
            Qt.color(ModeData.currentMode.panel).r,
            Qt.color(ModeData.currentMode.panel).g,
            Qt.color(ModeData.currentMode.panel).b,
            0.88
        )
        border.color: ModeData.currentMode.primary
        border.width: 1

        Rectangle {
            height: 2
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: ModeData.currentMode.primary }
                GradientStop { position: 0.5; color: ModeData.currentMode.secondary }
                GradientStop { position: 1.0; color: ModeData.currentMode.primary }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 16

            RowLayout {
                spacing: 10

                Rectangle {
                    width: 26
                    height: 26
                    color: "transparent"
                    border.color: ModeData.currentMode.secondary
                    border.width: 1.5
                    rotation: 45

                    Text {
                        anchors.centerIn: parent
                        rotation: -45
                        text: ModeData.currentMode.key
                        color: ModeData.currentMode.primary
                        font.family: "JetBrains Mono"
                        font.pixelSize: 12
                        font.bold: true
                    }
                }

                GlitchText {
                    text: "SG:ZR // " + ModeData.currentMode.name
                    mainColor: "#f8fafc"
                    cyanOffsetColor: ModeData.currentMode.secondary
                    magentaOffsetColor: ModeData.currentMode.primary
                    pixelSize: 14
                    intensity: ModeData.currentMode.glitchIntensity
                    burst: ModeData.glitchBurst
                }

                Text {
                    text: "[" + ModeData.currentMode.subtitle + "]"
                    color: ModeData.currentMode.secondary
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    font.letterSpacing: 1.4
                }
            }

            Item { Layout.fillWidth: true }

            SpectrumVisualizer {
                Layout.preferredWidth: 160
                Layout.preferredHeight: 22
                barCount: 18
                primaryColor: ModeData.currentMode.primary
                secondaryColor: ModeData.currentMode.secondary
                energy: ModeData.currentMode.spinSpeed * 0.65
                burst: ModeData.glitchBurst
            }

            Item { Layout.fillWidth: true }

            RowLayout {
                spacing: 14

                Text {
                    text: "CPU " + root.cpuText
                    color: ModeData.currentMode.secondary
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    font.bold: true
                }

                Text {
                    text: "MEM " + root.memText
                    color: ModeData.currentMode.primary
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    font.bold: true
                }

                Rectangle {
                    width: 1
                    height: 16
                    color: ModeData.currentMode.primary
                    opacity: 0.5
                }

                Text {
                    text: root.dateText
                    color: "#94a3b8"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                }

                GlitchText {
                    text: root.clockText
                    mainColor: "#ffffff"
                    cyanOffsetColor: ModeData.currentMode.secondary
                    magentaOffsetColor: ModeData.currentMode.primary
                    pixelSize: 14
                    intensity: 0.35
                    burst: ModeData.glitchBurst
                }
            }
        }
    }
}
