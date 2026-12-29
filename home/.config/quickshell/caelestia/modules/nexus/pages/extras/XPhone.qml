import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "Phone"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Phone"
    }

    Rectangle {
        visible: true
        Layout.fillWidth: true
        implicitHeight: 46 + flow_phonePos.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Placement"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_phonePos

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["bottom-left", "Bottom left"], ["bottom", "Bottom"], ["bottom-right", "Bottom right"], ["left", "Left"], ["right", "Right"], ["top-left", "Top left"], ["top-right", "Top right"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.phonePos === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.phonePos = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: true
        icon: "screen_rotation"
        label: "Rotation"
        valueLabel: Math.round(ExtrasState.phoneRotation) + "°"
        value: (ExtrasState.phoneRotation - -45) / (45 - -45)
        onMoved: v => ExtrasState.phoneRotation = -45 + v * (45 - -45)
    }

    ToggleRow {
        visible: true
        text: "Rotate the phone 90 degrees"
        subtext: "Turns the phone on its side (landscape)"
        checked: ExtrasState.phoneLandscape
        onToggled: ExtrasState.phoneLandscape = checked
    }

    SliderRow {
        visible: true
        icon: "layers"
        label: "Thickness"
        valueLabel: Math.round(ExtrasState.phoneThickness) + " px"
        value: (ExtrasState.phoneThickness - 0) / (24 - 0)
        onMoved: v => ExtrasState.phoneThickness = 0 + v * (24 - 0)
    }

    ToggleRow {
        text: "Full 3D mode"
        subtext: "Drag the phone with left click to turn it. Hold Alt to drag from anywhere on it"
        checked: ExtrasState.phone3d
        onToggled: ExtrasState.phone3d = checked
    }

    SliderRow {
        last: true
        visible: ExtrasState.phone3d
        icon: "360"
        label: "Drag sensitivity"
        valueLabel: ExtrasState.phoneSpin.toFixed(2) + "x"
        value: (ExtrasState.phoneSpin - 0.1) / (1.5 - 0.1)
        onMoved: v => ExtrasState.phoneSpin = 0.1 + v * (1.5 - 0.1)
    }

    ExtrasReset {
        what: "phone"
        onConfirmed: {
            ExtrasState.phonePos = "bottom-left";
            ExtrasState.phoneRotation = 0;
            ExtrasState.phoneLandscape = false;
            ExtrasState.phoneThickness = 8;
            ExtrasState.phone3d = false;
            ExtrasState.phoneSpin = 0.5;
        }
    }

    SectionHeader {
        text: "Phone cards"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.phoneCloseAnim
        visible: true
        text: "Slide cards away when closed"
        subtext: "Cards close with the same slide up and fade as a swipe, also when you close them with a button or Close all"
        checked: ExtrasState.phoneCloseAnim
        onToggled: ExtrasState.phoneCloseAnim = checked
    }

    ExtrasReset {
        what: "phone cards"
        onConfirmed: {
            ExtrasState.phoneCloseAnim = true;
        }
    }

    SectionHeader {
        text: "Text back"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.autoReply
        visible: true
        text: "Text back button on notifications"
        subtext: "A button on every notification that asks Are you sure?, then sends your auto text through an online app. For friends who keep calling"
        checked: ExtrasState.autoReply
        onToggled: ExtrasState.autoReply = checked
    }

    ToggleRow {
        visible: ExtrasState.autoReply
        text: "Only on call notifications"
        subtext: "Shows the button only when the notification looks like a call"
        checked: ExtrasState.replyOnlyCalls
        onToggled: ExtrasState.replyOnlyCalls = checked
    }

    Rectangle {
        visible: ExtrasState.autoReply
        Layout.fillWidth: true
        implicitHeight: 46 + flow_replyMethod.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Send through"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_replyMethod

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["telegram", "Telegram bot"], ["discord", "Discord webhook"], ["webhook", "Any webhook address"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.replyMethod === modelData[0]

                    width: optText.implicitWidth + 30
                    height: 34
                    radius: current ? 17 : 10
                    color: current ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: optText

                        anchors.centerIn: parent
                        text: opt.modelData[1]
                        color: opt.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.replyMethod = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.autoReply
        first: true
        label: "Auto text"
        subtext: "What gets sent. {name} becomes the name on the notification"
        value: ExtrasState.replyText
        onEditingFinished: v => ExtrasState.replyText = v
    }

    TextFieldRow {
        visible: ExtrasState.autoReply && ExtrasState.replyMethod === "telegram"
        label: "Telegram bot token"
        subtext: "From @BotFather. Your friend has to message the bot once so it can text them back"
        value: ExtrasState.replyToken
        onEditingFinished: v => ExtrasState.replyToken = v
    }

    TextFieldRow {
        visible: ExtrasState.autoReply && ExtrasState.replyMethod === "telegram"
        label: "Contact chat id"
        subtext: "The number of the chat to text. @userinfobot tells you yours. Your friend gets theirs the same way"
        value: ExtrasState.replyChat
        onEditingFinished: v => ExtrasState.replyChat = v
    }

    TextFieldRow {
        visible: ExtrasState.autoReply && ExtrasState.replyMethod !== "telegram"
        label: ExtrasState.replyMethod === "discord" ? "Discord webhook address" : "Webhook address"
        subtext: "Kept in your desktop-extras.json"
        value: ExtrasState.replyUrl
        onEditingFinished: v => ExtrasState.replyUrl = v
    }

    TextFieldRow {
        visible: ExtrasState.autoReply && ExtrasState.replyMethod === "webhook"
        label: "Webhook body"
        subtext: "JSON that gets posted. {text} is your auto text and {name} the name on the notification"
        value: ExtrasState.replyBody
        onEditingFinished: v => ExtrasState.replyBody = v
    }

    RowButton {
        visible: ExtrasState.autoReply
        last: true
        icon: "send"
        text: "Send a test text" + (ExtrasState.replyStatus ? "  ·  " + ExtrasState.replyStatus : "")
        onClicked: ExtrasState.replyRequest = JSON.stringify({test: true, id: Date.now()})
    }

    ExtrasReset {
        what: "text back"
        onConfirmed: {
            ExtrasState.autoReply = false;
            ExtrasState.replyOnlyCalls = false;
            ExtrasState.replyMethod = "telegram";
            ExtrasState.replyText = "Sorry, I can't pick up right now. I'll call you back soon.";
            ExtrasState.replyToken = "";
            ExtrasState.replyChat = "";
            ExtrasState.replyUrl = "";
            ExtrasState.replyBody = "{\"text\": \"{text}\"}";
            ExtrasState.replyRequest = "";
            ExtrasState.replyStatus = "";
        }
    }
    }
}
