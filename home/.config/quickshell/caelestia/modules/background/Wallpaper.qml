pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.filedialog
import qs.components.images
import qs.services
import qs.utils

Item {
    id: root

    property string source: Wallpapers.current
    property CachingImage current
    property bool completed
// >>> desktop-extras

    WallParallax {
        target: root
    }
    WallPixel {
        target: root
    }

// <<< desktop-extras

    onSourceChanged: {
        if (!source)
            current = null;
        else
            current = imgComp.createObject(this, {
                path: source
            });
    }

    Component.onCompleted: {
        if (source)
            Qt.callLater(() => {
                current = imgComp.createObject(this, {
                    path: source
                });
                completed = true;
            });
    }

    Loader {
        asynchronous: true
        anchors.fill: parent

        active: root.completed && !root.source

        sourceComponent: StyledRect {
            color: Colours.palette.m3surfaceContainer

            Row {
                anchors.centerIn: parent
                spacing: Tokens.spacing.largeIncreased

                MaterialIcon {
                    text: "sentiment_stressed"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(5).build()
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: Tr.tr("Wallpaper missing?")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.builders.large.size(28 * 2).weight(Font.Bold).build()
                    }

                    StyledRect {
                        implicitWidth: selectWallText.implicitWidth + Tokens.padding.extraLargeIncreased
                        implicitHeight: selectWallText.implicitHeight + Tokens.padding.small

                        radius: Tokens.rounding.full
                        color: Colours.palette.m3primary

                        FileDialog {
                            id: dialog

                            title: Tr.tr("Select a wallpaper")
                            filterLabel: Tr.tr("Image files")
                            filters: Images.validImageExtensions
                            onAccepted: path => Wallpapers.setWallpaper(path)
                        }

                        StateLayer {
                            radius: parent.radius
                            color: Colours.palette.m3onPrimary
                            onClicked: dialog.open()
                        }

                        StyledText {
                            id: selectWallText

                            anchors.centerIn: parent

                            text: Tr.tr("Set it now!")
                            color: Colours.palette.m3onPrimary
                            font: Tokens.font.body.large
                        }
                    }
                }
            }
        }
    }

    Component {
        id: imgComp

        CachingImage {
            id: img

            anchors.fill: parent

// >>> desktop-extras

            property bool fx: false
            property real prog: 0
            property real fxStyle: 0
            property real fxSeed: Math.random()
            property real fxAngle: 0
            property point fxOrigin: Qt.point(0.5, 0.5)
            readonly property var fxCurve: {
                const presets = {ease: [0.25, 0.1, 0.25, 1], easeinout: [0.65, 0, 0.35, 1], expo: [0.16, 1, 0.3, 1], linear: [0, 0, 1, 1], overshoot: [0.34, 1.56, 0.64, 1]};
                const c = presets[ExtrasState.wtCurve] ?? [ExtrasState.wtX1, ExtrasState.wtY1, ExtrasState.wtX2, ExtrasState.wtY2];
                return c.concat([1, 1]);
            }

            Component.onCompleted: {
                fx = ExtrasState.wtOn && root.completed && !ExtrasState.ultraPerf;
                const names = ["fade", "iris", "center", "any", "wave", "wipe", "oldtv", "glitch"];
                let k = names.indexOf(ExtrasState.wtStyle);
                if (k < 0)
                    k = Math.floor(Math.random() * names.length);
                fxStyle = k;
                fxAngle = [0, Math.PI / 2, Math.PI, Math.PI * 1.5][Math.floor(Math.random() * 4)];
                fxOrigin = Qt.point(0.15 + Math.random() * 0.7, 0.15 + Math.random() * 0.7);
            }

            layer.enabled: fx && prog < 1
            layer.smooth: true
            layer.effect: ShaderEffect {
                property real progress: img.prog
                property real style: img.fxStyle
                property real aspect: img.width / Math.max(1, img.height)
                property real seed: img.fxSeed
                property real soft: ExtrasState.wtSoft
                property real angle: img.fxAngle
                property point origin: img.fxOrigin

                fragmentShader: Qt.resolvedUrl("transition.frag.qsb")
            }

            NumberAnimation {
                id: wtAnim

                target: img
                property: "prog"
                from: 0
                to: 1
                duration: ExtrasState.wtMs
                easing.type: Easing.BezierSpline
                easing.bezierCurve: img.fxCurve
            }

// <<< desktop-extras
            opacity: img.fx ? 1 : 0 // desktop-extras-was:            opacity: 0

            onStatusChanged: {
                if (status === Image.Ready)
                    if (img.fx) wtAnim.restart(); else anim.start(); // desktop-extras-was:                    anim.start();
            }

            Anim on opacity {
                id: anim

                type: Anim.SlowEffects
                running: false
                from: 0
                to: 1
            }

            Timer {
                running: root.current !== img && root.current?.status === Image.Ready
                interval: img.fx ? ExtrasState.wtMs + 150 : anim.duration // desktop-extras-was:                interval: anim.duration
                onTriggered: img.destroy()
            }
        }
    }
}
