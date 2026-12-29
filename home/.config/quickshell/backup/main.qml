import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 34
    
    // Deep cosmic background space
    color: "#0B0813" 

    Rectangle {
        id: barContainer
        anchors.fill: parent
        color: "transparent"

        // Bottom border simulating a glowing neon neon rail
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 2
            
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#FF1493" } // Deep Pink (Halcyon Edge)
                GradientStop { position: 0.5; color: "#00FFFF" } // Cyan Shard / Binary
                GradientStop { position: 1.0; color: "#9400D3" } // Orchid / Onslaught
            }
        }

        // Left Module: Active Workspace Status (Glitch Indicators)
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 15
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Text { 
                text: "✦ CORE" 
                color: "#00FFFF"
                font.pixelSize: 13
                font.bold: true 
            }
            Text { 
                text: "⧉ SPECTRUM" 
                color: "#FF1493"
                font.pixelSize: 13
            }
            Text { 
                text: "⧇ VOID" 
                color: "#7B1FA2"
                font.pixelSize: 13
            }
        }

        // Center Module: Central Pulse Node
        Rectangle {
            anchors.centerIn: parent
            width: 140
            height: 22
            radius: 4
            color: "#161224"
            border.color: pulseAnimation.running ? "#FF1493" : "#00FFFF"
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: "SYSTEM STATUS: STABLE"
                color: "#E0E0E0"
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1

            }
            
            // Subtle looping core brightness shifting
            SequentialAnimation on opacity {
                id: pulseAnimation
                loops: Animation.Infinite
                PropertyAnimation { to: 0.6; duration: 800; easing.type: Easing.InOutQuad }
                PropertyAnimation { to: 1.0; duration: 400; easing.type: Easing.Direct }
            }
        }

        // Right Module: System Clock / Hardware Metric Node
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 15
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                text: "Ξ 100% Δ"
                color: "#00FFFF"
                font.pixelSize: 12
            }

            Text {
                id: timeText
                text: "16:40"
                color: "#FFFFFF"
                font.pixelSize: 13
                font.bold: true
            }
        }
    }
}

