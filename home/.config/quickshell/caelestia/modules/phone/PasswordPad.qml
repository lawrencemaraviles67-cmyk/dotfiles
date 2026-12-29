// Unlock with the login password: a shape per character and a full keyboard
pragma ComponentBehavior: Bound

import QtQuick
import qs.services

FocusScope {
    id: root

    property string typed
    property bool open

    signal unlocked
    signal closed

    readonly property bool busy: check.item?.busy ?? false
    readonly property string message: check.status === Loader.Error ? "Password unlock isn't available" : check.item?.message ?? ""

    implicitHeight: column.implicitHeight

    function add(text: string): void {
        if (!busy)
            typed += text;
    }

    function erase(): void {
        if (!busy)
            typed = typed.slice(0, -1);
    }

    function submit(): void {
        if (check.item && typed) {
            check.item.submit(typed);
            typed = "";
        }
    }

    // One entry per character, so earlier shapes stay as they are
    onTypedChanged: {
        while (shapes.count < typed.length)
            shapes.append({});
        while (shapes.count > typed.length)
            shapes.remove(shapes.count - 1);
    }

    onOpenChanged: {
        typed = "";
        if (open)
            field.forceActiveFocus();
    }

    ListModel {
        id: shapes
    }

    Loader {
        id: check

        source: "PasswordCheck.qml"
    }

    Connections {
        function onPassed(): void {
            root.unlocked();
        }
        function onFailed(): void {
            shake.restart();
        }

        target: check.item
    }

    // A real keyboard works too
    Item {
        id: field

        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.submit();
            else if (event.key === Qt.Key_Backspace)
                root.erase();
            else if (event.key === Qt.Key_Escape)
                root.closed();
            else if (event.text && /^[^\x00-\x1F\x7F-\x9F]+$/.test(event.text))
                root.add(event.text);
            else
                return;
            event.accepted = true;
        }
    }

    Column {
        id: column

        width: parent.width
        spacing: 14

        Text {
            width: parent.width - 32
            x: 16
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.busy ? "Checking…" : root.message || "Enter your password"
            color: root.message && !root.busy ? "#ffb4ab" : "white"
            font.pixelSize: 14
        }

        Item {
            id: box

            property real offset

            x: 24 + offset
            width: parent.width - 48
            height: 30
            clip: true

            Row {
                // Centred until it's too long, then the newest stay in view
                x: width > box.width ? box.width - width : (box.width - width) / 2
                height: parent.height
                spacing: 3

                Repeater {
                    model: shapes

                    Item {
                        width: 22
                        height: 30

                        Rectangle {
                            anchors.centerIn: parent
                            width: 11
                            height: 11
                            radius: 6
                            visible: symbol.status !== Loader.Ready
                            color: Colours.palette.m3primary
                        }

                        Loader {
                            id: symbol

                            anchors.centerIn: parent
                            source: "PinShape.qml"
                            scale: 0.75

                            NumberAnimation on opacity {
                                from: 0
                                to: 1
                                duration: 200
                            }
                            NumberAnimation on rotation {
                                from: -120
                                to: 0
                                duration: 300
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }

            SequentialAnimation {
                id: shake

                NumberAnimation {
                    target: box
                    property: "offset"
                    to: 12
                    duration: 60
                }
                NumberAnimation {
                    target: box
                    property: "offset"
                    to: -12
                    duration: 80
                }
                NumberAnimation {
                    target: box
                    property: "offset"
                    to: 0
                    duration: 60
                }
            }
        }

        Keyboard {
            width: parent.width
            height: 200
            onTyped: text => root.add(text)
            onBackspace: root.erase()
            onEnter: root.submit()
            onHide: root.closed()
        }
    }
}
