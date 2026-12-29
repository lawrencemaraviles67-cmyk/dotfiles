pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher

// Visualisers drawn in windows above your windows instead of on the desktop behind them.
// Layer 4 is a Top window and layer 5 an Overlay window (above fullscreen). Background bars and the aurora
// go in the Overlay one when "in front of windows" is on. Clicks go straight through.
Scope {
    id: root

    function layerHas(n: int): bool {
        if (!ExtrasState.vz)
            return false;
        for (let i = 1; i <= Math.round(ExtrasState.vzCount); i++)
            if (Math.round(Number(ExtrasState["vzZ_" + i])) === n)
                return true;
        return false;
    }

    readonly property bool want4: layerHas(4)
    readonly property bool want5: layerHas(5) || (ExtrasState.viz && ExtrasState.vizFront) || (AuroraState.enabled && ExtrasState.auroraFront)

    Variants {
        model: {
            if (ExtrasState.ultraPerf)
                return [];
            const out = [];
            for (const s of Quickshell.screens) {
                if (root.want4)
                    out.push({
                        screen: s,
                        level: 4
                    });
                if (root.want5)
                    out.push({
                        screen: s,
                        level: 5
                    });
            }
            return out;
        }

        PanelWindow {
            id: win

            required property var modelData
            readonly property int level: modelData.level

            screen: modelData.screen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: level === 4 ? WlrLayer.Top : WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-viz-front-" + level
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            LauncherAudio {
                id: au

                active: true
            }

            Item {
                anchors.fill: parent

                Repeater {
                    model: 5

                    Item {
                        required property int index

                        anchors.fill: parent
                        visible: Math.round(Number(ExtrasState["vzZ_" + (index + 1)])) === win.level
                        z: index

                        VizLayers {
                            idx: parent.index + 1
                            audio: au
                            anchors.fill: parent
                        }
                    }
                }

                Loader {
                    anchors.fill: parent
                    active: win.level === 5 && ExtrasState.viz && ExtrasState.vizFront
                    sourceComponent: BgVisualiser {
                        front: true
                    }
                }

                Loader {
                    id: au2

                    readonly property bool shown: AuroraState.enabled && (!AuroraState.autoHide || (Hypr.monitorFor(win.screen)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true))

                    anchors.fill: parent
                    active: win.level === 5 && ExtrasState.auroraFront
                    sourceComponent: AuroraVisualiser {
                        schemeColours: AuroraState.schemeColours
                        fromTop: AuroraState.fromTop && ExtrasState.auroraSide === ""
                        heightRatio: AuroraState.heightRatio
                        idleOpacity: AuroraState.idleOpacity
                        sensitivity: AuroraState.sensitivity
                        glow: AuroraState.glow
                        waviness: AuroraState.waviness
                        driftSpeed: AuroraState.driftSpeed
                        beatPunch: AuroraState.beatPunch
                        attack: AuroraState.attack
                        decay: AuroraState.decay
                        renderScale: AuroraState.renderScale
                        opacity: au2.shown ? 1 : 0
                        offset: opacity > 0 ? 0 : win.screen.height * 0.2
                        width: ExtrasState.auroraSide ? parent.height : parent.width
                        height: ExtrasState.auroraSide ? parent.width : parent.height
                        x: (parent.width - width) / 2
                        y: (parent.height - height) / 2
                        rotation: ExtrasState.auroraSide === "left" ? 90 : ExtrasState.auroraSide === "right" ? -90 : 0
                        screen: win.screen
                        wallpaper: au2
                    }
                }
            }
        }
    }
}
