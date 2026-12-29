pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Caelestia.Services
import qs.services

// Whole-screen effects through Hyprland: zoom that moves with the music, night light, dimming, inverted colours, wavy and bulge.
Scope {
    id: root

    readonly property bool lua: Hypr.usingLua
    readonly property string file: Quickshell.env("HOME") + "/.cache/caelestia/desktop-extras-screen.frag"

    property real bass: 0
    property real zoomSent: 1
    property real avg: 0
    property real pulse: 0
    property real cool: 0
    property bool applied: false
    readonly property bool zoomOn: ExtrasState.screenZoom && !ExtrasState.ultraPerf
    readonly property bool animated: ExtrasState.screenWave || ExtrasState.screenNightVision || ExtrasState.screenPack !== "none"
    readonly property bool shaderOn: ExtrasState.nightLight || ExtrasState.screenDim > 0.001 || ExtrasState.screenInvert || ExtrasState.screenWave || ExtrasState.screenBulge || ExtrasState.screenVignette || ExtrasState.screenBloom || ExtrasState.screenPixel || ExtrasState.screenNightVision || ExtrasState.screenPack !== "none" || ExtrasState.blueCut > 0.001

    // is there a window on the workspace you are looking at? (for "auto hide from windows")
    readonly property int winCount: {
        const ws = Hyprland.focusedWorkspace;
        if (!ws)
            return 0;
        return Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id === ws.id).length;
    }
    Binding {
        target: ExtrasState
        property: "windowsOpen"
        value: root.winCount > 0
        when: ExtrasState.vizAutoHide
    }

    function send(cmds: var): void {
        Hypr.extras.batchMessage(cmds);
    }

    function setZoom(z: real): void {
        zoomSent = z;
        send([lua ? `eval hl.config({ cursor = { zoom_factor = ${z.toFixed(4)} } })` : `keyword cursor:zoom_factor ${z.toFixed(4)}`]);
    }

    function kelvin(k: real): var {
        const t = k / 100;
        const c = v => Math.max(0, Math.min(255, v)) / 255;
        const r = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
        const g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
        const b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
        return [c(r), c(g), c(b)];
    }

    readonly property real scrW: (Quickshell.screens[0]?.width ?? 1920) * (Quickshell.screens[0]?.devicePixelRatio ?? 1)
    readonly property real scrH: (Quickshell.screens[0]?.height ?? 1080) * (Quickshell.screens[0]?.devicePixelRatio ?? 1)

    readonly property string shader: {
        const f = v => v.toFixed(4);
        let g = "#version 300 es\nprecision highp float;\nin vec2 v_texcoord;\nuniform sampler2D tex;\nuniform float time;\nlayout(location = 0) out vec4 fragColor;\nvoid main() {\n    vec2 uv = v_texcoord;\n";
        if (ExtrasState.screenBulge)
            g += `    vec2 c = uv - 0.5;\n    float d = length(c);\n    uv = 0.5 + c * (1.0 - ${f(ExtrasState.screenBulgeAmt)} * (1.0 - smoothstep(0.0, ${f(ExtrasState.screenBulgeSize)}, d)));\n`;
        if (ExtrasState.screenWave) {
            const a = ExtrasState.screenWaveAmt * 0.012, fr = 14, sp = ExtrasState.screenWaveSpeed * 2;
            g += `    uv += vec2(${f(a)} * sin(uv.y * ${f(fr)} + time * ${f(sp)}), ${f(a * 0.6)} * sin(uv.x * ${f(fr * 0.8)} + time * ${f(sp * 1.2)}));\n`;
        }
        if (ExtrasState.screenPixel)
            g += `    vec2 cell = vec2(${f(Number(ExtrasState.screenPixelSize) / scrW)}, ${f(Number(ExtrasState.screenPixelSize) / scrH)});\n    uv = (floor(uv / cell) + 0.5) * cell;\n`;
        g += "    uv = clamp(uv, 0.0, 1.0);\n    vec4 col = texture(tex, uv);\n";
        if (ExtrasState.screenPixel && Number(ExtrasState.screenPixelLevels) > 1.5)
            g += `    col.rgb = floor(col.rgb * ${f(Number(ExtrasState.screenPixelLevels) - 1)} + 0.5) / ${f(Number(ExtrasState.screenPixelLevels) - 1)};\n`;
        if (ExtrasState.screenBloom) {
            // glow around the bright parts: two rings of samples, keeping only what is brighter than the threshold
            g += "    vec3 glow = vec3(0.0);\n    for (int i = 0; i < 8; i++) {\n        float a = 6.2831853 * float(i) / 8.0;\n        vec2 d1 = vec2(cos(a), sin(a));\n";
            g += `        glow += max(texture(tex, clamp(uv + d1 * ${f(0.004)}, 0.0, 1.0)).rgb - 0.65, 0.0);\n        glow += max(texture(tex, clamp(uv + d1 * ${f(0.011)}, 0.0, 1.0)).rgb - 0.65, 0.0);\n    }\n`;
            g += `    col.rgb += glow / 16.0 * ${f(ExtrasState.screenBloomAmt * 5)};\n`;
        }
        if (ExtrasState.screenInvert)
            g += "    col.rgb = 1.0 - col.rgb;\n";
        if (ExtrasState.screenNightVision) {
            g += `    float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));\n    lum = pow(clamp(lum * ${f(ExtrasState.screenNightVisionBoost)}, 0.0, 1.0), 0.6);\n    float grain = fract(sin(dot(v_texcoord * 900.0, vec2(12.9898, 78.233)) + time) * 43758.5453);\n    lum = clamp(lum + (grain - 0.5) * 0.12, 0.0, 1.0);\n    col.rgb = vec3(0.12, 1.0, 0.3) * lum;\n`;
        }
        if (ExtrasState.screenPack === "horror") {
            // drained colour, a sick red cast, flicker, grain, crushed corners and a heartbeat pulse
            const s = ExtrasState.screenPackAmt;
            g += `    float hl = dot(col.rgb, vec3(0.299, 0.587, 0.114));\n    col.rgb = mix(col.rgb, vec3(hl), ${f(0.65 * s)});\n    col.rgb *= vec3(1.0, ${f(1 - 0.25 * s)}, ${f(1 - 0.3 * s)});\n    col.rgb = (col.rgb - 0.5) * ${f(1 + 0.35 * s)} + 0.5 - ${f(0.08 * s)};\n`;
            g += `    float fl = 1.0 - ${f(0.18 * s)} * step(0.93, fract(sin(floor(time * 9.0) * 91.7) * 4375.5));\n    float hb = 1.0 - ${f(0.1 * s)} * pow(0.5 + 0.5 * sin(time * 2.4), 6.0);\n    float gr = fract(sin(dot(v_texcoord * 700.0, vec2(12.9898, 78.233)) + time) * 43758.5453);\n    col.rgb = col.rgb * fl * hb + (gr - 0.5) * ${f(0.10 * s)};\n    col.rgb *= 1.0 - ${f(0.85 * s)} * smoothstep(0.25, 0.8, length(v_texcoord - 0.5) * 1.5);\n`;
        }
        if (ExtrasState.screenPack === "soldier") {
            // olive tactical grade, contrast, scanlines, grain and a soft helmet vignette
            const s = ExtrasState.screenPackAmt;
            g += `    float sl = dot(col.rgb, vec3(0.299, 0.587, 0.114));\n    col.rgb = mix(col.rgb, vec3(sl), ${f(0.35 * s)}) * vec3(${f(1 - 0.12 * s)}, 1.0, ${f(1 - 0.28 * s)});\n    col.rgb = (col.rgb - 0.5) * ${f(1 + 0.25 * s)} + 0.5;\n`;
            g += `    col.rgb *= 1.0 - ${f(0.12 * s)} * (0.5 + 0.5 * sin(v_texcoord.y * 900.0));\n    float sg = fract(sin(dot(v_texcoord * 800.0, vec2(12.9898, 78.233)) + time) * 43758.5453);\n    col.rgb += (sg - 0.5) * ${f(0.06 * s)};\n    col.rgb *= 1.0 - ${f(0.5 * s)} * smoothstep(0.4, 0.95, length(v_texcoord - 0.5) * 1.5);\n`;
        }
        if (ExtrasState.nightLight) {
            const k = kelvin(ExtrasState.nightTemp);
            g += `    col.rgb *= vec3(${f(k[0])}, ${f(k[1])}, ${f(k[2])});\n`;
        }
        if (ExtrasState.blueCut > 0.001)
            g += `    col.b *= ${f(1 - ExtrasState.blueCut * 0.6)};\n    col.g *= ${f(1 - ExtrasState.blueCut * 0.12)};\n`;
        if (ExtrasState.screenVignette)
            g += `    col.rgb *= 1.0 - ${f(ExtrasState.screenVignetteAmt)} * smoothstep(0.3, 0.85, length(v_texcoord - 0.5) * 1.5);\n`;
        if (ExtrasState.screenDim > 0.001)
            g += `    col.rgb *= ${f(1 - ExtrasState.screenDim)};\n`;
        return g + "    fragColor = col;\n}\n";
    }

    function setShader(path: string): void {
        send(lua ? [`eval hl.config({ decoration = { screen_shader = "${path}" } })`] : [`keyword decoration:screen_shader ${path || "[[EMPTY]]"}`]);
    }

    function damage(v: int): void {
        send([lua ? `eval hl.config({ debug = { damage_tracking = ${v} } })` : `keyword debug:damage_tracking ${v}`]);
    }

    function apply(): void {
        if (shaderOn) {
            writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1"', "sh", file, shader];
            writer.running = true;
        } else if (applied) {
            applied = false;
            setShader("");
            damage(2);
        }
    }

    // a time based shader only moves if the screen keeps redrawing
    onShaderChanged: debounce.restart()
    Timer {
        id: debounce

        interval: 200
        onTriggered: root.apply()
    }

    Process {
        id: writer

        onExited: {
            root.applied = true;
            root.setShader("");
            root.setShader(root.file);
            root.damage(root.animated ? 0 : 2);
        }
    }

    // Hyprland's own window shadows
    property bool shadowTouched: false
    readonly property bool noWindowShadow: ExtrasState.windowShadowOff
    onNoWindowShadowChanged: {
        if (noWindowShadow)
            shadowTouched = true;
        else if (!shadowTouched)
            return;
        send([lua ? `eval hl.config({ decoration = { shadow = { enabled = ${!noWindowShadow} } } })` : `keyword decoration:shadow:enabled ${noWindowShadow ? 0 : 1}`]);
    }

    // Ultra performance: Hyprland animations, blur and shadows off, and the desktop extras stop drawing
    property bool perfTouched: false
    readonly property bool ultra: ExtrasState.ultraPerf
    readonly property string ultraLua: "eval hl.config({ general = { gaps_in = 0, gaps_out = 0, float_gaps = 0, gaps_workspaces = 0, border_size = 0 }, decoration = { rounding = 0, active_opacity = 1, inactive_opacity = 1, fullscreen_opacity = 1, dim_inactive = false, shadow = { enabled = false }, glow = { enabled = false }, blur = { enabled = false }, motion_blur = { enabled = false }, wobble = { enabled = false } }, animations = { enabled = false }, misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0, background_color = 0x000000 } })"
    function perfSend(off: bool): void {
        if (lua) {
            // on: everything stripped (no gaps, borders, rounding, blur, shadows, animations, logo). off: read your config again
            send(off ? [ultraLua] : ["reload"]);
            if (!off)
                revive.restart();
            return;
        }
        const v = off ? 0 : 1;
        if (!off)
            revive.restart();
        send(off ? ["keyword animations:enabled 0", "keyword decoration:blur:enabled 0", "keyword decoration:shadow:enabled 0", "keyword general:gaps_in 0", "keyword general:gaps_out 0", "keyword general:border_size 0", "keyword decoration:rounding 0", "keyword misc:disable_hyprland_logo 1", "keyword misc:disable_splash_rendering 1", "keyword misc:force_default_wallpaper 0", "keyword misc:background_color 0x000000"] : ["reload"]);
    }
    // a reload can run your startup commands again, and those may stop the video wallpaper.
    // Start the parallax again afterwards if it was playing.
    Timer {
        id: revive

        interval: 1800
        onTriggered: Quickshell.execDetached(["sh", "-c", "p=$(cat \"$HOME/.local/state/caelestia-mpv-parallax\" 2>/dev/null); [ -n \"$p\" ] || exit 0; qs -c caelestia ipc call parallax stop >/dev/null 2>&1; sleep 0.7; qs -c caelestia ipc call parallax set \"$p\" >/dev/null 2>&1"])
    }

    onUltraChanged: {
        if (ultra)
            perfTouched = true;
        else if (!perfTouched)
            return;
        perfSend(ultra);
    }

    onZoomOnChanged: {
        if (!zoomOn)
            setZoom(1);
    }

    Loader {
        active: root.zoomOn
        sourceComponent: ServiceRef {
            service: Audio.cava
        }
    }

    FrameAnimation {
        property real acc: 0

        running: root.zoomOn
        onTriggered: {
            const raw = Audio.cava.values ?? [];
            const n = Math.min(6, raw.length);
            let b = 0;
            for (let i = 0; i < n; i++)
                b += raw[i] / n;
            root.bass += (b - root.bass) * (b > root.bass ? 0.5 : 0.1);
            const dt = Math.min(frameTime, 0.05);
            const sens = ExtrasState.screenZoomSens;
            root.avg += (b - root.avg) * dt * 0.8;
            root.cool -= dt;
            if (root.cool <= 0 && b > 0.05 && b > root.avg * (1 + 0.9 / sens) + 0.02) {
                root.pulse = Math.min(1, 0.55 + b);
                root.cool = 0.14;
            }
            root.pulse *= Math.exp(-dt * 7);
            acc += frameTime;
            if (acc < 0.033)
                return;
            acc = 0;
            const z = 1 + (ExtrasState.screenZoomBeat ? root.pulse : Math.min(1, root.bass * 1.4 * sens)) * ExtrasState.screenZoomAmt;
            if (Math.abs(z - root.zoomSent) > 0.002)
                root.setZoom(z);
        }
    }

    Connections {
        function onConfigReloaded(): void {
            if (root.shaderOn)
                root.apply();
            if (root.zoomOn)
                root.setZoom(root.zoomSent);
            if (root.ultra)
                root.perfSend(true);
            if (root.noWindowShadow)
                root.send([root.lua ? "eval hl.config({ decoration = { shadow = { enabled = false } } })" : "keyword decoration:shadow:enabled 0"]);
        }

        target: Hypr
    }

    Component.onCompleted: {
        if (noWindowShadow) {
            shadowTouched = true;
            send([lua ? "eval hl.config({ decoration = { shadow = { enabled = false } } })" : "keyword decoration:shadow:enabled 0"]);
        }
        if (ultra) {
            perfTouched = true;
            perfSend(true);
        }
        if (shaderOn)
            apply();
    }

    Component.onDestruction: {
        if (root.applied) {
            root.setShader("");
            root.damage(2);
        }
        if (root.zoomSent !== 1)
            root.setZoom(1);
    }
}
