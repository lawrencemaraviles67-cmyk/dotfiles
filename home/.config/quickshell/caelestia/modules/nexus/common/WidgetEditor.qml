import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services

// Widget editor: a small copy of the screen where you drag the desktop widgets around.
// Three modes: Drag (anywhere), Grid (snaps to cells) and Tiling (they never overlap, you set the order).
// Pick a widget to set its size, rotation and position with sliders. The preview ignores the bar, so it is approximate.
Rectangle {
    id: root

    readonly property var names: ["clock", "cal", "gif", "sys", "vol", "media", "viz"]
    readonly property var labels: ({"clock": "Clock", "cal": "Calendar", "gif": "GIF", "sys": "System", "vol": "Volume", "media": "Media", "viz": "Visualiser"})
    readonly property var scr: Quickshell.screens.length ? Quickshell.screens[0] : null
    readonly property real scrW: scr ? scr.width : 1920
    readonly property real scrH: scr ? scr.height : 1080
    property string sel: "clock"
    readonly property string mode: ExtrasState.wg_mode
    readonly property real pw: width - 40
    readonly property real k: pw / scrW
    readonly property int cols: Math.max(1, Math.round(ExtrasState.wg_gridCols))
    readonly property int rows: Math.max(1, Math.round(ExtrasState.wg_gridRows))
    readonly property real gap: Number(ExtrasState.wg_gap)

    function g(key: string, what: string): var {
        return ExtrasState["wg_" + key + "_" + what];
    }

    function put(key: string, what: string, v: var): void {
        ExtrasState["wg_" + key + "_" + what] = v;
    }

    function sz(key: string): var {
        const s = Number(g(key, "scale"));
        return [Number(g(key, "w")) * s, Number(g(key, "h")) * s];
    }

    function order(): var {
        return names.filter(n => g(n, "on")).map((n, i) => ({n: n, o: Number(g(n, "order")), i: i})).sort((a, b) => a.o - b.o || a.i - b.i).map(e => e.n);
    }

    // where a widget sits on the real screen, same rules as the shell uses
    function spot(key: string): var {
        const s = sz(key);
        if (mode === "grid") {
            const cw = scrW / cols - gap, ch = scrH / rows - gap;
            return [(Number(g(key, "gx")) - 1) * (cw + gap) + gap / 2, (Number(g(key, "gy")) - 1) * (ch + gap) + gap / 2];
        }
        if (mode === "tile") {
            let x = 0, y = 0, rowH = 0;
            for (const n of order()) {
                const z = sz(n);
                if (x > 0 && x + z[0] > scrW) {
                    x = 0;
                    y += rowH + gap;
                    rowH = 0;
                }
                if (n === key)
                    return [x, y];
                x += z[0] + gap;
                rowH = Math.max(rowH, z[1]);
            }
            return [0, 0];
        }
        return [Number(g(key, "x")) * Math.max(0, scrW - s[0]), Number(g(key, "y")) * Math.max(0, scrH - s[1])];
    }

    Layout.fillWidth: true
    implicitHeight: bodyCol.implicitHeight + 28
    radius: 6
    color: Colours.tPalette.m3surfaceContainer

    ColumnLayout {
        id: bodyCol

        x: 20
        y: 14
        width: root.width - 40
        spacing: 10

        Text {
            text: "Widget editor"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
        }

        // mode
        Row {
            spacing: 6

            Repeater {
                model: [["free", "Drag"], ["grid", "Grid"], ["tile", "Tiling"]]

                Rectangle {
                    id: mchip

                    required property var modelData
                    readonly property bool cur: root.mode === modelData[0]

                    width: mt.implicitWidth + 30
                    height: 32
                    radius: cur ? 16 : 10
                    color: cur ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                    Text {
                        id: mt

                        anchors.centerIn: parent
                        text: mchip.modelData[1]
                        color: mchip.cur ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 13
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ExtrasState.wg_mode = mchip.modelData[0]
                    }
                }
            }
        }

        // the screen
        Rectangle {
            id: stage

            Layout.preferredWidth: root.pw
            Layout.preferredHeight: root.scrH * root.k
            radius: 8
            color: Qt.alpha(Colours.palette.m3surface, 0.7)
            border.width: 1
            border.color: Colours.palette.m3outlineVariant
            clip: true

            // grid lines
            Repeater {
                model: root.mode === "grid" ? root.cols * root.rows : 0

                Rectangle {
                    required property int index
                    readonly property real cw: stage.width / root.cols

                    x: (index % root.cols) * cw + 1
                    y: Math.floor(index / root.cols) * (stage.height / root.rows) + 1
                    width: cw - 2
                    height: stage.height / root.rows - 2
                    radius: 4
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Colours.palette.m3outline, 0.4)
                }
            }

            Repeater {
                model: root.names.filter(n => root.g(n, "on"))

                Rectangle {
                    id: box

                    required property string modelData
                    readonly property var s: root.sz(modelData)
                    readonly property var at: root.spot(modelData)
                    readonly property bool chosen: root.sel === modelData
                    property bool dragging: false

                    x: at[0] * root.k
                    y: at[1] * root.k
                    width: Math.max(14, s[0] * root.k)
                    height: Math.max(10, s[1] * root.k)
                    rotation: Number(root.g(modelData, "rot") ?? 0)
                    radius: 6
                    z: chosen ? 5 : 1
                    color: Qt.alpha(chosen ? Colours.palette.m3primary : Colours.palette.m3secondary, chosen ? 0.55 : 0.38)
                    border.width: chosen ? 2 : 1
                    border.color: chosen ? Colours.palette.m3primary : Colours.palette.m3outline

                    Text {
                        anchors.centerIn: parent
                        text: root.labels[box.modelData] + (root.mode === "tile" ? "  " + (root.order().indexOf(box.modelData) + 1) : "")
                        color: Colours.palette.m3onSurface
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: parent.width - 6
                        horizontalAlignment: Text.AlignHCenter
                    }

                    MouseArea {
                        id: ma

                        property real ox: 0
                        property real oy: 0
                        property real bx: 0
                        property real by: 0

                        anchors.fill: parent
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        drag.target: null
                        onPressed: m => {
                            root.sel = box.modelData;
                            const p = mapToItem(stage, m.x, m.y);
                            ox = p.x;
                            oy = p.y;
                            bx = box.x;
                            by = box.y;
                        }
                        onPositionChanged: m => {
                            if (!pressed)
                                return;
                            const p = mapToItem(stage, m.x, m.y);
                            const nx = bx + p.x - ox, ny = by + p.y - oy;
                            if (root.mode === "free") {
                                const s = box.s;
                                const mx = Math.max(1, root.scrW - s[0]) * root.k, my = Math.max(1, root.scrH - s[1]) * root.k;
                                root.put(box.modelData, "x", Math.max(0, Math.min(1, nx / mx)));
                                root.put(box.modelData, "y", Math.max(0, Math.min(1, ny / my)));
                            } else if (root.mode === "grid") {
                                const cx = Math.max(1, Math.min(root.cols, Math.floor((nx + box.width / 2) / (stage.width / root.cols)) + 1));
                                const cy = Math.max(1, Math.min(root.rows, Math.floor((ny + box.height / 2) / (stage.height / root.rows)) + 1));
                                root.put(box.modelData, "gx", cx);
                                root.put(box.modelData, "gy", cy);
                            }
                        }
                        onReleased: m => {
                            if (root.mode !== "tile")
                                return;
                            // dropped on another widget: they swap places in the tiling order
                            const p = mapToItem(stage, m.x, m.y);
                            for (const n of root.order()) {
                                if (n === box.modelData)
                                    continue;
                                const a = root.spot(n), z = root.sz(n);
                                if (p.x >= a[0] * root.k && p.x <= (a[0] + z[0]) * root.k && p.y >= a[1] * root.k && p.y <= (a[1] + z[1]) * root.k) {
                                    const o1 = Number(root.g(n, "order")), o2 = Number(root.g(box.modelData, "order"));
                                    root.put(n, "order", o2 === o1 ? o1 + 1 : o2);
                                    root.put(box.modelData, "order", o1);
                                    break;
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            text: root.mode === "free" ? "Drag a widget anywhere." : root.mode === "grid" ? "Drag a widget into a cell. Two in one cell: the later one moves to a free cell." : "Drop a widget onto another to swap their order. They never overlap."
            color: Colours.palette.m3onSurfaceVariant
            font.pixelSize: 12
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }

        // which widget
        Flow {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.names

                Rectangle {
                    id: wchip

                    required property string modelData
                    readonly property bool cur: root.sel === modelData
                    readonly property bool isOn: root.g(modelData, "on")

                    width: wt.implicitWidth + 26
                    height: 30
                    radius: cur ? 15 : 9
                    color: cur ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer
                    opacity: isOn ? 1 : 0.55

                    Text {
                        id: wt

                        anchors.centerIn: parent
                        text: root.labels[wchip.modelData]
                        color: wchip.cur ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        font.pixelSize: 12
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sel = wchip.modelData
                    }
                }
            }
        }

        // the chosen widget
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: root.labels[root.sel]
                color: Colours.palette.m3onSurface
                font.pixelSize: 13
                font.bold: true
            }

            Item {
                Layout.fillWidth: true
            }

            Rectangle {
                width: ot.implicitWidth + 26
                height: 30
                radius: 15
                color: root.g(root.sel, "on") ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer

                Text {
                    id: ot

                    anchors.centerIn: parent
                    text: root.g(root.sel, "on") ? "On" : "Off, click to turn on"
                    color: root.g(root.sel, "on") ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    font.pixelSize: 12
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.put(root.sel, "on", !root.g(root.sel, "on"))
                }
            }
        }

        Repeater {
            model: [
                {"what": "scale", "label": "Size", "lo": 0.5, "hi": 3, "unit": "x", "show": true},
                {"what": "rot", "label": "Rotation", "lo": -180, "hi": 180, "unit": "°", "show": true},
                {"what": "x", "label": "X position", "lo": 0, "hi": 1, "unit": "%", "show": root.mode === "free"},
                {"what": "y", "label": "Y position", "lo": 0, "hi": 1, "unit": "%", "show": root.mode === "free"},
                {"what": "gx", "label": "Grid column", "lo": 1, "hi": root.cols, "unit": "", "show": root.mode === "grid", "int": true},
                {"what": "gy", "label": "Grid row", "lo": 1, "hi": root.rows, "unit": "", "show": root.mode === "grid", "int": true},
                {"what": "order", "label": "Tiling position", "lo": 1, "hi": 20, "unit": "", "show": root.mode === "tile", "int": true}
            ].filter(r => r.show)

            RowLayout {
                id: srow

                required property var modelData
                readonly property real v: Number(root.g(root.sel, modelData.what) ?? 0)
                readonly property real frac: Math.max(0, Math.min(1, (v - modelData.lo) / Math.max(0.0001, modelData.hi - modelData.lo)))

                Layout.fillWidth: true
                spacing: 10

                Text {
                    Layout.preferredWidth: 110
                    text: srow.modelData.label
                    color: Colours.palette.m3onSurface
                    font.pixelSize: 12
                }

                Item {
                    id: track

                    Layout.fillWidth: true
                    Layout.preferredHeight: 26

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 6
                        radius: 3
                        color: Colours.palette.m3secondaryContainer
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * srow.frac
                        height: 6
                        radius: 3
                        color: Colours.palette.m3primary
                    }

                    Rectangle {
                        x: (parent.width - 16) * srow.frac
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        radius: 8
                        color: Colours.palette.m3primary
                    }

                    MouseArea {
                        function set(mx: real): void {
                            const f = Math.max(0, Math.min(1, (mx - 8) / Math.max(1, track.width - 16)));
                            let v = srow.modelData.lo + f * (srow.modelData.hi - srow.modelData.lo);
                            v = srow.modelData.int ? Math.round(v) : srow.modelData.what === "rot" ? Math.round(v) : Math.round(v * 100) / 100;
                            root.put(root.sel, srow.modelData.what, v);
                        }

                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onPressed: m => set(m.x)
                        onPositionChanged: m => {
                            if (pressed)
                                set(m.x);
                        }
                    }
                }

                Text {
                    Layout.preferredWidth: 56
                    horizontalAlignment: Text.AlignRight
                    text: srow.modelData.unit === "%" ? Math.round(srow.v * 100) + "%" : srow.modelData.int ? String(Math.round(srow.v)) : srow.v.toFixed(srow.modelData.what === "rot" ? 0 : 2) + srow.modelData.unit
                    color: Colours.palette.m3onSurfaceVariant
                    font.pixelSize: 12
                }
            }
        }
    }
}
