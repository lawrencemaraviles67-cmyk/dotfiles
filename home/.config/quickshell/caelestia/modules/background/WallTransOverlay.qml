pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// The shell's wallpaper transition for a video wallpaper (mpvpaper draws above the shell's own wallpaper, so the normal transition
// cannot be seen). The new picture is revealed over the old video, then done() is signalled and the video is swapped.
// It lives in the Background layer (newest on top), so it covers the old video but stays under every visualiser, icon and widget window
// that sits in the Bottom layer, and the new mpvpaper, started after it, ends up above it.
Scope {
    id: root

    property real zoom: 1
    property string image: ""
    property bool active: false
    property bool keep: false
    property real prog: 0
    property real fxStyle: 0
    property real fxSeed: Math.random()
    property real fxAngle: 0
    property point fxOrigin: Qt.point(0.5, 0.5)
    property real hold: 1
    signal done

    readonly property var curve: {
        const presets = {ease: [0.25, 0.1, 0.25, 1], easeinout: [0.65, 0, 0.35, 1], expo: [0.16, 1, 0.3, 1], linear: [0, 0, 1, 1], overshoot: [0.34, 1.56, 0.64, 1]};
        const c = presets[ExtrasState.wtCurve] ?? [ExtrasState.wtX1, ExtrasState.wtY1, ExtrasState.wtX2, ExtrasState.wtY2];
        return c.concat([1, 1]);
    }

    // show the new picture over the old video. keepAfter: stay on screen after the transition, until release() is called
    function run(path: string, keepAfter: bool, zoomTo: real): void {
        const names = ["fade", "iris", "center", "any", "wave", "wipe", "oldtv", "glitch"];
        let k = names.indexOf(ExtrasState.wtStyle);
        if (k < 0)
            k = Math.floor(Math.random() * names.length);
        fxStyle = k;
        fxAngle = [0, Math.PI / 2, Math.PI, Math.PI * 1.5][Math.floor(Math.random() * 4)];
        fxOrigin = Qt.point(0.15 + Math.random() * 0.7, 0.15 + Math.random() * 0.7);
        fxSeed = Math.random();
        anim.stop();
        fadeOut.stop();
        zoom = zoomTo;
        keep = keepAfter;
        hold = 1;
        prog = 0;
        image = path;
        active = true;
        startT.restart();
    }

    function release(): void {
        keep = false;
        if (prog >= 1)
            fadeOut.restart();
    }

    // the picture is loaded by the time this fires, then the transition starts
    Timer {
        id: startT

        interval: 90
        onTriggered: {
            root.prog = 0;
            anim.restart();
        }
    }

    // if the picture cannot be loaded, do not leave the screen covered
    Timer {
        running: root.active
        interval: 4000 + ExtrasState.wtMs
        onTriggered: {
            if (root.prog === 0) {
                root.done();
                root.active = false;
            }
        }
    }

    NumberAnimation {
        id: anim

        target: root
        property: "prog"
        from: 0
        to: 1
        duration: ExtrasState.wtMs
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root.curve
        onFinished: {
            root.done();
            if (!root.keep)
                fadeOut.restart();
        }
    }

    NumberAnimation {
        id: fadeOut

        target: root
        property: "hold"
        from: 1
        to: 0
        duration: 350
        onFinished: root.active = false
    }

    Variants {
        model: root.active ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "caelestia-wallpaper-transition"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Image {
                id: pic

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                cache: false
                asynchronous: false
                source: root.image ? "file://" + root.image : ""
                scale: root.zoom
                opacity: root.hold
                layer.enabled: true
                layer.smooth: true
                layer.effect: ShaderEffect {
                    property real progress: root.prog
                    property real style: root.fxStyle
                    property real aspect: pic.width / Math.max(1, pic.height)
                    property real seed: root.fxSeed
                    property real soft: ExtrasState.wtSoft
                    property real angle: root.fxAngle
                    property point origin: root.fxOrigin

                    fragmentShader: Qt.resolvedUrl("transition.frag.qsb")
                }
            }
        }
    }
}
