//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: shellRoot

    IpcHandler {
        target: "sg"

        function next(): void {
            ModeData.nextMode();
        }

        function prev(): void {
            ModeData.prevMode();
        }

        function setMode(index: int): void {
            ModeData.setMode(index);
        }

        function glitch(): void {
            ModeData.triggerGlitch();
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: 46
            color: "transparent"

            TopGlitchBar {
                anchors.fill: parent
            }
        }
    }

    PanelWindow {
        id: sigilOverlay
        WlrLayershell.layer: WlrLayer.Bottom
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        color: "transparent"

        implicitWidth: 480
        implicitHeight: 290

        CenterCoreOverlay {
            anchors.centerIn: parent
        }
    }

    PanelWindow {
        id: modeDockWindow
        anchors {
            bottom: true
        }
        margins {
            bottom: 8
        }
        implicitWidth: 700
        implicitHeight: 62
        color: "transparent"

        ModeDock {
            anchors.fill: parent
        }
    }
}
