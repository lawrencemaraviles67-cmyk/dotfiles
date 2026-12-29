pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Services
import Caelestia.Config
import qs.components
import qs.services

// Asks "are you sure?" before a session button runs, and plays a screen-off animation before it does.
Scope {
    id: root

    property var cmd: []
    property bool asking: false
    property bool leaving: false
    readonly property string cmdText: cmd.join(" ")
    readonly property string what: /poweroff|shutdown/.test(cmdText) ? "Shut down" : /reboot/.test(cmdText) ? "Restart" : /hibernate|suspend/.test(cmdText) ? "Hibernate" : /logout|exit|terminate|quit/.test(cmdText) ? "Log out" : "Run this"
    readonly property string icon: what === "Shut down" ? "power_settings_new" : what === "Restart" ? "restart_alt" : what === "Hibernate" ? "downloading" : what === "Log out" ? "logout" : "warning"

    function run(): void {
        if (!SessionManager.exec(cmd))
            Quickshell.execDetached(cmd);
    }

    function go(): void {
        asking = false;
        if (ExtrasState.shutdownAnim) {
            leaving = true;
            doIt.interval = ExtrasState.shutdownAnimMs + 150;
            doIt.restart();
        } else {
            run();
        }
    }

    Timer {
        id: doIt

        onTriggered: {
            root.run();
            // if it was only a log out or the command failed, give the screen back
            reset.restart();
        }
    }

    Timer {
        id: reset

        interval: 4000
        onTriggered: root.leaving = false
    }

    Connections {
        function onSessionRequestChanged(): void {
            if (!ExtrasState.sessionRequest)
                return;
            try {
                root.cmd = JSON.parse(ExtrasState.sessionRequest);
            } catch (e) {
                root.cmd = [];
            }
            ExtrasState.sessionRequest = "";
            if (!root.cmd.length)
                return;
            if (ExtrasState.sessionConfirm)
                root.asking = true;
            else
                root.go();
        }

        target: ExtrasState
    }

    Variants {
        model: root.asking || root.leaving ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData
            readonly property bool mine: modelData.name === (Hyprland.focusedMonitor?.name ?? modelData.name)

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-session-guard"
            WlrLayershell.keyboardFocus: root.asking && mine ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // dim and ask
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.5)
                opacity: root.asking ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: 180 }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.asking = false
                }
            }

            Rectangle {
                id: dialog

                visible: root.asking && win.mine
                anchors.centerIn: parent
                width: 380
                height: col.implicitHeight + 56
                radius: 36
                color: Colours.palette.m3surfaceContainerHigh
                scale: visible ? 1 : 0.85
                opacity: visible ? 1 : 0
                focus: visible

                Behavior on scale {
                    NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                Keys.onEscapePressed: root.asking = false
                Keys.onReturnPressed: root.go()
                Keys.onEnterPressed: root.go()

                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    id: col

                    anchors.centerIn: parent
                    width: parent.width - 56
                    spacing: 16

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 72
                        implicitHeight: 72
                        radius: 36
                        color: Colours.palette.m3errorContainer

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: root.icon
                            color: Colours.palette.m3onErrorContainer
                            fontStyle: Tokens.font.icon.size(34).build()
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Are you sure?"
                        font: Tokens.font.headline.small
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.what + " now. Anything you haven't saved will be lost."
                        horizontalAlignment: Text.AlignHCenter
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        color: Colours.palette.m3onSurfaceVariant
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 48
                            radius: 24
                            color: Colours.palette.m3secondaryContainer

                            StyledText {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: Colours.palette.m3onSecondaryContainer
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.asking = false
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 48
                            radius: 24
                            color: Colours.palette.m3error

                            StyledText {
                                anchors.centerIn: parent
                                text: root.what === "Run this" ? "Yes" : "Yes, " + root.what.toLowerCase()
                                color: Colours.palette.m3onError
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.go()
                            }
                        }
                    }
                }
            }

            // the screen-off animation
            Item {
                id: off

                property real t: 0

                anchors.fill: parent
                visible: root.leaving

                NumberAnimation on t {
                    running: root.leaving
                    from: 0
                    to: 1
                    duration: ExtrasState.shutdownAnimMs
                }

                TransitionFx {
                    anchors.fill: parent
                    type: ExtrasState.shutdownAnimStyle
                    t: off.t
                    dir: ExtrasState.shutdownDir
                    seed: 7
                    cover: ExtrasState.shutdownColor === "primary" ? Colours.palette.m3primary : "black"
                }

                // the last bit goes fully black whatever the style
                Rectangle {
                    anchors.fill: parent
                    color: "black"
                    opacity: Math.max(0, (off.t - 0.92) * 12)
                }
            }
        }
    }
}
