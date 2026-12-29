pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.filedialog
import qs.services

// Chat with Gemini or a Llama model. Set the key in Settings > Panels > AI chat.
Item {
    id: root

    property bool isCurrent: false

    readonly property bool gemini: ExtrasState.chatProvider !== "llama"
    readonly property string model: ExtrasState.chatModel || (gemini ? "gemini-3.5-flash-lite" : "llama-3.3-70b-versatile")
    readonly property string url: gemini ? "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent" : (ExtrasState.chatUrl || "https://api.groq.com/openai/v1/chat/completions")
    readonly property bool local: !gemini && /^https?:\/\/(localhost|127\.0\.0\.1)/.test(url)
    readonly property bool ready: ExtrasState.chatKey.length > 0 || local
    property bool busy: false
    property bool speakActive: false

    signal heard(string text, string err)
    signal replied(string text, bool failed)

    function sendSpoken(t: string): void {
        input.text = t;
        submit();
    }

    implicitWidth: 840
    implicitHeight: 470

    Binding {
        target: ExtrasState
        property: "chatOpen"
        value: root.isCurrent
        when: root.isCurrent
    }

    Component.onDestruction: {
        ExtrasState.chatDraft = input.text;
        ExtrasState.chatOpen = false;
    }
    onIsCurrentChanged: {
        if (!isCurrent)
            ExtrasState.chatOpen = false;
        else
            Qt.callLater(() => input.forceActiveFocus());
    }

    ListModel {
        id: msgs
    }

    // chat history kept in ~/.cache so it survives a restart
    readonly property string cacheFile: Quickshell.env("HOME") + "/.cache/caelestia/desktop-extras-chat.json"

    function restore(text: string): void {
        if (msgs.count > 0)
            return;
        try {
            for (const m of JSON.parse(text))
                if ((m.role === "user" || m.role === "assistant") && typeof m.content === "string")
                    msgs.append({role: m.role, content: m.content});
        } catch (e) {}
    }

    function persist(): void {
        saver.restart();
    }

    FileView {
        path: ExtrasState.chatCache ? root.cacheFile : ""
        onLoaded: root.restore(text())
    }

    Timer {
        id: saver

        interval: 400
        onTriggered: {
            if (writer.running) {
                restart();
                return;
            }
            if (!ExtrasState.chatCache) {
                writer.command = ["rm", "-f", root.cacheFile];
            } else {
                const out = [];
                for (let i = 0; i < msgs.count; i++) {
                    const m = msgs.get(i);
                    if (m.content !== "...")
                        out.push({role: m.role, content: m.content});
                }
                writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1"', "sh", root.cacheFile, JSON.stringify(out.slice(-Math.round(ExtrasState.chatCacheMax)))];
            }
            writer.running = true;
        }
    }

    Process {
        id: writer
    }

    // the message you are typing is kept when the dashboard closes
    Timer {
        id: draftT

        interval: 300
        onTriggered: ExtrasState.chatDraft = input.text
    }

    // ----- memory: what was said before you pressed Clear
    function remember(): void {
        if (!ExtrasState.chatMemory || msgs.count === 0)
            return;
        let lines = [];
        const from = Math.max(0, msgs.count - 14);
        for (let i = from; i < msgs.count; i++) {
            const m = msgs.get(i);
            const txt = String(m.content ?? "").replace(/\s+/g, " ").trim();
            if (txt)
                lines.push((m.role === "user" ? "User: " : "You: ") + txt.slice(0, 320));
        }
        if (!lines.length)
            return;
        let all = (ExtrasState.chatMemoryText ? ExtrasState.chatMemoryText + "\n--\n" : "") + lines.join("\n");
        if (all.length > 7000)
            all = all.slice(all.length - 7000);
        ExtrasState.chatMemoryText = all;
    }

    // ----- which desktop, host and user this is
    property string hostName: ""
    property string wmName: ""

    Process {
        id: envProc

        running: true
        command: ["sh", "-c", "hostname 2>/dev/null; if [ -n \"$HYPRLAND_INSTANCE_SIGNATURE\" ]; then hyprctl version 2>/dev/null | head -1; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                root.hostName = (l[0] ?? "").trim();
                root.wmName = (l[1] ?? "").trim();
            }
        }
    }

    readonly property string desktopText: {
        const sig = Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE");
        const de = Quickshell.env("XDG_CURRENT_DESKTOP") || Quickshell.env("DESKTOP_SESSION") || "";
        const type = Quickshell.env("XDG_SESSION_TYPE") || "wayland";
        let s;
        if (sig)
            s = "The user runs Hyprland (a Wayland compositor and window manager)" + (wmName ? ", " + wmName.replace(/\s+/g, " ") : "") + ", with the Caelestia shell on Quickshell. It is Hyprland. It is NOT Wayfire, Sway or i3, so give Hyprland answers (hyprctl, hyprland.conf or its Lua config).";
        else
            s = "The user's desktop is " + (de || "unknown") + " on " + type + ".";
        return s;
    }

    Connections {
        function onChatCacheChanged(): void {
            root.persist();
        }

        target: ExtrasState
    }

    // ----- attached pictures, the computer's specs and voice typing
    property var images: []
    property string specs: ""
    property bool recording: false
    property bool transcribing: false
    property string note: ""
    readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string bodyPath: runDir + "/caelestia-chat-body.json"
    readonly property string aboutScript: decodeURIComponent(Qt.resolvedUrl("../nexus/pages/about-laptop.sh").toString().replace("file://", ""))
    readonly property string voiceKey: ExtrasState.voiceKey || ExtrasState.chatKey
    property string pendingBody: ""

    property var lastPaths: []

    // the attached pictures survive the dashboard closing: their file paths are kept
    onImagesChanged: ExtrasState.chatImgs = images.map(i => i.path ?? "").filter(p => p).join("\n")

    function addFiles(paths: string): void {
        if (!paths.trim())
            return;
        lastPaths = paths.split("\n").map(p => p.trim().replace("file://", "")).filter(p => p);
        reader.environment = ({FILES: paths});
        reader.running = true;
    }

    function loadSpecs(): void {
        if (ExtrasState.chatSpecs && !specs && !specProc.running)
            specProc.running = true;
    }

    Component.onCompleted: {
        loadSpecs();
        if (ExtrasState.chatImgs && images.length === 0)
            addFiles(ExtrasState.chatImgs);
    }

    Connections {
        function onChatSpecsChanged(): void {
            root.loadSpecs();
        }

        target: ExtrasState
    }

    Process {
        id: specProc

        command: ["bash", root.aboutScript]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const l of text.split("\n")) {
                    const p = l.split("\t");
                    if (p.length >= 3)
                        out.push(p[1] + ": " + p[2]);
                }
                if (out.length)
                    root.specs = "The user is chatting with you from their own Linux desktop. Their computer:\n" + out.join("\n") + "\nUse this when it helps answer (for example distro-specific commands), but do not repeat it back unless asked.";
            }
        }
    }

    // pick pictures with whatever file dialog is installed
    Process {
        id: picker

        command: ["sh", "-c", 'if command -v zenity >/dev/null; then zenity --file-selection --multiple --separator="\n" --title="Attach pictures" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.gif" 2>/dev/null; elif command -v kdialog >/dev/null; then kdialog --multiple --separate-output --getopenfilename "$HOME" "image/*" 2>/dev/null; else echo "NODIALOG"; fi']
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.indexOf("NODIALOG") >= 0)
                    root.note = "Install zenity or kdialog to pick pictures, or drop them on the chat.";
                else
                    root.addFiles(text);
            }
        }
    }

    // Caelestia's own file selector
    FileDialog {
        id: fileDlg

        title: "Attach a picture"
        filterLabel: "Pictures"
        filters: ["png", "jpg", "jpeg", "webp", "gif", "PNG", "JPG", "JPEG"]
        onAccepted: path => root.addFiles(path)
    }

    // turns paths into mime|name|base64 lines
    Process {
        id: reader

        command: ["sh", "-c", 'printf "%s\n" "$FILES" | while IFS= read -r p; do p=${p#file://}; [ -f "$p" ] || continue; [ "$(stat -c%s "$p")" -lt 10000000 ] || { echo "BIG|$(basename "$p")|"; continue; }; m=$(file -b --mime-type "$p"); case "$m" in image/*) printf "%s|%s|%s\n" "$m" "$(basename "$p")" "$(base64 -w0 "$p")";; esac; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const list = root.images.slice();
                for (const l of text.split("\n")) {
                    const a = l.indexOf("|"), b = l.indexOf("|", a + 1);
                    if (a < 0 || b < 0)
                        continue;
                    const mime = l.slice(0, a), name = l.slice(a + 1, b), data = l.slice(b + 1);
                    if (mime === "BIG")
                        root.note = name + " is over 10 MB, so it was skipped.";
                    else if (data && list.length < 6)
                        list.push({mime: mime, name: name, b64: data, path: root.lastPaths.find(p => p.endsWith("/" + name)) ?? ""});
                }
                root.images = list;
            }
        }
    }

    function startVoice(): void {
        if (!voiceKey && !local) {
            note = "Voice typing needs an API key. Add one in Settings > Wallpaper & style > Chat.";
            return;
        }
        note = "";
        recording = true;
        rec.running = true;
    }

    function stopVoice(): void {
        if (!recording)
            return;
        recording = false;
        transcribing = true;
        rec.signal(2);
    }

    Process {
        id: rec

        command: ["sh", "-c", 'F="$XDG_RUNTIME_DIR/caelestia-chat-voice.wav"; [ -n "$XDG_RUNTIME_DIR" ] || F=/tmp/caelestia-chat-voice.wav; rm -f "$F"; if command -v pw-record >/dev/null; then exec pw-record --rate 16000 --channels 1 "$F"; else exec ffmpeg -loglevel error -y -f pulse -i default -ar 16000 -ac 1 "$F"; fi']
        onRunningChanged: {
            if (!running && root.transcribing)
                root.transcribe();
        }
    }

    function transcribe(): void {
        const vm = ExtrasState.voiceModel;
        let u, model;
        if (gemini) {
            model = vm || "gemini-3.5-flash-lite";
            u = "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent";
        } else {
            model = vm || (/groq/.test(url) ? "whisper-large-v3-turbo" : "whisper-1");
            u = url.replace("/chat/completions", "/audio/transcriptions");
        }
        stt.environment = ({URL: u, KEY: voiceKey, MODEL: model, GEM: gemini ? "1" : "", RUN: runDir});
        stt.running = true;
    }

    Process {
        id: stt

        command: ["sh", "-c", 'F="$RUN/caelestia-chat-voice.wav"; [ -f "$F" ] || F=/tmp/caelestia-chat-voice.wav; if [ ! -s "$F" ]; then echo "{\\"error\\":{\\"message\\":\\"No sound was recorded. Check your microphone.\\"}}"; exit 0; fi; if [ -n "$GEM" ]; then printf \'{"contents":[{"parts":[{"text":"Transcribe this audio. Reply with only the words that were spoken, nothing else."},{"inline_data":{"mime_type":"audio/wav","data":"%s"}}]}]}\' "$(base64 -w0 "$F")" > "$F.json"; curl -sS --max-time 90 -X POST "$URL" -H "Content-Type: application/json" -H "x-goog-api-key: $KEY" -d @"$F.json"; else curl -sS --max-time 90 "$URL" -H "Authorization: Bearer ${KEY:-none}" -F file=@"$F" --form-string model="$MODEL" --form-string response_format=json; fi; rm -f "$F" "$F.json"']
        stdout: StdioCollector {
            onStreamFinished: {
                root.transcribing = false;
                let out = "";
                try {
                    const j = JSON.parse(text);
                    if (j.error)
                        root.note = "Voice: " + (j.error.message || JSON.stringify(j.error));
                    else
                        out = (j.text ?? (j.candidates?.[0]?.content?.parts ?? []).map(p => p.text ?? "").join("")).trim();
                } catch (e) {
                    root.note = "Voice: " + (text.trim().slice(0, 200) || "no answer came back.");
                }
                if (root.speakActive) {
                    root.heard(out, out ? "" : root.note);
                    return;
                }
                if (out) {
                    input.text = (input.text ? input.text + " " : "") + out;
                    if (ExtrasState.voiceAutoSend)
                        root.submit();
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() && root.transcribing) {
                    root.transcribing = false;
                    root.note = "Voice: " + text.trim().slice(0, 200);
                }
            }
        }
    }

    // the request is written to a file, because pictures make it too big to pass around any other way
    FileView {
        id: bodyFile

        path: root.bodyPath
        printErrors: false
        onSaved: req.running = true
    }

    function submit(): void {
        const t = input.text.trim();
        if (!t || busy)
            return;
        input.text = "";
        msgs.append({role: "user", content: t + (images.length ? "\n[" + images.length + " picture" + (images.length > 1 ? "s" : "") + " attached]" : "")});
        persist();
        if (!ready) {
            msgs.append({role: "assistant", content: "Add an API key first: Settings > Wallpaper & style > Chat."});
            if (speakActive)
                replied("Add an API key first: Settings > Wallpaper & style > Chat.", true);
            return;
        }
        const hist = [];
        for (let i = Math.max(0, msgs.count - 20); i < msgs.count; i++)
            hist.push({role: msgs.get(i).role, content: msgs.get(i).content});
        // the last message is the one just sent: swap the display text back for the plain text and add the pictures
        const pics = images;
        images = [];
        busy = true;
        msgs.append({role: "assistant", content: "..."});
        const idText = ExtrasState.chatIdentity ? "The user's username is " + Quickshell.env("USER") + " and the computer's hostname is " + (hostName || "unknown") + "." : "";
        const memText = ExtrasState.chatMemory && ExtrasState.chatMemoryText ? "Memory of earlier chats with this user (they cleared the chat, but you still remember this):\n" + ExtrasState.chatMemoryText : "";
        const sysText = [ExtrasState.chatDesktop ? desktopText : "", idText, ExtrasState.chatSpecs && specs ? specs : "", memText, speakActive ? ExtrasState.speakPrompt : ""].filter(x => x).join("\n\n");
        let body, auth;
        if (gemini) {
            const contents = hist.map(m => ({role: m.role === "user" ? "user" : "model", parts: [{text: m.content}]}));
            contents[contents.length - 1] = {role: "user", parts: [{text: t}].concat(pics.map(p => ({inline_data: {mime_type: p.mime, data: p.b64}})))};
            body = {contents: contents};
            if (sysText)
                body.system_instruction = {parts: [{text: sysText}]};
            auth = "x-goog-api-key: " + ExtrasState.chatKey;
        } else {
            const messages = hist.slice();
            messages[messages.length - 1] = pics.length ? {role: "user", content: [{type: "text", text: t}].concat(pics.map(p => ({type: "image_url", image_url: {url: "data:" + p.mime + ";base64," + p.b64}})))} : {role: "user", content: t};
            if (sysText)
                messages.unshift({role: "system", content: sysText});
            body = {model: model, messages: messages};
            auth = "Authorization: Bearer " + (ExtrasState.chatKey || "none");
        }
        // the key goes through the environment so it never shows up in a process list
        req.environment = ({URL: url, AUTH: auth, F: bodyPath});
        bodyFile.setText(JSON.stringify(body));
    }

    function reply(text: string): void {
        busy = false;
        let out = "";
        try {
            const j = JSON.parse(text);
            if (j.error)
                out = "Error: " + (j.error.message || JSON.stringify(j.error));
            else if (gemini)
                out = (j.candidates?.[0]?.content?.parts ?? []).map(p => p.text ?? "").join("");
            else
                out = j.choices?.[0]?.message?.content ?? "";
            if (!out)
                out = "No answer came back.";
        } catch (e) {
            out = text.trim() ? "Error: " + text.trim().slice(0, 300) : "No answer came back. Check your connection.";
        }
        msgs.set(msgs.count - 1, {role: "assistant", content: out});
        persist();
        if (speakActive)
            replied(out, /^(Error|No answer came back)/.test(out));
    }

    Process {
        id: req

        command: ["sh", "-c", 'curl -sS --max-time 90 -X POST "$URL" -H "Content-Type: application/json" -H "$AUTH" -d @"$F"; rm -f "$F"']
        stdout: StdioCollector {
            onStreamFinished: root.reply(text)
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() && root.busy)
                    root.reply(text);
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large

            MaterialIcon {
                text: "smart_toy"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.large
            }

            StyledText {
                Layout.fillWidth: true
                text: (root.gemini ? "Gemini" : "Llama") + "  ·  " + root.model + (root.ready ? "" : "  ·  no API key yet")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.medium
            }

            StyledRect {
                visible: ExtrasState.speakOn
                implicitWidth: speakRow.implicitWidth + 24
                implicitHeight: 32
                radius: Tokens.rounding.full
                color: Colours.palette.m3primaryContainer

                Row {
                    id: speakRow

                    anchors.centerIn: parent
                    spacing: 6

                    MaterialIcon {
                        text: "graphic_eq"
                        color: Colours.palette.m3onPrimaryContainer
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        text: "Speak"
                        color: Colours.palette.m3onPrimaryContainer
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: speakMode.start()
                }
            }

            StyledRect {
                implicitWidth: clearRow.implicitWidth + 24
                implicitHeight: 32
                radius: Tokens.rounding.full
                color: Colours.tPalette.m3surfaceContainer

                Row {
                    id: clearRow

                    anchors.centerIn: parent
                    spacing: 6

                    MaterialIcon {
                        text: "delete"
                        color: Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        text: "Clear"
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.remember();
                        msgs.clear();
                        root.busy = false;
                        root.persist();
                    }
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.rounding.large
            color: Colours.tPalette.m3surfaceContainer

            ListView {
                id: list

                anchors.fill: parent
                anchors.margins: 10
                clip: true
                spacing: 8
                model: msgs
                onCountChanged: Qt.callLater(() => positionViewAtEnd())

                delegate: Item {
                    id: row

                    required property string role
                    required property string content
                    readonly property bool mine: role === "user"

                    width: list.width
                    height: bubble.height

                    property bool copied: false

                    Timer {
                        id: copiedTimer

                        interval: 1400
                        onTriggered: row.copied = false
                    }

                    // copy the whole message
                    MaterialIcon {
                        visible: ExtrasState.chatCopy && row.content !== "..."
                        x: row.mine ? bubble.x - width - 8 : bubble.x + bubble.width + 8
                        y: 8
                        text: row.copied ? "check" : "content_copy"
                        fontStyle: Tokens.font.icon.size(17).build()
                        color: row.copied ? Colours.palette.m3primary : Colours.palette.m3outline

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy", "sh", row.content]);
                                row.copied = true;
                                copiedTimer.restart();
                            }
                        }
                    }

                    StyledRect {
                        id: bubble

                        readonly property var body: ExtrasState.chatCopy ? edit : txt

                        x: row.mine ? row.width - width : 0
                        width: Math.min(row.width * 0.82, body.contentWidth + 28)
                        height: body.contentHeight + 22
                        radius: Tokens.rounding.large
                        color: row.mine ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainerHigh

                        TextEdit {
                            id: edit

                            x: 14
                            y: 11
                            width: row.width * 0.82 - 28
                            visible: ExtrasState.chatCopy
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            textFormat: row.mine ? TextEdit.PlainText : TextEdit.MarkdownText
                            text: row.content
                            color: txt.color
                            font: txt.font
                            selectionColor: Colours.palette.m3primary
                            selectedTextColor: Colours.palette.m3onPrimary
                            onLinkActivated: link => Qt.openUrlExternally(link)
                        }

                        StyledText {
                            id: txt

                            visible: !ExtrasState.chatCopy
                            x: 14
                            y: 11
                            width: row.width * 0.82 - 28
                            wrapMode: Text.Wrap
                            textFormat: row.mine ? Text.PlainText : Text.MarkdownText
                            text: row.content
                            color: row.mine ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                            onLinkActivated: link => Qt.openUrlExternally(link)
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: msgs.count === 0
                    text: root.ready ? "Ask anything" : "Add your API key in Settings > Wallpaper & style > Chat"
                    color: Colours.palette.m3outline
                }
            }
        }

        StyledText {
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.fillWidth: true
            visible: root.note !== "" || root.recording || root.transcribing
            text: root.recording ? "Listening... press the microphone again to stop" : root.transcribing ? "Turning your voice into text..." : root.note
            color: root.note !== "" && !root.recording && !root.transcribing ? Colours.palette.m3error : Colours.palette.m3primary
            wrapMode: Text.WordWrap
            font: Tokens.font.body.small
        }

        Row {
            Layout.leftMargin: Tokens.padding.large
            spacing: 8
            visible: root.images.length > 0

            Repeater {
                model: root.images

                Item {
                    id: chip

                    required property var modelData
                    required property int index

                    width: 64
                    height: 64

                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        source: "data:" + chip.modelData.mime + ";base64," + chip.modelData.b64
                        sourceSize.width: 128
                        sourceSize.height: 128
                        layer.enabled: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: 10
                        border.width: 1
                        border.color: Colours.palette.m3outlineVariant
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        width: 20
                        height: 20
                        radius: 10
                        color: Colours.palette.m3errorContainer

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: "close"
                            color: Colours.palette.m3onErrorContainer
                            fontStyle: Tokens.font.icon.size(14).build()
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.images = root.images.filter((_, i) => i !== chip.index)
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.large
            Layout.rightMargin: Tokens.padding.large
            Layout.bottomMargin: Tokens.padding.large
            spacing: Tokens.spacing.medium

            StyledRect {
                implicitWidth: 44
                implicitHeight: 44
                radius: Tokens.rounding.full
                color: Colours.palette.m3secondaryContainer

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "attach_file"
                    color: Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.note = "";
                        if (ExtrasState.chatInlinePicker)
                            inlinePick.shown = true;
                        else
                            fileDlg.open();
                    }
                }
            }

            StyledTextField {
                id: input

                Component.onCompleted: text = ExtrasState.chatDraft
                onTextChanged: draftT.restart()
                Layout.fillWidth: true
                placeholderText: root.busy ? "Waiting for an answer..." : "Message"
                onAccepted: root.submit()
            }

            StyledRect {
                visible: ExtrasState.voiceOn
                implicitWidth: 44
                implicitHeight: 44
                radius: Tokens.rounding.full
                color: root.recording ? Colours.palette.m3error : Colours.palette.m3secondaryContainer

                MaterialIcon {
                    anchors.centerIn: parent
                    text: root.recording ? "stop" : "mic"
                    color: root.recording ? Colours.palette.m3onError : Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.medium
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.transcribing
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.recording ? root.stopVoice() : root.startVoice()
                }
            }

            StyledRect {
                implicitWidth: 44
                implicitHeight: 44
                radius: Tokens.rounding.full
                color: root.busy ? Colours.palette.m3surfaceVariant : Colours.palette.m3primary

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "send"
                    color: Colours.palette.m3onPrimary
                    fontStyle: Tokens.font.icon.medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.submit()
                }
            }
        }
    }

    DropArea {
        anchors.fill: parent
        onDropped: drop => {
            if (drop.hasUrls)
                root.addFiles(drop.urls.map(u => decodeURIComponent(u.toString())).join("\n"));
        }
    }

    // file selector that lives inside the dashboard
    Rectangle {
        id: inlinePick

        property bool shown: false
        property url folder: "file://" + Quickshell.env("HOME")

        anchors.fill: parent
        z: 50
        visible: opacity > 0.01
        opacity: shown ? 1 : 0
        radius: 20
        color: Colours.palette.m3surfaceContainerHigh

        Behavior on opacity {
            NumberAnimation { duration: 180 }
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    width: 34
                    height: 34
                    radius: 17
                    color: Colours.palette.m3secondaryContainer

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "arrow_upward"
                        color: Colours.palette.m3onSecondaryContainer
                        fontStyle: Tokens.font.icon.size(18).build()
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: inlinePick.folder = fm.parentFolder
                    }
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideMiddle
                    color: Colours.palette.m3onSurface
                    font.pointSize: 11
                    text: decodeURIComponent(inlinePick.folder.toString().replace("file://", ""))
                }

                Rectangle {
                    width: 34
                    height: 34
                    radius: 17
                    color: Colours.palette.m3errorContainer

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "close"
                        color: Colours.palette.m3onErrorContainer
                        fontStyle: Tokens.font.icon.size(18).build()
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: inlinePick.shown = false
                    }
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: FolderListModel {
                    id: fm

                    folder: inlinePick.folder
                    showDirsFirst: true
                    showDotAndDotDot: false
                    nameFilters: ["*"]
                }
                delegate: Rectangle {
                    id: fr

                    required property string fileName
                    required property url fileUrl
                    required property bool fileIsDir

                    readonly property bool img: /\.(png|jpe?g|webp|gif)$/i.test(fileName)

                    width: ListView.view.width
                    height: 38
                    radius: 12
                    color: fma.containsMouse ? Qt.alpha(Colours.palette.m3primary, 0.16) : "transparent"
                    opacity: fileIsDir || img ? 1 : 0.4

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        spacing: 10

                        MaterialIcon {
                            text: fr.fileIsDir ? "folder" : fr.img ? "image" : "draft"
                            color: fr.fileIsDir ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.size(20).build()
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: fr.fileName
                            color: Colours.palette.m3onSurface
                            font.pointSize: 11
                        }
                    }

                    MouseArea {
                        id: fma

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (fr.fileIsDir)
                                inlinePick.folder = fr.fileUrl;
                            else if (fr.img) {
                                root.addFiles(fr.fileUrl.toString());
                                inlinePick.shown = false;
                            }
                        }
                    }
                }
            }
        }
    }

    SpeakMode {
        id: speakMode

        chat: root
    }
}
