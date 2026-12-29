import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// A desktop widget in its own layer window named caelestia-widget-<name>, so Hyprland rules
// (blur, hyprglass and so on) can target each widget by its name.
Variants {
    id: card

    required property string name
    required property var tiler
    property real cw: 260
    property real ch: 120
    property Component content
    readonly property string pre: "wg_" + name + "_"
    readonly property real s: Number(ExtrasState[pre + "scale"])
    readonly property int layerN: Math.round(Number(ExtrasState[pre + "layer"]))

    model: ExtrasState[pre + "on"] && !ExtrasState.ultraPerf ? Quickshell.screens : []

    PanelWindow {
        id: win

        required property var modelData
        readonly property bool fill: ExtrasState.wg_mode === "grid" && ExtrasState.wg_gridFill
        readonly property real ew: fill ? card.tiler.cellW(screen.width) : card.cw
        readonly property real eh: fill ? card.tiler.cellH(screen.height) : card.ch
        readonly property real es: fill ? 1 : card.s
        readonly property real w: Math.ceil(ew * es)
        readonly property real h: Math.ceil(eh * es)
        readonly property var at: card.tiler.place(card.name, screen.width, screen.height, w, h)
        // room around the card for the outer glow, which would otherwise be cut off at the window edge
        readonly property real rotDeg: Number(ExtrasState[card.pre + "rot"] ?? 0)
        readonly property real rotPad: {
            if (Math.abs(rotDeg) < 0.5)
                return 0;
            const a = Math.abs(rotDeg) * Math.PI / 180, c = Math.abs(Math.cos(a)), s = Math.abs(Math.sin(a));
            return Math.ceil(Math.max(w * c + h * s - w, w * s + h * c - h) / 2) + 6;
        }
        readonly property real pad: Math.max(ExtrasState.wg_fxGlow ? 30 : 0, rotPad)

        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: w + pad * 2
        implicitHeight: h + pad * 2
        WlrLayershell.namespace: "caelestia-widget-" + card.name
        // 1 wallpaper level, 2 and 3 under the windows, 4 above them, 5 above everything
        // widgets only show, they never take the mouse, so they cannot block the desktop icons or anything under them
        mask: Region {}
        WlrLayershell.layer: card.layerN <= 3 ? WlrLayer.Bottom : card.layerN === 4 ? WlrLayer.Top : WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
        }

        margins {
            left: Math.round(win.at[0]) - win.pad
            top: Math.round(win.at[1]) - win.pad
        }

        Item {
            id: box

            x: win.pad
            y: win.pad
            width: win.ew
            height: win.eh
            scale: win.es
            transformOrigin: Item.TopLeft
            opacity: Number(ExtrasState[card.pre + "opacity"])

            readonly property real rad: Number(ExtrasState[card.pre + "radius"] ?? 24)
            readonly property bool framed: ExtrasState[card.pre + "bg"]

            // ----- eye candy, shared by every widget (Desktop widgets: Looks)
            property real hue: 0
            property real pop: ExtrasState.wg_fxIn ? 0 : 1
            property real bob: 0
            property real tiltX: 0
            property real tiltY: 0

            Behavior on tiltX {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
            Behavior on tiltY {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            NumberAnimation on hue {
                from: 0
                to: 1
                duration: 7000
                loops: Animation.Infinite
                running: ExtrasState.wg_fxBorder === "rainbow" || ExtrasState.wg_fxBorder === "aurora"
            }

            SequentialAnimation on bob {
                loops: Animation.Infinite
                running: ExtrasState.wg_fxFloat
                NumberAnimation { to: 4; duration: 2600; easing.type: Easing.InOutSine }
                NumberAnimation { to: -4; duration: 2600; easing.type: Easing.InOutSine }
            }

            Component.onCompleted: if (ExtrasState.wg_fxIn)
                popIn.start()

            NumberAnimation {
                id: popIn

                target: box
                property: "pop"
                from: 0
                to: 1
                duration: 700
                easing.type: Easing.OutBack
                easing.overshoot: 1.6
            }

            HoverHandler {
                id: hh

                onPointChanged: {
                    if (!ExtrasState.wg_fxTilt || box.width < 1 || box.height < 1)
                        return;
                    box.tiltY = (point.position.x / box.width - 0.5) * 2 * ExtrasState.wg_fxTiltDeg;
                    box.tiltX = -(point.position.y / box.height - 0.5) * 2 * ExtrasState.wg_fxTiltDeg;
                }
                onHoveredChanged: if (!hovered) {
                    box.tiltX = 0;
                    box.tiltY = 0;
                }
            }

            Item {
                id: fxBox

                anchors.fill: parent
                transformOrigin: Item.Center
                rotation: win.rotDeg
                transform: [
                    Translate { y: box.bob },
                    Rotation {
                        origin.x: fxBox.width / 2
                        origin.y: fxBox.height / 2
                        axis { x: 1; y: 0; z: 0 }
                        angle: box.tiltX
                    },
                    Rotation {
                        origin.x: fxBox.width / 2
                        origin.y: fxBox.height / 2
                        axis { x: 0; y: 1; z: 0 }
                        angle: box.tiltY
                    }
                ]
                scale: (0.82 + 0.18 * box.pop) * (ExtrasState.wg_fxHover && hh.hovered ? 1.035 : 1)
                opacity: Math.min(1, box.pop * 1.4)

                Behavior on scale {
                    enabled: box.pop >= 1
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }

                // soft outer glow in the accent colour, breathing slowly
                Item {
                    anchors.centerIn: parent
                    width: parent.width
                    height: parent.height
                    visible: ExtrasState.wg_fxGlow && box.framed

                    property real breathe: 0.7

                    SequentialAnimation on breathe {
                        loops: Animation.Infinite
                        running: parent.visible
                        NumberAnimation { to: 1; duration: 2200; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.55; duration: 2200; easing.type: Easing.InOutSine }
                    }

                    Repeater {
                        model: 9

                        Rectangle {
                            required property int index

                            anchors.centerIn: parent
                            width: parent.width + (index + 1) * 6
                            height: parent.height + (index + 1) * 6
                            radius: box.rad + (index + 1) * 3
                            color: "transparent"
                            border.width: 6
                            border.color: Qt.alpha(ExtrasState.wg_fxBorder === "rainbow" ? Qt.hsla(box.hue, 0.9, 0.6, 1) : Colours.palette.m3primary, 0.2 * (1 - index / 9) * parent.breathe)
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: box.framed
                    radius: box.rad
                    color: Qt.alpha(Colours.palette.m3surfaceContainer, ExtrasState.wg_glass ? 0.1 : 0.82)
                    border.width: ExtrasState.wg_fxBorder === "off" ? 1 : 2
                    border.color: ExtrasState.wg_fxBorder === "rainbow" ? Qt.hsla(box.hue, 0.85, 0.62, 1) : ExtrasState.wg_fxBorder === "accent" ? Colours.palette.m3primary : ExtrasState.wg_fxBorder === "aurora" ? Qt.tint(Colours.palette.m3primary, Qt.alpha(Colours.palette.m3tertiary, 0.5 + 0.5 * Math.sin(box.hue * 6.2832))) : Qt.alpha(Colours.palette.m3outlineVariant, ExtrasState.wg_glass ? 0.35 : 0.6)
                }

                // gloss: a light sheen from the top left corner
                Rectangle {
                    anchors.fill: parent
                    visible: ExtrasState.wg_fxGloss && box.framed
                    radius: box.rad
                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0; color: "#26ffffff" }
                        GradientStop { position: 0.45; color: "#0affffff" }
                        GradientStop { position: 0.5; color: "#00ffffff" }
                        GradientStop { position: 1; color: "#10000000" }
                    }
                }

                Loader {
                    anchors.fill: parent
                    sourceComponent: card.content
                }

                // a light sweep that crosses the card now and then
                Item {
                    anchors.fill: parent
                    anchors.margins: box.rad * 0.3
                    visible: ExtrasState.wg_fxShine && box.framed
                    clip: true

                    Rectangle {
                        id: sweep

                        y: -height * 0.2
                        width: parent.width * 0.18
                        height: parent.height * 1.5
                        rotation: 18
                        opacity: 0.0
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#00ffffff" }
                            GradientStop { position: 0.5; color: "#38ffffff" }
                            GradientStop { position: 1; color: "#00ffffff" }
                        }

                        SequentialAnimation {
                            loops: Animation.Infinite
                            running: ExtrasState.wg_fxShine && box.framed
                            PauseAnimation { duration: 3200 }
                            ParallelAnimation {
                                NumberAnimation { target: sweep; property: "x"; from: -sweep.width; to: sweep.parent.width; duration: 1100; easing.type: Easing.InOutQuad }
                                SequentialAnimation {
                                    NumberAnimation { target: sweep; property: "opacity"; to: 1; duration: 250 }
                                    PauseAnimation { duration: 600 }
                                    NumberAnimation { target: sweep; property: "opacity"; to: 0; duration: 250 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
