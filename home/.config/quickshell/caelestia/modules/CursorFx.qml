pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.modules.launcher

// A glow, ring or burst around the mouse pointer that moves with the music.
Scope {
    id: root

    property real cx: -1000
    property real cy: -1000
    readonly property bool on: ExtrasState.cursorFx

    LauncherAudio {
        id: audio

        active: root.on
    }

    Process {
        running: root.on
        command: ["sh", "-c", "while :; do hyprctl cursorpos; sleep 0.025; done"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(",").map(Number);
                if (p.length === 2 && !isNaN(p[0]) && !isNaN(p[1])) {
                    root.cx = p[0];
                    root.cy = p[1];
                }
            }
        }
    }

    Variants {
        model: root.on ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-cursorfx"
            // clicks go straight through
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Item {
                id: spot

                readonly property real box: ExtrasState.cursorFxSize * 4

                width: box
                height: box
                x: root.cx - win.screen.x - box / 2
                y: root.cy - win.screen.y - box / 2
                visible: x > -box && y > -box && x < win.width && y < win.height

                Canvas {
                    id: canvas

                    anchors.fill: parent

                    Connections {
                        target: audio
                        function onPhaseChanged(): void {
                            if (spot.visible)
                                canvas.requestPaint();
                        }
                    }

                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const w = width, c = w / 2, base = ExtrasState.cursorFxSize;
                        const sens = ExtrasState.cursorFxSens;
                        const bass = Math.min(1, audio.bass * sens * 1.4);
                        const v = audio.levels;
                        const col = ExtrasState.cursorFxColor;
                        let k = Colours.palette.m3primary;
                        if (col === "secondary")
                            k = Colours.palette.m3secondary;
                        else if (col === "tertiary")
                            k = Colours.palette.m3tertiary;
                        else if (col === "rainbow")
                            k = Qt.hsla((audio.phase * 0.08) % 1, 0.75, 0.65, 1);
                        const rgba = o => "rgba(" + Math.round(k.r * 255) + "," + Math.round(k.g * 255) + "," + Math.round(k.b * 255) + "," + o + ")";
                        const style = ExtrasState.cursorFxStyle;
                        if (style === "glow") {
                            const r = base * (0.9 + bass * 1.6);
                            const g = ctx.createRadialGradient(c, c, 0, c, c, r);
                            g.addColorStop(0, rgba(0.55 + bass * 0.4));
                            g.addColorStop(0.5, rgba(0.18 + bass * 0.25));
                            g.addColorStop(1, rgba(0));
                            ctx.fillStyle = g;
                            ctx.beginPath();
                            ctx.arc(c, c, r, 0, Math.PI * 2);
                            ctx.fill();
                        } else if (style === "burst") {
                            const n = 36;
                            ctx.lineCap = "round";
                            ctx.lineWidth = Math.max(2, base * 0.07);
                            for (let i = 0; i < n; i++) {
                                const l = v && v.length ? v[Math.floor(i / n * v.length)] * sens : 0;
                                const a = i / n * Math.PI * 2 + audio.phase * 0.2;
                                const r0 = base * 0.55, r1 = r0 + 3 + Math.min(1.6, l) * base * 1.1;
                                ctx.strokeStyle = rgba(0.35 + Math.min(1, l) * 0.65);
                                ctx.beginPath();
                                ctx.moveTo(c + Math.cos(a) * r0, c + Math.sin(a) * r0);
                                ctx.lineTo(c + Math.cos(a) * r1, c + Math.sin(a) * r1);
                                ctx.stroke();
                            }
                        } else {
                            // ring: pulses out on the beat, with a fainter echo behind it
                            for (let j = 0; j < 2; j++) {
                                const r = base * (0.6 + bass * 0.9 + j * 0.35);
                                ctx.lineWidth = Math.max(2, base * 0.07) * (j ? 0.6 : 1);
                                ctx.strokeStyle = rgba(j ? 0.3 : 0.85);
                                ctx.beginPath();
                                ctx.arc(c, c, r, 0, Math.PI * 2);
                                ctx.stroke();
                            }
                        }
                    }
                }
            }
        }
    }
}
