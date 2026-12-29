pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

// Region lasso: draw any shape around what you want. The screen is frozen first, so the picture never
// contains this overlay. Only the inside of your line is kept, the rest is transparent.
Scope {
    id: root

    property int open: 0       // changes to a new number each time a lasso starts
    property string outFile: ""
    property bool busy: false

    function begin(): void {
        const d = (ExtrasState.ssDir || "~/Pictures/Screenshots").replace(/^~/, Quickshell.env("HOME"));
        const t = Qt.formatDateTime(new Date(), "yyyy-MM-dd_hh-mm-ss");
        root.outFile = d + "/Screenshot_" + t + "_lasso.png";
        mk.command = ["mkdir", "-p", d];
        mk.running = true;
        root.open++;
    }

    Process {
        id: mk
    }

    Timer {
        id: doneTimer

        interval: 400
        onTriggered: Quickshell.execDetached(["bash", Quickshell.shellPath("modules/screenshot.sh"), "done", "grim", ExtrasState.ssDir, ExtrasState.ssCopy ? "1" : "0", ExtrasState.ssNotify ? "1" : "0", root.outFile])
    }

    Connections {
        function onLassoRunChanged(): void {
            root.begin();
        }

        target: ExtrasState
    }

    Variants {
        model: root.open > 0 ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData
            readonly property int run: root.open
            property bool ready: false
            property bool finished: false
            property var pts: []
            property bool drawing: false
            readonly property string frozen: Quickshell.env("XDG_RUNTIME_DIR") + "/caelestia-lasso-" + modelData.name + ".png"

            function close(): void {
                win.finished = true;
                root.open = 0;
            }

            screen: modelData
            color: "transparent"
            visible: ready && !finished
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-lasso"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Process {
                running: true
                command: ["grim", "-o", win.modelData.name, win.frozen]
                onExited: code => {
                    if (code === 0)
                        win.ready = true;
                    else {
                        Quickshell.execDetached(["notify-send", "-a", "Screenshot", "Lasso needs grim", "Install it: sudo pacman -S grim"]);
                        win.close();
                    }
                }
            }

            Image {
                id: shot

                anchors.fill: parent
                source: win.ready ? "file://" + win.frozen : ""
                cache: false
                smooth: true
            }

            Rectangle {
                anchors.fill: parent
                color: "#66000000"
            }

            Canvas {
                id: cv

                anchors.fill: parent
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    if (win.pts.length < 2)
                        return;
                    c.beginPath();
                    c.moveTo(win.pts[0][0], win.pts[0][1]);
                    for (let i = 1; i < win.pts.length; i++)
                        c.lineTo(win.pts[i][0], win.pts[i][1]);
                    c.closePath();
                    c.fillStyle = "rgba(255,255,255,0.14)";
                    c.fill();
                    c.lineWidth = 2;
                    c.setLineDash([8, 6]);
                    c.strokeStyle = "rgba(255,255,255,0.95)";
                    c.stroke();
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 40
                visible: win.pts.length === 0
                text: "Draw around what you want to keep. Esc to cancel"
                color: "white"
                font.pixelSize: 20
                style: Text.Outline
                styleColor: "black"
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.CrossCursor
                onPressed: m => {
                    win.drawing = true;
                    win.pts = [[m.x, m.y]];
                    cv.requestPaint();
                }
                onPositionChanged: m => {
                    if (!win.drawing)
                        return;
                    const l = win.pts[win.pts.length - 1];
                    if (Math.abs(m.x - l[0]) + Math.abs(m.y - l[1]) < 3)
                        return;
                    win.pts.push([m.x, m.y]);
                    cv.requestPaint();
                }
                onReleased: {
                    win.drawing = false;
                    if (win.pts.length < 8) {
                        win.pts = [];
                        cv.requestPaint();
                        return;
                    }
                    exporter.run(win.pts);
                }
            }

            Item {
                focus: true
                Keys.onEscapePressed: win.close()
            }

            // cuts the picture along the line and saves it
            Canvas {
                id: exporter

                property var poly: []
                property real bx: 0
                property real by: 0
                property real k: 1
                property bool loaded: false
                property bool saving: false

                function run(p: var): void {
                    let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
                    for (const q of p) {
                        x0 = Math.min(x0, q[0]);
                        y0 = Math.min(y0, q[1]);
                        x1 = Math.max(x1, q[0]);
                        y1 = Math.max(y1, q[1]);
                    }
                    k = shot.sourceSize.width / Math.max(1, win.width);
                    bx = Math.floor(x0 * k);
                    by = Math.floor(y0 * k);
                    poly = p.map(q => [q[0] * k, q[1] * k]);
                    width = Math.max(1, Math.ceil((x1 - x0) * k));
                    height = Math.max(1, Math.ceil((y1 - y0) * k));
                    saving = true;
                    requestPaint();
                }

                // a hidden canvas never paints, so it sits just under the picture instead
                z: -1
                opacity: 0.01
                renderTarget: Canvas.Image
                Component.onCompleted: loadImage("file://" + win.frozen)
                onImageLoaded: {
                    loaded = true;
                    if (saving)
                        requestPaint();
                }
                onPaint: {
                    if (!saving || poly.length < 3)
                        return;
                    if (!isImageLoaded("file://" + win.frozen)) {
                        loadImage("file://" + win.frozen);
                        return;
                    }
                    const c = getContext("2d");
                    c.reset();
                    c.save();
                    c.beginPath();
                    c.moveTo(poly[0][0] - bx, poly[0][1] - by);
                    for (let i = 1; i < poly.length; i++)
                        c.lineTo(poly[i][0] - bx, poly[i][1] - by);
                    c.closePath();
                    c.clip();
                    c.drawImage("file://" + win.frozen, -bx, -by);
                    c.restore();
                    saving = false;
                    saveTimer.start();
                }
            }

            Timer {
                id: saveTimer

                interval: 60
                onTriggered: {
                    exporter.save(root.outFile);
                    doneTimer.start();
                    win.close();
                }
            }
        }
    }
}
