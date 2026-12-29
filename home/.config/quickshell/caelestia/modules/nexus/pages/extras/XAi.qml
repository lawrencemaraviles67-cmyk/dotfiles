import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.services
import qs.modules.nexus.common

PageBase {
    id: page

    title: "AI chat"
    isSubPage: true

    ColumnLayout {
        id: root

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: page.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

    SectionHeader {
        text: "Chat"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.chatTab
        visible: true
        text: "Chat tab in the dashboard"
        subtext: "Talk to Gemini or a Llama model from the dashboard"
        checked: ExtrasState.chatTab
        onToggled: ExtrasState.chatTab = checked
    }

    Rectangle {
        visible: ExtrasState.chatTab
        Layout.fillWidth: true
        implicitHeight: 46 + flow_chatProvider.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Provider"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_chatProvider

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["gemini", "Gemini"], ["llama", "Llama"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.chatProvider === modelData[0]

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
                        onClicked: ExtrasState.chatProvider = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "Copyable messages"
        subtext: "Select any text in the chat, and a copy button appears next to every message"
        checked: ExtrasState.chatCopy
        onToggled: ExtrasState.chatCopy = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "Remember the chat"
        subtext: "Keeps your conversation in ~/.cache so it is still there after a restart"
        checked: ExtrasState.chatCache
        onToggled: ExtrasState.chatCache = checked
    }

    SliderRow {
        visible: ExtrasState.chatTab && ExtrasState.chatCache
        icon: "history"
        label: "Messages to remember"
        valueLabel: ExtrasState.chatCacheMax.toFixed(1)
        value: (ExtrasState.chatCacheMax - 10) / (200 - 10)
        onMoved: v => ExtrasState.chatCacheMax = 10 + v * (200 - 10)
    }

    ToggleRow {
        visible: true
        text: "Do not lose focus button"
        subtext: "A pin in the dashboard that keeps it open when your mouse leaves. Off: the button is hidden and the dashboard closes as usual"
        checked: ExtrasState.dashPinBtn
        onToggled: ExtrasState.dashPinBtn = checked
    }

    ToggleRow {
        visible: false
        text: "Dashboard pinned open"
        checked: ExtrasState.dashPin
        onToggled: ExtrasState.dashPin = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "File selector inside the dashboard"
        subtext: "The attach button browses files right in the Chat tab instead of opening a separate window"
        checked: ExtrasState.chatInlinePicker
        onToggled: ExtrasState.chatInlinePicker = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "Tell the AI which desktop I run"
        subtext: "It reads that you are on Hyprland (or your current desktop) so it stops guessing another window manager"
        checked: ExtrasState.chatDesktop
        onToggled: ExtrasState.chatDesktop = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "Tell the AI my hostname and username"
        subtext: "Reads your username and the computer's hostname and shares them with the AI"
        checked: ExtrasState.chatIdentity
        onToggled: ExtrasState.chatIdentity = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "AI memory"
        subtext: "When you press Clear, a short cache of that chat is kept and the AI still reads it in later chats"
        checked: ExtrasState.chatMemory
        onToggled: ExtrasState.chatMemory = checked
    }

    RowButton {
        visible: ExtrasState.chatTab && ExtrasState.chatMemory
        icon: "psychiatry"
        text: ExtrasState.chatMemoryText ? "Forget the AI's memory" : "The AI's memory is empty"
        onClicked: ExtrasState.chatMemoryText = ""
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "Let the AI read your specs"
        subtext: "Sends your distro, CPU, memory and graphics card to the provider with every chat, so answers fit your computer"
        checked: ExtrasState.chatSpecs
        onToggled: ExtrasState.chatSpecs = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab
        text: "Voice recognition"
        subtext: "A microphone button in the chat. Needs an API key"
        checked: ExtrasState.voiceOn
        onToggled: ExtrasState.voiceOn = checked
    }

    ToggleRow {
        visible: ExtrasState.chatTab && ExtrasState.voiceOn
        text: "Send when the voice stops"
        subtext: "Off: the words land in the message box so you can fix them first"
        checked: ExtrasState.voiceAutoSend
        onToggled: ExtrasState.voiceAutoSend = checked
    }

    TextFieldRow {
        visible: ExtrasState.chatTab
        first: true
        label: ExtrasState.chatProvider === "llama" ? "API key (Groq, Together, or empty for Ollama)" : "Gemini API key"
        subtext: "Kept in your desktop-extras.json. Chats go to the provider you picked"
        value: ExtrasState.chatKey
        onEditingFinished: v => ExtrasState.chatKey = v
    }

    TextFieldRow {
        visible: ExtrasState.chatTab
        label: "Model"
        subtext: ExtrasState.chatProvider === "llama" ? "Empty means llama-3.3-70b-versatile" : "Empty means gemini-3.5-flash-lite"
        value: ExtrasState.chatModel
        onEditingFinished: v => ExtrasState.chatModel = v
    }

    TextFieldRow {
        visible: ExtrasState.chatTab && ExtrasState.chatProvider === "llama"
        last: true
        label: "Llama server address"
        subtext: "Empty means Groq. Ollama: http://localhost:11434/v1/chat/completions"
        value: ExtrasState.chatUrl
        onEditingFinished: v => ExtrasState.chatUrl = v
    }

    TextFieldRow {
        visible: ExtrasState.chatTab && ExtrasState.voiceOn
        first: true
        label: "Voice recognition API key"
        subtext: "Required. Empty means the chat key above is used. Gemini keys use Gemini, Groq keys use Whisper"
        value: ExtrasState.voiceKey
        onEditingFinished: v => ExtrasState.voiceKey = v
    }

    TextFieldRow {
        visible: ExtrasState.chatTab && ExtrasState.voiceOn
        last: true
        label: "Voice model"
        subtext: "Empty means gemini-3.5-flash-lite, or whisper-large-v3-turbo on Groq"
        value: ExtrasState.voiceModel
        onEditingFinished: v => ExtrasState.voiceModel = v
    }

    ExtrasReset {
        what: "chat"
        onConfirmed: {
            ExtrasState.chatTab = false;
            ExtrasState.chatProvider = "gemini";
            ExtrasState.chatCopy = false;
            ExtrasState.chatCache = false;
            ExtrasState.chatCacheMax = 50;
            ExtrasState.dashPinBtn = true;
            ExtrasState.dashPin = false;
            ExtrasState.chatInlinePicker = true;
            ExtrasState.chatDesktop = true;
            ExtrasState.chatIdentity = false;
            ExtrasState.chatMemory = false;
            ExtrasState.chatMemoryText = "";
            ExtrasState.chatDraft = "";
            ExtrasState.chatImgs = "";
            ExtrasState.noteDraft = "";
            ExtrasState.alarmDraft = "";
            ExtrasState.chatSpecs = false;
            ExtrasState.voiceOn = false;
            ExtrasState.voiceAutoSend = false;
            ExtrasState.voiceKey = "";
            ExtrasState.voiceModel = "";
            ExtrasState.chatKey = "";
            ExtrasState.chatModel = "";
            ExtrasState.chatUrl = "";
        }
    }

    SectionHeader {
        text: "AI speak mode"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.speakOn
        visible: ExtrasState.chatTab
        text: "Speak mode"
        subtext: "A Speak button in the Chat tab. The chat hides, a shape follows the voices, you talk and the AI answers out loud. Needs an API key for voice recognition"
        checked: ExtrasState.speakOn
        onToggled: ExtrasState.speakOn = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn
        text: "The AI speaks its answers"
        subtext: "Off: it only listens and writes the answer in the chat"
        checked: ExtrasState.speakVoiceOn
        onToggled: ExtrasState.speakVoiceOn = checked
    }

    Rectangle {
        visible: ExtrasState.speakOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_speakEngine.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Voice engine"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_speakEngine

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["espeak", "espeak-ng (offline)"], ["fish", "Fish Audio (online)"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.speakEngine === modelData[0]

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
                        onClicked: ExtrasState.speakEngine = opt.modelData[0]
                    }
                }
            }
        }
    }

    SliderRow {
        visible: ExtrasState.speakOn && ExtrasState.speakEngine === 'espeak'
        icon: "speed"
        label: "espeak speed (words per minute)"
        valueLabel: ExtrasState.espeakSpeed.toFixed(1)
        value: (ExtrasState.espeakSpeed - 80) / (400 - 80)
        onMoved: v => ExtrasState.espeakSpeed = 80 + v * (400 - 80)
    }

    SliderRow {
        visible: ExtrasState.speakOn && ExtrasState.speakEngine === 'espeak'
        icon: "graphic_eq"
        label: "espeak pitch"
        valueLabel: ExtrasState.espeakPitch.toFixed(1)
        value: (ExtrasState.espeakPitch - 0) / (99 - 0)
        onMoved: v => ExtrasState.espeakPitch = 0 + v * (99 - 0)
    }

    ToggleRow {
        visible: ExtrasState.speakOn
        text: "Listen again after it speaks"
        subtext: "A hands-free conversation. Off: press the microphone each time"
        checked: ExtrasState.speakAutoListen
        onToggled: ExtrasState.speakAutoListen = checked
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "hourglass_bottom"
        label: "Send after this much silence"
        valueLabel: Math.round(ExtrasState.speakSilence) + " ms"
        value: (ExtrasState.speakSilence - 500) / (3500 - 500)
        onMoved: v => ExtrasState.speakSilence = 500 + v * (3500 - 500)
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "mic"
        label: "Microphone sensitivity"
        valueLabel: ExtrasState.speakMicSens.toFixed(2) + "x"
        value: (ExtrasState.speakMicSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.speakMicSens = 0.3 + v * (3 - 0.3)
    }

    ToggleRow {
        visible: ExtrasState.speakOn
        text: "Show the words under the shape"
        checked: ExtrasState.speakCaption
        onToggled: ExtrasState.speakCaption = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn
        text: "Change shape at random"
        subtext: "Morphs into another shape every few seconds and on every new reply"
        checked: ExtrasState.speakRandom
        onToggled: ExtrasState.speakRandom = checked
    }

    SliderRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        icon: "timer"
        label: "Change shape every (seconds)"
        valueLabel: ExtrasState.speakEvery.toFixed(1)
        value: (ExtrasState.speakEvery - 2) / (30 - 2)
        onMoved: v => ExtrasState.speakEvery = 2 + v * (30 - 2)
    }

    Rectangle {
        visible: ExtrasState.speakOn && !ExtrasState.speakRandom
        Layout.fillWidth: true
        implicitHeight: 46 + flow_speakFixed.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Shape when it is not random"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_speakFixed

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["circle", "Circle"], ["cookie", "Cookie"], ["flower", "Flower"], ["clover", "Clover"], ["burst", "Burst"], ["gem", "Gem"], ["pill", "Pill"], ["blob", "Blob"], ["sunny", "Sunny"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.speakFixed === modelData[0]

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
                        onClicked: ExtrasState.speakFixed = opt.modelData[0]
                    }
                }
            }
        }
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the circle shape"
        checked: ExtrasState.speakShape_circle
        onToggled: ExtrasState.speakShape_circle = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the cookie shape"
        checked: ExtrasState.speakShape_cookie
        onToggled: ExtrasState.speakShape_cookie = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the flower shape"
        checked: ExtrasState.speakShape_flower
        onToggled: ExtrasState.speakShape_flower = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the clover shape"
        checked: ExtrasState.speakShape_clover
        onToggled: ExtrasState.speakShape_clover = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the burst shape"
        checked: ExtrasState.speakShape_burst
        onToggled: ExtrasState.speakShape_burst = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the gem shape"
        checked: ExtrasState.speakShape_gem
        onToggled: ExtrasState.speakShape_gem = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the pill shape"
        checked: ExtrasState.speakShape_pill
        onToggled: ExtrasState.speakShape_pill = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the blob shape"
        checked: ExtrasState.speakShape_blob
        onToggled: ExtrasState.speakShape_blob = checked
    }

    ToggleRow {
        visible: ExtrasState.speakOn && ExtrasState.speakRandom
        text: "Use the sunny shape"
        checked: ExtrasState.speakShape_sunny
        onToggled: ExtrasState.speakShape_sunny = checked
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "photo_size_select_large"
        label: "Shape size"
        valueLabel: Math.round(ExtrasState.speakSize * 100) + "%"
        value: (ExtrasState.speakSize - 0.4) / (1 - 0.4)
        onMoved: v => ExtrasState.speakSize = 0.4 + v * (1 - 0.4)
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "layers"
        label: "Layers"
        valueLabel: ExtrasState.speakLayers.toFixed(1)
        value: (ExtrasState.speakLayers - 1) / (4 - 1)
        onMoved: v => ExtrasState.speakLayers = 1 + v * (4 - 1)
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "waves"
        label: "Bumpiness"
        valueLabel: ExtrasState.speakDepth.toFixed(2) + "x"
        value: (ExtrasState.speakDepth - 0.2) / (2 - 0.2)
        onMoved: v => ExtrasState.speakDepth = 0.2 + v * (2 - 0.2)
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "graphic_eq"
        label: "How much it moves with the voice"
        valueLabel: ExtrasState.speakReact.toFixed(2) + "x"
        value: (ExtrasState.speakReact - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.speakReact = 0.3 + v * (3 - 0.3)
    }

    SliderRow {
        visible: ExtrasState.speakOn
        icon: "autorenew"
        label: "Spin speed"
        valueLabel: ExtrasState.speakSpin.toFixed(2) + "x"
        value: (ExtrasState.speakSpin - 0) / (3 - 0)
        onMoved: v => ExtrasState.speakSpin = 0 + v * (3 - 0)
    }

    ToggleRow {
        visible: ExtrasState.speakOn
        text: "Glow"
        checked: ExtrasState.speakGlow
        onToggled: ExtrasState.speakGlow = checked
    }

    Rectangle {
        visible: ExtrasState.speakOn
        Layout.fillWidth: true
        implicitHeight: 46 + flow_speakColor.implicitHeight + 16
        radius: 6
        color: Colours.tPalette.m3surfaceContainer

        Text {
            x: 20
            y: 14
            text: "Colours"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // wraps onto more lines when the choices do not fit
        Flow {
            id: flow_speakColor

            x: 20
            y: 46
            width: parent.width - 40
            spacing: 6

            Repeater {
                model: [["primary", "Primary"], ["secondary", "Secondary"], ["tertiary", "Tertiary"], ["mix", "Mix of all"]]

                Rectangle {
                    id: opt

                    required property var modelData
                    readonly property bool current: ExtrasState.speakColor === modelData[0]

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
                        onClicked: ExtrasState.speakColor = opt.modelData[0]
                    }
                }
            }
        }
    }

    TextFieldRow {
        visible: ExtrasState.speakOn && ExtrasState.speakEngine === 'fish'
        first: true
        label: "Fish Audio API key"
        subtext: "Only for the Fish Audio voice. Get one at fish.audio"
        value: ExtrasState.fishKey
        onEditingFinished: v => ExtrasState.fishKey = v
    }

    TextFieldRow {
        visible: ExtrasState.speakOn && ExtrasState.speakEngine === 'fish'
        label: "Fish Audio voice id"
        subtext: "The reference_id of a voice from fish.audio. Empty means the default voice"
        value: ExtrasState.fishVoice
        onEditingFinished: v => ExtrasState.fishVoice = v
    }

    TextFieldRow {
        visible: ExtrasState.speakOn && ExtrasState.speakEngine === 'fish'
        label: "Fish Audio model"
        subtext: "s1 is the default"
        value: ExtrasState.fishModel
        onEditingFinished: v => ExtrasState.fishModel = v
    }

    TextFieldRow {
        visible: ExtrasState.speakOn && ExtrasState.speakEngine === 'espeak'
        first: true
        label: "espeak-ng voice"
        subtext: "en, en-us, en-gb, fil, es, ja ... run espeak-ng --voices to see them all"
        value: ExtrasState.espeakVoice
        onEditingFinished: v => ExtrasState.espeakVoice = v
    }

    TextFieldRow {
        visible: ExtrasState.speakOn
        last: true
        label: "How the AI should talk"
        subtext: "Added to every message in speak mode. Change it to give the AI a voice or a personality"
        value: ExtrasState.speakPrompt
        onEditingFinished: v => ExtrasState.speakPrompt = v
    }

    ExtrasReset {
        what: "ai speak mode"
        onConfirmed: {
            ExtrasState.speakOn = false;
            ExtrasState.speakVoiceOn = true;
            ExtrasState.speakEngine = "espeak";
            ExtrasState.espeakSpeed = 170;
            ExtrasState.espeakPitch = 50;
            ExtrasState.espeakVoice = "en";
            ExtrasState.fishKey = "";
            ExtrasState.fishVoice = "";
            ExtrasState.fishModel = "s1";
            ExtrasState.speakPrompt = "Reply the way you would say it out loud: short, plain sentences, no markdown, no lists, no emoji.";
            ExtrasState.speakAutoListen = true;
            ExtrasState.speakSilence = 1200;
            ExtrasState.speakMicSens = 1;
            ExtrasState.speakCaption = true;
            ExtrasState.speakRandom = true;
            ExtrasState.speakEvery = 6;
            ExtrasState.speakFixed = "flower";
            ExtrasState.speakShape_circle = true;
            ExtrasState.speakShape_cookie = true;
            ExtrasState.speakShape_flower = true;
            ExtrasState.speakShape_clover = true;
            ExtrasState.speakShape_burst = true;
            ExtrasState.speakShape_gem = true;
            ExtrasState.speakShape_pill = true;
            ExtrasState.speakShape_blob = true;
            ExtrasState.speakShape_sunny = true;
            ExtrasState.speakSize = 0.9;
            ExtrasState.speakLayers = 2;
            ExtrasState.speakDepth = 1;
            ExtrasState.speakReact = 1;
            ExtrasState.speakSpin = 0.5;
            ExtrasState.speakGlow = true;
            ExtrasState.speakColor = "primary";
        }
    }

    SectionHeader {
        text: "Voice typing"
    }

    ToggleRow {
        first: true
        last: !ExtrasState.vtOn
        visible: true
        text: "Voice typing"
        subtext: "Whatever you say is typed into the window you are using (needs wtype, or ydotool). It uses the speech recognition from the AI chat settings, so it needs an API key there. Say stop listening to switch it off"
        checked: ExtrasState.vtOn
        onToggled: ExtrasState.vtOn = checked
    }

    TextFieldRow {
        label: "Keybind to switch voice typing on and off"
        subtext: "For example SUPER + SHIFT + V. It is added in the Keybinds tab as a shell shortcut (qs -c caelestia ipc call voicetype toggle) and Hyprland reloads. Empty removes it. Works even when voice typing is off"
        value: ExtrasState.vtKey
        onEditingFinished: v => ExtrasState.vtKey = v
    }

    TextFieldRow {
        visible: ExtrasState.vtOn
        label: "Wake word (optional)"
        subtext: "Empty types everything you say. With a word, for example computer, only sentences that start with it are typed, without the word"
        value: ExtrasState.vtWake
        onEditingFinished: v => ExtrasState.vtWake = v
    }

    TextFieldRow {
        visible: ExtrasState.vtOn
        label: "Language (optional)"
        subtext: "A language code such as en, fil, es or ja. Empty lets the recogniser decide"
        value: ExtrasState.vtLang
        onEditingFinished: v => ExtrasState.vtLang = v
    }

    ToggleRow {
        visible: ExtrasState.vtOn
        text: "Spoken commands"
        subtext: "Say new line, enter, tab, escape, backspace, delete that (removes the last sentence) or stop listening"
        checked: ExtrasState.vtCmds
        onToggled: ExtrasState.vtCmds = checked
    }

    ToggleRow {
        visible: ExtrasState.vtOn
        text: "Spoken punctuation"
        subtext: "Say comma, period, question mark, exclamation mark, colon and so on to type them"
        checked: ExtrasState.vtPunct
        onToggled: ExtrasState.vtPunct = checked
    }

    ToggleRow {
        visible: ExtrasState.vtOn
        text: "Add a space after each sentence"
        checked: ExtrasState.vtSpace
        onToggled: ExtrasState.vtSpace = checked
    }

    ToggleRow {
        visible: ExtrasState.vtOn
        text: "Show what it heard"
        subtext: "A small notification with the words, which helps to find out why something was not typed"
        checked: ExtrasState.vtNotify
        onToggled: ExtrasState.vtNotify = checked
    }

    SliderRow {
        visible: ExtrasState.vtOn
        icon: "hourglass_bottom"
        label: "Type after this much silence"
        valueLabel: Math.round(ExtrasState.vtSilence) + " ms"
        value: (ExtrasState.vtSilence - 400) / (3000 - 400)
        onMoved: v => ExtrasState.vtSilence = 400 + v * (3000 - 400)
    }

    SliderRow {
        visible: ExtrasState.vtOn
        icon: "mic"
        label: "Microphone sensitivity"
        valueLabel: ExtrasState.vtSens.toFixed(2) + "x"
        value: (ExtrasState.vtSens - 0.3) / (3 - 0.3)
        onMoved: v => ExtrasState.vtSens = 0.3 + v * (3 - 0.3)
    }

    ToggleRow {
        visible: ExtrasState.vtOn
        text: "Read it back with Kokoro"
        subtext: "After typing, Kokoro says the sentence out loud so you can check it. Needs Kokoro installed or a Kokoro server"
        checked: ExtrasState.vtKokoro
        onToggled: ExtrasState.vtKokoro = checked
    }

    TextFieldRow {
        visible: ExtrasState.vtOn && ExtrasState.vtKokoro
        first: true
        label: "Kokoro voice"
        subtext: "af_heart, af_bella, am_adam, bf_emma ... as named by Kokoro"
        value: ExtrasState.vtVoice
        onEditingFinished: v => ExtrasState.vtVoice = v
    }

    TextFieldRow {
        visible: ExtrasState.vtOn && ExtrasState.vtKokoro
        label: "Kokoro server address (optional)"
        subtext: "For a server with the OpenAI speech API, for example Kokoro-FastAPI: http://localhost:8880/v1/audio/speech. Empty uses the command below"
        value: ExtrasState.vtKokoroUrl
        onEditingFinished: v => ExtrasState.vtKokoroUrl = v
    }

    TextFieldRow {
        visible: ExtrasState.vtOn && ExtrasState.vtKokoro
        last: true
        label: "Kokoro command"
        subtext: "Run through sh. $F is a text file with the sentence, $TEXT the sentence, $VOICE the voice. Empty: kokoro-tts $F --stream --voice $VOICE"
        value: ExtrasState.vtKokoroCmd
        onEditingFinished: v => ExtrasState.vtKokoroCmd = v
    }

    ExtrasReset {
        what: "voice typing"
        onConfirmed: {
            ExtrasState.vtOn = false;
            ExtrasState.vtKey = "";
            ExtrasState.vtWake = "";
            ExtrasState.vtLang = "";
            ExtrasState.vtCmds = true;
            ExtrasState.vtPunct = true;
            ExtrasState.vtSpace = true;
            ExtrasState.vtNotify = false;
            ExtrasState.vtSilence = 900;
            ExtrasState.vtSens = 1;
            ExtrasState.vtKokoro = false;
            ExtrasState.vtVoice = "af_heart";
            ExtrasState.vtKokoroUrl = "";
            ExtrasState.vtKokoroCmd = "";
        }
    }
    }
}
