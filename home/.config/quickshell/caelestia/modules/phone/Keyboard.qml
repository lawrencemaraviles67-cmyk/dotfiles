// On-screen keyboard. It never takes focus; it just says what was pressed.
pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    property bool shifted
    property int sheet: 0 // 0 letters, 1 numbers, 2 more symbols

    signal typed(string text)
    signal backspace
    signal enter
    signal hide

    readonly property var rows: [[["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"], ["a", "s", "d", "f", "g", "h", "j", "k", "l"], ["z", "x", "c", "v", "b", "n", "m"]], [["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"], ["@", "#", "$", "%", "&", "-", "+", "(", ")"], ["*", "\"", "'", ":", ";", "!", "?"]], [["~", "`", "|", "^", "_", "=", "{", "}", "[", "]"], ["\\", "/", "<", ">"], []]][sheet]
    readonly property real unit: (width - 8 - 9 * gap) / 10
    readonly property real gap: 4

    implicitHeight: 200

    MouseArea {
        anchors.fill: parent // keeps presses between keys from going through
    }

    Column {
        anchors.centerIn: parent
        spacing: 6

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.gap

            Repeater {
                model: root.rows[0]

                Key {
                    required property string modelData

                    label: root.shifted ? modelData.toUpperCase() : modelData
                    onPressed: root.send(label)
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.gap

            Repeater {
                model: root.rows[1]

                Key {
                    required property string modelData

                    label: root.shifted ? modelData.toUpperCase() : modelData
                    onPressed: root.send(label)
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.gap

            // Shift, or the second page of symbols
            Key {
                width: root.unit * 1.4
                special: true
                on: root.sheet === 0 && root.shifted
                label: root.sheet === 0 ? "⇧" : root.sheet === 1 ? "=\\<" : "123"
                onPressed: {
                    if (root.sheet === 0)
                        root.shifted = !root.shifted;
                    else
                        root.sheet = root.sheet === 1 ? 2 : 1;
                }
            }

            Repeater {
                model: root.rows[2]

                Key {
                    required property string modelData

                    label: root.shifted ? modelData.toUpperCase() : modelData
                    onPressed: root.send(label)
                }
            }

            Key {
                width: root.unit * 1.4
                special: true
                repeats: true
                label: "⌫"
                onPressed: root.backspace()
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.gap

            Key {
                width: root.unit * 1.5
                special: true
                label: root.sheet === 0 ? "?123" : "ABC"
                onPressed: {
                    root.shifted = false;
                    root.sheet = root.sheet === 0 ? 1 : 0;
                }
            }
            Key {
                label: ","
                onPressed: root.send(label)
            }
            Key {
                width: root.unit * 3.6
                label: "space"
                onPressed: root.send(" ")
            }
            Key {
                label: "."
                onPressed: root.send(label)
            }
            Key {
                width: root.unit * 1.4
                special: true
                label: "⏎"
                onPressed: root.enter()
            }
            Key {
                special: true
                label: "✕"
                onPressed: root.hide()
            }
        }
    }

    function send(text: string): void {
        typed(text);
        shifted = false; // shift lasts for one letter
    }

    component Key: Rectangle {
        id: key

        property string label
        property bool special
        property bool on
        property bool repeats
        signal pressed

        width: root.unit
        height: 40
        radius: tap.pressed ? 6 : 10
        scale: tap.pressed ? 0.92 : 1
        color: on ? Colours.palette.m3primary : special ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainerHighest

        StyledText {
            anchors.centerIn: parent
            text: key.label
            color: key.on ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
            font: Tokens.font.body.medium
        }

        // Holding backspace keeps deleting
        Timer {
            interval: 80
            repeat: true
            running: hold.done && tap.pressed
            onTriggered: key.pressed()
        }

        Timer {
            id: hold

            property bool done

            interval: 400
            running: key.repeats && tap.pressed
            onRunningChanged: if (running)
                done = false
            onTriggered: done = true
        }

        MouseArea {
            id: tap

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: key.pressed()
        }
    }
}
