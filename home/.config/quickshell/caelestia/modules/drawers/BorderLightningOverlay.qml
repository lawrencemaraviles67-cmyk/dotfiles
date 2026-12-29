pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Services
import qs.services

Item {
    id: root

    required property real thickness
    required property real rounding

    readonly property real reach: 8 + 40 * BorderLightningState.glow

    Loader {
        anchors.fill: parent
        active: BorderLightningState.enabled && root.opacity > 0

        sourceComponent: Item {
            id: content

            // 8 smoothed frequency bands, bass first
            property var bands: [0, 0, 0, 0, 0, 0, 0, 0]
            property real level: 0
            property real time: 0

            ServiceRef {
                service: Audio.cava
            }

            FrameAnimation {
                running: true
                onTriggered: {
                    const values = Audio.cava.values;
                    const per = Math.max(1, Math.floor(values.length / 8));
                    const dt = Math.min(frameTime, 0.05);
                    const next = [];
                    let sum = 0;
                    for (let i = 0; i < 8; i++) {
                        let peak = 0;
                        for (let j = i * per; j < Math.min(values.length, (i + 1) * per); j++)
                            peak = Math.max(peak, Math.min(1, values[j] || 0));
                        const old = content.bands[i];
                        // Fast attack, slow release
                        const v = old + (peak - old) * Math.min(1, dt * (peak > old ? 28 : 7));
                        next.push(v < 0.002 ? 0 : v);
                        sum += next[i];
                    }
                    const moving = sum > 0 || content.level > 0;
                    content.bands = next;
                    content.level = sum / 8;
                    if (moving || BorderLightningState.idleGlow)
                        content.time += dt * (0.2 + 2 * BorderLightningState.speed + 1.5 * content.level);
                }
            }

            ShaderEffect {
                anchors.fill: parent

                property vector2d size: Qt.vector2d(width, height)
                property real thickness: root.thickness
                property real rounding: BorderLightningState.cornerPx
                property real reach: root.reach
                property real time: content.time
                property real level: content.level
                property real intensity: BorderLightningState.lineOpacity
                property real idle: BorderLightningState.idleGlow ? 0.5 : 0
                property real bolts: BorderLightningState.arcs ? 1 : 0
                property real rainbow: BorderLightningState.rainbow ? 1 : 0
                property vector4d low: Qt.vector4d(content.bands[0], content.bands[1], content.bands[2], content.bands[3])
                property vector4d high: Qt.vector4d(content.bands[4], content.bands[5], content.bands[6], content.bands[7])
                property color colourA: Colours.palette.m3primary
                property color colourB: Colours.palette.m3tertiary
                property color colourC: Colours.palette.m3secondary

                fragmentShader: "file://" + Quickshell.shellPath("assets/shaders/border_lightning.frag.qsb")
            }
        }
    }
}
