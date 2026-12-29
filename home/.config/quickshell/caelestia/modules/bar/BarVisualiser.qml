pragma ComponentBehavior: Bound

import QtQuick
// >>> desktop-extras
import QtQuick.Effects
// <<< desktop-extras
import Caelestia.Config
import Caelestia.Services
import qs.services

Rectangle {
    id: root

    readonly property int n: BarVisualiserState.count
    readonly property int line: BarVisualiserState.px
    readonly property int gap: BarVisualiserState.gap
    readonly property int pad: Tokens.padding.medium

    visible: BarVisualiserState.enabled
    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: n * line + (n - 1) * gap + pad * 2
    radius: width / 2
    color: Colours.tPalette.m3surfaceContainer

// >>> desktop-extras
    MultiEffect {
        anchors.fill: parent
        source: vizLoader
        visible: ExtrasState.barVizNeon && root.visible
        blurEnabled: true
        blurMax: 48
        blur: 1.0
        brightness: 0.2
        saturation: 0.3
        opacity: Math.min(1, 0.6 * Number(ExtrasState.barVizNeonAmt))
    }

    MultiEffect {
        anchors.fill: parent
        source: vizLoader
        visible: ExtrasState.barVizNeon && root.visible
        blurEnabled: true
        blurMax: 20
        blur: 0.5
        brightness: 0.12
        opacity: Math.min(1, 0.7 * Number(ExtrasState.barVizNeonAmt))
    }

// <<< desktop-extras
    Loader {
        anchors.fill: parent
// >>> desktop-extras
        id: vizLoader
// <<< desktop-extras
        active: root.visible

        sourceComponent: Item {
            id: viz

            opacity: BarVisualiserState.barOpacity

            ServiceRef {
                service: Audio.cava
            }

            Repeater {
                model: root.n

                Rectangle {
                    required property int index

                    // mirrored: bass in the middle, highs toward both ends
                    readonly property real pos: BarVisualiserState.mirror ? Math.abs((index + 0.5) / root.n * 2 - 1) : 1 - (index + 0.5) / root.n
                    readonly property var values: Audio.cava.values
                    readonly property real level: {
                        if (!values || values.length === 0)
                            return 0;
                        const v = values[Math.min(values.length - 1, Math.floor(pos * values.length))];
                        return Math.max(0, Math.min(1, v || 0));
                    }

                    x: (viz.width - width) / 2
                    y: root.pad + index * (root.line + root.gap)
                    height: root.line
                    width: height + (ExtrasState.barVizLevels ? Math.round(level * ExtrasState.barVizSegs) / ExtrasState.barVizSegs : level) * Math.max(0, viz.width * BarVisualiserState.size - height) // desktop-extras-was:                    width: height + level * Math.max(0, viz.width * BarVisualiserState.size - height)
                    radius: height / 2; clip: ExtrasState.barVizLevels // desktop-extras-was:                    radius: height / 2
                    color: Colours.palette.m3primary

// >>> desktop-extras
                    Repeater {
                        model: ExtrasState.barVizLevels ? Math.max(0, Math.round(ExtrasState.barVizSegs) - 1) * 2 : 0

                        Rectangle {
                            required property int index
                            readonly property real reach: parent.height / 2 + (Math.floor(index / 2) + 1) * Math.max(0, viz.width * BarVisualiserState.size - parent.height) / (2 * ExtrasState.barVizSegs)

                            x: parent.width / 2 + (index % 2 ? reach : -reach) - width / 2
                            width: 2
                            height: parent.height
                            color: Colours.tPalette.m3surfaceContainer
                        }
                    }

// <<< desktop-extras
                    Behavior on width {
                        NumberAnimation {
                            duration: 110
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }
}
