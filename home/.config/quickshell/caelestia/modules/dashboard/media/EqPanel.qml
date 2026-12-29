import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// A ten band equalizer for everything you play. It runs as a PipeWire filter chain (see eq.py).
Item {
    id: root

    readonly property var freqs: ["31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presets: ({
            "Flat": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            "Bass": [7, 6, 4, 2, 0, 0, 0, 0, 0, 0],
            "Vocal": [-2, -2, 0, 2, 4, 4, 3, 1, 0, -1],
            "Treble": [0, 0, 0, 0, 0, 1, 3, 5, 6, 6],
            "Rock": [5, 4, 2, 0, -1, 0, 2, 4, 5, 5],
            "Electronic": [6, 5, 1, 0, -2, 2, 1, 3, 5, 6]
        })
    property bool open: false

    function gain(i: int): real {
        return Number(ExtrasState["eq" + (i + 1)]);
    }

    function setGain(i: int, v: real): void {
        ExtrasState["eq" + (i + 1)] = Math.round(Math.max(-12, Math.min(12, v)) * 2) / 2;
        send.restart();
    }

    function setAll(a: var): void {
        for (let i = 0; i < 10; i++)
            ExtrasState["eq" + (i + 1)] = a[i];
        send.restart();
    }

    function apply(): void {
        const script = Quickshell.shellPath("modules/dashboard/media/eq.py");
        if (!ExtrasState.eqOn) {
            Quickshell.execDetached(["python3", script, "off"]);
            return;
        }
        const g = [];
        for (let i = 0; i < 10; i++)
            g.push(String(gain(i)));
        Quickshell.execDetached(["python3", script, "apply"].concat(g));
    }

    // takes no room in the column: a small button over the corner, and the mixer opens as a card on top
    Layout.fillWidth: true
    Layout.preferredHeight: 0
    visible: ExtrasState.eqTab
    z: 50

    Timer {
        id: send

        interval: 350
        onTriggered: root.apply()
    }

    IconButton {
        anchors.right: parent.right
        y: -4
        type: IconButton.Tonal
        icon: "equalizer"
        isRound: true
        shapeMorph: true
        checked: root.open
        onClicked: root.open = !root.open
    }

    Rectangle {
        y: 40
        width: parent.width
        height: col.implicitHeight + 24
        visible: root.open
        radius: Tokens.rounding.large
        color: Colours.palette.m3surfaceContainerHigh

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: col

            anchors.fill: parent
            anchors.margins: 12
            spacing: Tokens.spacing.small

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: ExtrasState.eqOn ? "Equalizer on" : "Equalizer off"
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.small
                }

                IconButton {
                    type: IconButton.Tonal
                    icon: "power_settings_new"
                    isRound: true
                    checked: ExtrasState.eqOn
                    onClicked: {
                        ExtrasState.eqOn = !ExtrasState.eqOn;
                        root.apply();
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                visible: root.open
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: Object.keys(root.presets)

                    Rectangle {
                        id: chip

                        required property string modelData

                        implicitWidth: lbl.implicitWidth + 22
                        implicitHeight: lbl.implicitHeight + 10
                        radius: height / 2
                        color: Colours.palette.m3secondaryContainer

                        StyledText {
                            id: lbl

                            anchors.centerIn: parent
                            text: chip.modelData
                            color: Colours.palette.m3onSecondaryContainer
                            font: Tokens.font.label.medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.setAll(root.presets[chip.modelData]);
                                if (!ExtrasState.eqOn)
                                    ExtrasState.eqOn = true;
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.open
                spacing: 0

                Repeater {
                    model: 10

                    Item {
                        id: band

                        required property int index
                        readonly property real g: root.gain(index)

                        Layout.fillWidth: true
                        implicitHeight: 128

                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (band.g > 0 ? "+" : "") + band.g
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                        }

                        Item {
                            id: track

                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 18
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 20
                            width: 28

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 4
                                height: parent.height
                                radius: 2
                                color: Colours.palette.m3surfaceContainerHighest
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 4
                                radius: 2
                                color: ExtrasState.eqOn ? Colours.palette.m3primary : Colours.palette.m3outline
                                y: band.g >= 0 ? parent.height * (0.5 - band.g / 24) : parent.height / 2
                                height: Math.abs(band.g) / 24 * parent.height
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 18
                                height: 18
                                radius: 9
                                y: parent.height * (0.5 - band.g / 24) - 9
                                color: ExtrasState.eqOn ? Colours.palette.m3primary : Colours.palette.m3outline
                            }

                            MouseArea {
                                function setFrom(my: real): void {
                                    root.setGain(band.index, (0.5 - my / height) * 24);
                                }

                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => setFrom(mouse.y)
                                onPositionChanged: mouse => {
                                    if (pressed)
                                        setFrom(mouse.y);
                                }
                                onDoubleClicked: root.setGain(band.index, 0)
                            }
                        }

                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            text: root.freqs[band.index]
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                        }
                    }
                }
            }
        }
    }
}
