import QtQuick
import Caelestia.Services
import qs.services

Item {
    id: root

    // Background.qml passes these in; the sigil doesn't use them
    property var screen
    property var wallpaper

    // Tweak these
    property real sigilSize: 220      // diameter in pixels
    property real restMargin: 4       // lowest it can fall: gap from the bottom
    property real floatHeight: 5      // idle floating distance
    property real riseHeight: 55      // extra lift at full volume
    property real sensitivity: 1.2    // raise this if it barely moves
    property real idleSpin: 12        // degrees per second when silent

    // Solid shades of the Caelestia theme colour
    readonly property color accent: Colours.palette.m3primary
    readonly property color bright: Qt.lighter(accent, 1.25)
    readonly property color mid: Qt.darker(accent, 1.8)
    readonly property color deep: Qt.darker(accent, 3.5)
    readonly property color ink: Qt.darker(accent, 7)

    // Total rotation in degrees, driven by the music
    property real angle: 0

    // Idle float, only ever upward so it never drops below restMargin
    property real bob: 0

    // Smoothed audio level, 0 to 1
    property real level: 0

    // Keeps Caelestia's cava service running
    ServiceRef {
        service: Audio.cava
    }

    // Time since the last update, used to cap at 60 fps
    property real pending: 0

    // Extra spin speed from hits, and the recent average used to detect them
    property real kick: 0
    property real average: 0

    FrameAnimation {
        running: root.visible
        onTriggered: {
            root.pending += frameTime;
            if (root.pending < 1 / 60 - 0.001)
                return;
            const dt = root.pending;
            root.pending = 0;

            const values = Audio.cava.values;
            let sum = 0;
            let peak = 0;
            for (let i = 0; i < values.length; i++) {
                sum += values[i];
                peak = Math.max(peak, values[i]);
            }

            // Mix in the loudest bar so sharp hits register
            const mix = values.length ? 0.4 * sum / values.length + 0.6 * peak : 0;
            const target = Math.min(1, mix * root.sensitivity);
            const speed = target > root.level ? 45 : 12; // snappy rise and fall
            root.level += (target - root.level) * Math.min(1, dt * speed);

            root.bob = root.floatHeight * (1 - Math.cos(elapsedTime * 2)) / 2;

            // A jump above the recent average is a hit: give the spin a shove
            const hit = Math.max(0, target - root.average - 0.08);
            root.average += (target - root.average) * Math.min(1, dt * 6);
            root.kick = Math.max(root.kick * Math.exp(-dt * 5), hit * 900);

            const spin = root.idleSpin + 360 * root.level * root.level + root.kick; // degrees per second
            root.angle += dt * spin;
        }
    }

    // One ring of the sigil: painted once, then only rotated
    component Layer: Canvas {
        id: layer

        property real turn: 1
        property var draw

        anchors.fill: parent
        rotation: (root.angle * turn) % 360
        onWidthChanged: requestPaint()

        Connections {
            target: root
            function onAccentChanged() {
                layer.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.translate(width / 2, height / 2);
            draw(ctx, width / 2);
        }
    }

    // Closed shape from [x, y] points given as fractions of the radius
    function shape(ctx, r, points, fill, stroke, line) {
        ctx.beginPath();
        points.forEach((p, i) => i ? ctx.lineTo(p[0] * r, p[1] * r) : ctx.moveTo(p[0] * r, p[1] * r));
        ctx.closePath();
        if (fill) {
            ctx.fillStyle = fill;
            ctx.fill();
        }
        if (stroke) {
            ctx.lineWidth = line * r;
            ctx.strokeStyle = stroke;
            ctx.stroke();
        }
    }

    function circle(ctx, x, y, radius, fill, stroke, line) {
        ctx.beginPath();
        ctx.arc(x, y, radius, 0, Math.PI * 2);
        if (fill) {
            ctx.fillStyle = fill;
            ctx.fill();
        }
        if (stroke) {
            ctx.lineWidth = line;
            ctx.strokeStyle = stroke;
            ctx.stroke();
        }
    }

    // Runs paint() count times, evenly spaced around the centre
    function around(ctx, count, paint) {
        for (let i = 0; i < count; i++) {
            paint(i);
            ctx.rotate(Math.PI * 2 / count);
        }
    }

    Item {
        id: sigil

        width: root.sigilSize
        height: root.sigilSize
        x: (root.width - width) / 2
        y: root.height - height - root.restMargin - root.bob - root.riseHeight * root.level

        // Large blade wings
        Layer {
            turn: 0.25
            draw: (ctx, r) => root.around(ctx, 6, () => {
                root.shape(ctx, r, [[0, -0.99], [0.1, -0.74], [0.3, -0.62], [0.08, -0.6], [0, -0.45], [-0.08, -0.6], [-0.18, -0.64], [-0.07, -0.76]], root.deep, root.accent, 0.012);
                root.shape(ctx, r, [[0, -0.93], [0.04, -0.72], [0, -0.58], [-0.04, -0.72]], root.bright);
            })
        }

        // Thin needles between the wings
        Layer {
            turn: -0.45
            draw: (ctx, r) => root.around(ctx, 12, i => {
                const tip = i % 2 ? -0.82 : -0.92;
                root.shape(ctx, r, [[0, tip], [0.045, -0.66], [0, -0.6], [-0.045, -0.66]], i % 2 ? root.mid : root.accent, root.ink, 0.008);
            })
        }

        // Rune ring
        Layer {
            turn: 0.8
            draw: (ctx, r) => {
                root.circle(ctx, 0, 0, r * 0.65, null, root.ink, r * 0.11);
                root.circle(ctx, 0, 0, r * 0.71, null, root.accent, r * 0.018);
                root.circle(ctx, 0, 0, r * 0.59, null, root.accent, r * 0.012);
                root.around(ctx, 24, i => {
                    if (i % 3 === 0)
                        root.shape(ctx, r, [[0, -0.7], [0.025, -0.65], [0, -0.6], [-0.025, -0.65]], root.bright);
                    else
                        root.shape(ctx, r, [[-0.006, -0.685], [0.022, -0.685], [0.004, -0.65], [0.018, -0.615], [-0.012, -0.615], [-0.022, -0.65]], root.accent);
                });
            }
        }

        // Twin triangles and nodes
        Layer {
            turn: -1
            draw: (ctx, r) => {
                root.circle(ctx, 0, 0, r * 0.58, root.deep);
                root.around(ctx, 2, () => root.shape(ctx, r, [[0, -0.57], [0.494, 0.285], [-0.494, 0.285]], null, root.accent, 0.022));
                root.around(ctx, 6, () => root.circle(ctx, 0, -r * 0.53, r * 0.04, root.ink, root.bright, r * 0.012));
            }
        }

        // Petal flower
        Layer {
            turn: 1.6
            draw: (ctx, r) => {
                root.circle(ctx, 0, 0, r * 0.4, root.ink, root.accent, r * 0.025);
                root.around(ctx, 8, () => {
                    ctx.beginPath();
                    ctx.moveTo(0, -r * 0.12);
                    ctx.quadraticCurveTo(r * 0.16, -r * 0.27, 0, -r * 0.38);
                    ctx.quadraticCurveTo(-r * 0.16, -r * 0.27, 0, -r * 0.12);
                    ctx.fillStyle = root.mid;
                    ctx.fill();
                    ctx.lineWidth = r * 0.012;
                    ctx.strokeStyle = root.bright;
                    ctx.stroke();
                });
            }
        }

        // Star core, thumps with the volume
        Layer {
            turn: -0.6
            scale: 1 + 0.18 * root.level
            draw: (ctx, r) => {
                root.circle(ctx, 0, 0, r * 0.18, root.deep, root.bright, r * 0.025);
                root.around(ctx, 4, () => root.shape(ctx, r, [[0, -0.165], [0.035, -0.035], [0, 0], [-0.035, -0.035]], root.bright));
                root.circle(ctx, 0, 0, r * 0.04, root.ink, root.accent, r * 0.015);
            }
        }

        // Orbiting shards, pushed outward on loud parts
        Repeater {
            model: 6

            Item {
                id: orbit

                required property int index

                anchors.fill: parent
                rotation: (index * 60 + 30 - root.angle * 0.7) % 360

                Rectangle {
                    width: sigil.width * (orbit.index % 2 ? 0.045 : 0.065)
                    height: width
                    x: (parent.width - width) / 2
                    y: sigil.height * (0.1 - 0.075 * root.level)
                    rotation: (root.angle * 2) % 360
                    color: orbit.index % 2 ? root.bright : root.ink
                    border.color: root.accent
                    border.width: 2
                    antialiasing: true
                }
            }
        }
    }
}
