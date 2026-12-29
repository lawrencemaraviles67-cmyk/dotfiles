import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

// Colour picker (hyprpicker), "What's this?" (a screenshot sent to the AI) and Kill (click a window to close it, like xkill).
StyledRect {
    id: root

    required property var screenState

    property string fmt: "hex"
    readonly property var fmtList: ["hex", "rgb", "hsl"].filter(f => ExtrasState["utilFmt" + f.charAt(0).toUpperCase() + f.slice(1)])
    readonly property string useFmt: fmtList.indexOf(fmt) >= 0 ? fmt : (fmtList[0] ?? "hex")
    property bool confirming: false

    function close(): void {
        root.screenState.utilities = false;
    }

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer

    component Btn: StyledRect {
        id: btn

        property string icon
        property string label
        property bool danger
        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: brow.implicitHeight + Tokens.padding.medium * 2
        radius: Tokens.rounding.large
        color: danger ? Colours.palette.m3errorContainer : ma.containsMouse ? Colours.layer(Colours.palette.m3surfaceContainerHighest, 3) : Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

        RowLayout {
            id: brow

            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.medium
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: btn.icon
                color: btn.danger ? Colours.palette.m3onErrorContainer : Colours.palette.m3primary
            }
            StyledText {
                Layout.fillWidth: true
                text: btn.label
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                color: btn.danger ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurface
                font: Tokens.font.body.small
            }
        }

        MouseArea {
            id: ma

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: "Tools"
                font: Tokens.font.body.medium
            }

            // colour format
            Repeater {
                model: root.fmtList

                StyledRect {
                    id: chip

                    required property string modelData
                    readonly property bool active: root.useFmt === modelData

                    implicitWidth: ctext.implicitWidth + Tokens.padding.large * 2
                    implicitHeight: ctext.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.full
                    color: active ? Colours.palette.m3secondary : Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                    StyledText {
                        id: ctext

                        anchors.centerIn: parent
                        text: chip.modelData
                        color: chip.active ? Colours.palette.m3onSecondary : Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.fmt = chip.modelData
                    }
                }
            }
        }

        // the last colour that was picked
        RowLayout {
            Layout.fillWidth: true
            visible: ExtrasState.lastPicked.length > 0
            spacing: Tokens.spacing.small

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: ExtrasState.lastPickedHex
                border.width: 1
                border.color: Colours.palette.m3outlineVariant
            }
            StyledText {
                Layout.fillWidth: true
                text: ExtrasState.lastPicked + "  (copied)"
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Tokens.spacing.small
            columnSpacing: Tokens.spacing.small

            Btn {
                visible: ExtrasState.utilPicker
                icon: "colorize"
                label: "Colour picker"
                onClicked: {
                    root.close();
                    ExtrasState.utilPick(root.useFmt);
                }
            }
            Btn {
                visible: ExtrasState.utilWhat && ExtrasState.utilWhatRegion
                icon: "help"
                label: "What's this? Region"
                onClicked: {
                    root.close();
                    ExtrasState.utilAsk("region");
                }
            }
            Btn {
                visible: ExtrasState.utilWhat && ExtrasState.utilWhatFull
                icon: "fullscreen"
                label: "What's this? Screen"
                onClicked: {
                    root.close();
                    ExtrasState.utilAsk("full");
                }
            }
        }

        Btn {
            visible: ExtrasState.utilKill && !root.confirming
            icon: "close"
            label: "Kill a window"
            danger: true
            onClicked: root.confirming = true
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: ExtrasState.utilKill && root.confirming
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Turn on kill mode? The next window you click is closed at once, without asking its program, and anything unsaved in it is lost. Esc cancels."
                font: Tokens.font.body.small
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                Btn {
                    icon: "check"
                    label: "Turn on"
                    danger: true
                    onClicked: {
                        root.confirming = false;
                        root.close();
                        ExtrasState.utilKillGo();
                    }
                }
                Btn {
                    icon: "undo"
                    label: "Cancel"
                    onClicked: root.confirming = false
                }
            }
        }
    }
}
