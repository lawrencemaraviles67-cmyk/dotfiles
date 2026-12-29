import QtQuick
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

// A segmented level strip on the wallpaper. Drag, click or scroll it to change the volume or the brightness.
Item {
    id: root

    required property string kind
    property var screen: null

    readonly property bool isVol: kind === "volume"
    readonly property string side: isVol ? ExtrasState.volSide : ExtrasState.brightSide
    readonly property real along: isVol ? ExtrasState.volPos : ExtrasState.brightPos
    readonly property bool vertical: side === "left" || side === "right"
    readonly property var mon: isVol || !screen ? null : Brightness.getMonitorForScreen(screen)
    readonly property real level: isVol ? (Audio.muted ? 0 : Audio.volume) : (mon?.brightness ?? 0)
    readonly property int count: Math.round(ExtrasState.lvlBars)
    readonly property bool selected: hover.hovered || drag.pressed
    readonly property real iconBox: ExtrasState.lvlIcon * ExtrasState.lvlExpand
    readonly property real thick: Math.max(46, iconBox + 18)
    readonly property var cv: isVol ? (Audio.cava.values ?? []) : []
    property real shown: level

    visible: isVol ? ExtrasState.volViz : ExtrasState.brightViz

    Behavior on shown {
        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
    }

    Loader {
        active: root.visible && root.isVol
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

    function set(v: real): void {
        v = Math.max(0, Math.min(1, v));
        if (isVol) {
            if (Audio.muted && Audio.sink?.audio && v > 0)
                Audio.sink.audio.muted = false;
            Audio.setVolume(v);
        } else {
            mon?.setBrightness(Math.max(0.03, v));
        }
    }

    readonly property real len: Math.max(160, (vertical ? height : width) * ExtrasState.lvlLength)
    readonly property real inset: ExtrasState.lvlInset
    // centre of the strip on screen
    readonly property real cx: side === "left" ? inset + thick / 2 : side === "right" ? width - inset - thick / 2 : len / 2 + along * (width - len)
    readonly property real cy: side === "top" ? inset + thick / 2 : side === "bottom" ? height - inset - thick / 2 : len / 2 + (1 - along) * (height - len)

    Rectangle {
        id: strip

        width: root.len
        height: root.thick
        x: root.cx - width / 2
        y: root.cy - height / 2
        rotation: root.side === "left" || root.side === "right" ? -90 : 0
        radius: height / 2
        color: Qt.alpha(Colours.palette.m3surfaceContainer, root.selected ? 0.85 : 0.6)
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3primary, root.selected ? 0.55 : 0.2)
        scale: root.selected ? 1.03 : 1

        Behavior on scale {
            NumberAnimation { duration: 160; easing.type: Easing.OutBack }
        }
        Behavior on color {
            ColorAnimation { duration: 160 }
        }

        Item {
            id: iconSlot

            x: 9
            width: root.iconBox
            height: parent.height
            // the icon is never rotated sideways: counter-rotate it
            MaterialIcon {
                anchors.centerIn: parent
                rotation: -strip.rotation
                text: {
                    if (root.isVol)
                        return Audio.muted || root.level < 0.01 ? "volume_off" : root.level < 0.34 ? "volume_mute" : root.level < 0.67 ? "volume_down" : "volume_up";
                    return root.level < 0.34 ? "brightness_low" : root.level < 0.67 ? "brightness_medium" : "brightness_high";
                }
                color: Colours.palette.m3primary
                property real pt: ExtrasState.lvlIcon * 0.75 * (root.selected ? ExtrasState.lvlExpand : 1)
                fontStyle: Tokens.font.icon.size(pt).build()

                Behavior on pt {
                    NumberAnimation { duration: 180; easing.type: Easing.OutBack }
                }
            }
        }

        Item {
            id: bars

            anchors.left: iconSlot.right
            anchors.leftMargin: 8
            anchors.right: label.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height - 14

            Repeater {
                model: root.count

                Rectangle {
                    required property int index
                    readonly property real slot: bars.width / root.count
                    readonly property bool lit: (index + 0.5) / root.count <= root.shown
                    readonly property real beat: root.isVol ? (root.cv[Math.floor(index / Math.max(1, root.count) * Math.max(1, root.cv.length))] ?? 0) : 0

                    x: index * slot + slot * 0.15
                    width: slot * 0.7
                    height: bars.height * (lit ? 0.45 + 0.55 * Math.min(1, beat * 1.4 + (root.isVol ? 0.15 : 0.55)) : 0.28)
                    anchors.verticalCenter: parent.verticalCenter
                    radius: width / 2
                    color: lit ? Qt.tint(Colours.palette.m3primary, Qt.alpha(Colours.palette.m3tertiary, index / Math.max(1, root.count))) : Qt.alpha(Colours.palette.m3onSurface, 0.18)

                    Behavior on height {
                        NumberAnimation { duration: 70 }
                    }
                }
            }
        }

        Text {
            id: label

            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            text: Math.round(root.level * 100) + "%"
            color: Colours.palette.m3onSurface
            font.pixelSize: 14
            font.bold: true
            opacity: root.selected ? 1 : 0.65
        }

        HoverHandler {
            id: hover
        }

        MouseArea {
            id: drag

            property bool pressed: false

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton

            function pick(mx: real): void {
                const p = bars.mapFromItem(this, mx, 0).x;
                root.set(p / bars.width);
            }

            onPressed: m => {
                pressed = true;
                if (m.x < iconSlot.x + iconSlot.width + 4) {
                    if (root.isVol && Audio.sink?.audio)
                        Audio.sink.audio.muted = !Audio.muted;
                } else {
                    pick(m.x);
                }
            }
            onPositionChanged: m => {
                if (pressed && m.x >= iconSlot.x + iconSlot.width + 4)
                    pick(m.x);
            }
            onReleased: pressed = false
            onCanceled: pressed = false
            onWheel: w => root.set(root.level + (w.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }
}
