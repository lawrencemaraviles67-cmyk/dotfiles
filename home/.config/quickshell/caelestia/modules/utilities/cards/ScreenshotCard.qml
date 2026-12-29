import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services

// Screenshot buttons for the utilities panel: region (square or lasso), fullscreen and the focused window.
StyledRect {
    id: root

    required property var screenState

    readonly property bool onHypr: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""
    readonly property string method: ExtrasState.ssMethod === "hyprshot" && onHypr ? "hyprshot" : "grim"
    readonly property string script: Quickshell.shellPath("modules/screenshot.sh")

    function shoot(mode: string): void {
        root.screenState.utilities = false;
        if (mode === "lasso") {
            lassoTimer.restart();
            return;
        }
        Quickshell.execDetached(["bash", script, mode, method, ExtrasState.ssDir, ExtrasState.ssCopy ? "1" : "0", ExtrasState.ssNotify ? "1" : "0", "", ExtrasState.ssOcrLang]);
    }

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + Tokens.padding.large * 2
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer

    Timer {
        id: lassoTimer

        interval: 450
        onTriggered: ExtrasState.lassoRun++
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
                text: "Screenshot"
                font: Tokens.font.body.medium
            }

            Repeater {
                model: !ExtrasState.ssShowMethod ? [] : root.onHypr ? ["grim", "hyprshot"] : ["grim"]

                StyledRect {
                    id: mchip

                    required property string modelData
                    readonly property bool active: root.method === modelData

                    implicitWidth: mtext.implicitWidth + Tokens.padding.large * 2
                    implicitHeight: mtext.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.full
                    color: active ? Colours.palette.m3secondary : Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                    StyledText {
                        id: mtext

                        anchors.centerIn: parent
                        text: mchip.modelData
                        color: mchip.active ? Colours.palette.m3onSecondary : Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.ssMethod = mchip.modelData
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Tokens.spacing.small
            columnSpacing: Tokens.spacing.small

            Repeater {
                model: [
                    {
                        "mode": "square",
                        "icon": "crop_square",
                        "label": "Region square"
                    },
                    {
                        "mode": "lasso",
                        "icon": "gesture",
                        "label": "Region lasso"
                    },
                    {
                        "mode": "full",
                        "icon": "fullscreen",
                        "label": "Fullscreen"
                    },
                    {
                        "mode": "window",
                        "icon": "web_asset",
                        "label": "Focused window"
                    },
                    {
                        "mode": "ocr",
                        "icon": "document_scanner",
                        "label": "Text from region"
                    },
                    {
                        "mode": "ocrfull",
                        "icon": "text_fields",
                        "label": "Text from screen"
                    }
                ].filter(b => ExtrasState["ssBtn" + b.mode.charAt(0).toUpperCase() + b.mode.slice(1)])

                StyledRect {
                    id: btn

                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: brow.implicitHeight + Tokens.padding.medium * 2
                    radius: Tokens.rounding.large
                    color: ma.containsMouse ? Colours.layer(Colours.palette.m3surfaceContainerHighest, 3) : Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                    RowLayout {
                        id: brow

                        anchors.centerIn: parent
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            text: btn.modelData.icon
                            color: Colours.palette.m3primary
                        }

                        StyledText {
                            text: btn.modelData.label
                            font: Tokens.font.body.small
                        }
                    }

                    MouseArea {
                        id: ma

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shoot(btn.modelData.mode)
                    }
                }
            }
        }
    }
}
