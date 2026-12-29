import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Sends the "Text back" message from a notification, through an online app:
// a Telegram bot, a Discord webhook or any webhook address.
Scope {
    id: root

    function render(name: string, test: bool): string {
        let t = ExtrasState.replyText || "Sorry, I can't pick up right now. I'll call you back soon.";
        t = t.replace(/\{name\}/g, name || "").replace(/\s+,/g, ",");
        return test ? "Test: " + t : t;
    }

    function send(name: string, test: bool): void {
        if (proc.running)
            return;
        const text = render(name, test);
        const m = ExtrasState.replyMethod;
        let url = "", body = "", ctype = "application/json", form = false;
        if (m === "telegram") {
            if (!ExtrasState.replyToken || !ExtrasState.replyChat) {
                ExtrasState.replyStatus = "Add the bot token and chat id first";
                return;
            }
            url = "https://api.telegram.org/bot" + ExtrasState.replyToken + "/sendMessage";
            form = true;
        } else if (m === "discord") {
            if (!ExtrasState.replyUrl) {
                ExtrasState.replyStatus = "Add the webhook address first";
                return;
            }
            url = ExtrasState.replyUrl;
            body = JSON.stringify({content: text});
        } else {
            if (!ExtrasState.replyUrl) {
                ExtrasState.replyStatus = "Add the webhook address first";
                return;
            }
            url = ExtrasState.replyUrl;
            const esc = JSON.stringify(text).slice(1, -1);
            body = (ExtrasState.replyBody || '{"text": "{text}"}').replace(/\{text\}/g, esc).replace(/\{name\}/g, JSON.stringify(name || "").slice(1, -1));
        }
        ExtrasState.replyStatus = "Sending...";
        proc.environment = ({URL: url, BODY: body, TEXT: text, CHAT: ExtrasState.replyChat, FORM: form ? "1" : ""});
        proc.running = true;
    }

    Connections {
        function onReplyRequestChanged(): void {
            if (!ExtrasState.replyRequest)
                return;
            let r = {};
            try {
                r = JSON.parse(ExtrasState.replyRequest);
            } catch (e) {}
            ExtrasState.replyRequest = "";
            root.send(r.name ?? "", r.test ?? false);
        }

        target: ExtrasState
    }

    Process {
        id: proc

        // the address (it holds the secret) goes in through a config on stdin, so it never shows in a process list
        command: ["sh", "-c", 'if [ -n "$FORM" ]; then printf \'url = "%s"\\n\' "$URL" | curl -sS --max-time 20 -K - --data-urlencode "chat_id=$CHAT" --data-urlencode "text=$TEXT"; else printf \'url = "%s"\\n\' "$URL" | curl -sS --max-time 20 -K - -H "Content-Type: application/json" -d "$BODY" -w "\\nHTTP %{http_code}"; fi']
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (/"ok"\s*:\s*true/.test(t) || /HTTP 2\d\d/.test(t))
                    ExtrasState.replyStatus = "Sent";
                else {
                    let d = "";
                    try {
                        d = JSON.parse(t).description ?? "";
                    } catch (e) {}
                    ExtrasState.replyStatus = "Failed: " + (d || t.split("\n").pop().slice(0, 60) || "no answer");
                }
                clear.restart();
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim()) {
                    ExtrasState.replyStatus = "Failed: " + text.trim().slice(0, 80);
                    clear.restart();
                }
            }
        }
    }

    Timer {
        id: clear

        interval: 6000
        onTriggered: ExtrasState.replyStatus = ""
    }
}
