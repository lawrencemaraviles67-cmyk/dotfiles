pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

Scope {
MpvParallax {}
// >>> desktop-extras
DesktopFx {}
// <<< desktop-extras

Variants {
    model: Screens.screens.filter(s => GlobalConfig.forScreen(s.name).background.enabled)

    StyledWindow {
        id: win
// >>> desktop-extras
        visible: !(ExtrasState.ultraPerf && ExtrasState.ultraHideWall) && !ExtrasState.bgRemap
// <<< desktop-extras

        required property ShellScreen modelData

        screen: modelData
        name: "background"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: contentItem.Config.background.wallpaperEnabled ? WlrLayer.Background : WlrLayer.Bottom
        color: contentItem.Config.background.wallpaperEnabled && !ExtrasState.mpvUp ? "black" : "transparent" // desktop-extras-was:        color: contentItem.Config.background.wallpaperEnabled ? "black" : "transparent"
        surfaceFormat.opaque: false

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        ShellState.ComponentRef {
            screen: win.screen
            slot: "background"
            component: win
        }

        Item {
            id: behindClock
// >>> desktop-extras
            transform: [
                Scale {
                    origin.x: behindClock.width / 2
                    origin.y: behindClock.height / 2
                    xScale: ExtrasState.shakeScale
                    yScale: ExtrasState.shakeScale
                },
                Translate { x: ExtrasState.shakeX; y: ExtrasState.shakeY }
            ]
// <<< desktop-extras

            anchors.fill: parent

            Loader {
                id: wallpaper

                asynchronous: true

                anchors.fill: parent
                active: Config.background.wallpaperEnabled; visible: !ExtrasState.mpvUp // desktop-extras-was:                active: Config.background.wallpaperEnabled

                sourceComponent: Wallpaper {}
            }

            // Order matters: later items draw on top
// >>> desktop-extras
            WallReact {
                anchors.fill: parent
            }
            BgVisualiser {
                id: bgViz
                anchors.fill: parent
            }
            BlendFx {
                source: bgViz
                backdrop: wallpaper
                mode: ExtrasState.vizBlend
            }
            BgStack {
                anchors.fill: parent
                backdrop: wallpaper
            }
            OutlineViz {
                id: outViz
                anchors.fill: parent
            }
            BlendFx {
                source: outViz
                backdrop: wallpaper
                mode: ExtrasState.outlineBlend
            }
            LevelViz {
                anchors.fill: parent
                kind: "volume"
                screen: win.screen
            }
            LevelViz {
                anchors.fill: parent
                kind: "brightness"
                screen: win.screen
            }
// <<< desktop-extras
            AudioSigil {
                // >>> aurora-sigil
                visible: SigilState.enabled
                opacity: SigilState.sigilOpacity
                sigilSize: SigilState.sigilSize
                restMargin: SigilState.restMargin
                floatHeight: SigilState.floatHeight
                riseHeight: SigilState.riseHeight
                sensitivity: SigilState.sensitivity
                idleSpin: SigilState.idleSpin
                transform: Translate { x: (SigilState.posX - 0.5) * Math.max(0, win.width - SigilState.sigilSize) }
                // <<< aurora-sigil
                anchors.fill: parent
                screen: win.modelData
                wallpaper: wallpaper
            }

            AuroraVisualiser {
// >>> desktop-extras
                id: auroraViz
// <<< desktop-extras
                // >>> aurora-sigil
                schemeColours: AuroraState.schemeColours
                fromTop: AuroraState.fromTop && ExtrasState.auroraSide === "" // desktop-extras-was:                fromTop: AuroraState.fromTop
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
                opacity: !ExtrasState.auroraFront && AuroraState.enabled && (!AuroraState.autoHide || (Hypr.monitorFor(win.modelData)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true)) ? 1 : 0 // desktop-extras-was:                opacity: AuroraState.enabled && (!AuroraState.autoHide || (Hypr.monitorFor(win.modelData)?.activeWorkspace?.toplevels?.values.every(t => t.lastIpcObject?.floating) ?? true)) ? 1 : 0
                offset: opacity > 0 ? 0 : win.modelData.height * 0.2
                // <<< aurora-sigil
                width: ExtrasState.auroraSide ? parent.height : parent.width; height: ExtrasState.auroraSide ? parent.width : parent.height; x: (parent.width - width) / 2; y: (parent.height - height) / 2; rotation: ExtrasState.auroraSide === "left" ? 90 : ExtrasState.auroraSide === "right" ? -90 : 0 // desktop-extras-was:                anchors.fill: parent
                screen: win.modelData
                wallpaper: wallpaper
            }
// >>> desktop-extras
            BlendFx {
                source: auroraViz
                backdrop: wallpaper
                mode: ExtrasState.auroraSide === "" && !ExtrasState.auroraFront ? ExtrasState.auroraBlend : "normal"
            }
// <<< desktop-extras
        }

        Lyrics {
// >>> desktop-extras
            visible: ExtrasState.lyrics || ExtrasState.listener
            transform: Translate { x: ExtrasState.shakeX; y: ExtrasState.shakeY }
// <<< desktop-extras
            anchors.fill: parent
            z: 3
        }

        Loader {
            id: clockLoader
// >>> desktop-extras
            transform: Translate { x: ExtrasState.shakeX; y: ExtrasState.shakeY }
            opacity: ExtrasState.hideBuiltinClock ? 0 : 1
// <<< desktop-extras

            asynchronous: true
            active: Config.background.desktopClock.enabled

            anchors.margins: Tokens.padding.extraLargeIncreased
            anchors.leftMargin: Tokens.padding.extraLargeIncreased + Tokens.sizes.bar.innerWidth + Math.max(Tokens.padding.small, Config.border.thickness)

            state: Config.background.desktopClock.position
            states: [
                State {
                    name: "top-left"

                    AnchorChanges {
                        target: clockLoader
                        anchors.top: parent.top
                        anchors.left: parent.left
                    }
                },
                State {
                    name: "top-center"

                    AnchorChanges {
                        target: clockLoader
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                },
                State {
                    name: "top-right"

                    AnchorChanges {
                        target: clockLoader
                        anchors.top: parent.top
                        anchors.right: parent.right
                    }
                },
                State {
                    name: "middle-left"

                    AnchorChanges {
                        target: clockLoader
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                    }
                },
                State {
                    name: "middle-center"

                    AnchorChanges {
                        target: clockLoader
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                },
                State {
                    name: "middle-right"

                    AnchorChanges {
                        target: clockLoader
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                    }
                },
                State {
                    name: "bottom-left"

                    AnchorChanges {
                        target: clockLoader
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                    }
                },
                State {
                    name: "bottom-center"

                    AnchorChanges {
                        target: clockLoader
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                },
                State {
                    name: "bottom-right"

                    AnchorChanges {
                        target: clockLoader
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                    }
                }
            ]

            transitions: Transition {
                AnchorAnim {}
            }

            sourceComponent: DesktopClock {
                wallpaper: behindClock
                absX: clockLoader.x
                absY: clockLoader.y
        }
    }
}
}
}
