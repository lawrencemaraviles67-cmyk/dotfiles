pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.launcher

// A visualiser in the middle of the screen (or wherever you put it): NCS style capsules, bars, ring,
// mirrored bars and wave, and fire versions of bars, wave and ring. It is its own small window.
Scope {
    id: root

    Variants {
        model: ExtrasState.cv && !ExtrasState.ultraPerf ? Quickshell.screens : []

        PanelWindow {
            id: win

            required property var modelData
            readonly property int lz: Math.round(Number(ExtrasState.cvLayer))
            readonly property bool round: ["ring", "fireRing", "dotRing"].includes(ExtrasState.cvStyle)
            readonly property real pad: 40
            readonly property real cw: Math.round(Number(ExtrasState.cvW))
            readonly property real ch: win.round ? cw : Math.round(Number(ExtrasState.cvH))

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: cw + pad * 2
            implicitHeight: ch + pad * 2
            WlrLayershell.layer: lz <= 3 ? WlrLayer.Bottom : lz === 4 ? WlrLayer.Top : WlrLayer.Overlay
            WlrLayershell.namespace: "caelestia-centre-viz"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            anchors {
                top: true
                left: true
            }

            margins {
                left: Math.round(Number(ExtrasState.cvX) * screen.width - implicitWidth / 2)
                top: Math.round(Number(ExtrasState.cvY) * screen.height - implicitHeight / 2)
            }

            LauncherAudio {
                id: au

                active: true
            }

            // glow mode: the picture blurred twice and laid under itself, so flat shapes glow
            MultiEffect {
                anchors.fill: cv
                source: cv
                visible: ExtrasState.cvNeon
                blurEnabled: true
                blurMax: 64
                blur: 1.0
                brightness: 0.25
                saturation: 0.4
                opacity: Math.min(1, 0.55 * Number(ExtrasState.cvNeonAmt)) * cv.opacity
            }

            MultiEffect {
                anchors.fill: cv
                source: cv
                visible: ExtrasState.cvNeon
                blurEnabled: true
                blurMax: 24
                blur: 0.55
                brightness: 0.15
                opacity: Math.min(1, 0.7 * Number(ExtrasState.cvNeonAmt)) * cv.opacity
            }

            Canvas {
                id: cv

                property var sm: []
                property var embers: []
                property real t: 0
                property real spin: 0

                anchors.fill: parent
                renderTarget: Canvas.FramebufferObject
                opacity: Number(ExtrasState.cvOpacity)

                // the n smoothed bands, bass first
                function bands(n: int): var {
                    const L = au.levels;
                    const att = 0.55, rel = 1 - Math.max(0.05, Math.min(0.95, Number(ExtrasState.cvSmooth)));
                    if (sm.length !== n)
                        sm = new Array(n).fill(0);
                    for (let k = 0; k < n; k++) {
                        let v = 0;
                        if (L && L.length) {
                            const q = n <= 1 ? 0 : k / (n - 1) * (L.length - 1);
                            const a = Math.floor(q), c = Math.min(L.length - 1, a + 1);
                            v = L[a] + (L[c] - L[a]) * (q - a);
                        }
                        v = Math.min(1, v * Number(ExtrasState.cvSens));
                        sm[k] += (v - sm[k]) * (v > sm[k] ? att : rel);
                    }
                    return sm;
                }

                function themeCol(f: real, a: real): string {
                    return themeObj(f, a).toString();
                }

                function themeObj(f: real, a: real): color {
                    const p = Colours.palette;
                    const m = ExtrasState.cvColor;
                    if (m === "rainbow")
                        return Qt.hsla((f * 0.85 + t * 0.03) % 1, 0.85, 0.62, a);
                    if (m === "white")
                        return Qt.rgba(1, 1, 1, a);
                    if (m === "secondary")
                        return Qt.alpha(p.m3secondary, a);
                    if (m === "tertiary")
                        return Qt.alpha(p.m3tertiary, a);
                    if (m === "theme") {
                        const c = f < 0.5 ? Qt.tint(p.m3primary, Qt.alpha(p.m3secondary, f * 2)) : Qt.tint(p.m3secondary, Qt.alpha(p.m3tertiary, (f - 0.5) * 2));
                        return Qt.alpha(c, a);
                    }
                    return Qt.alpha(p.m3primary, a);
                }

                // core, middle and tip colours of a flame
                function flame(): var {
                    switch (ExtrasState.cvFire) {
                    case "blue":
                        return ["255,255,255", "70,170,255", "40,60,220"];
                    case "green":
                        return ["240,255,220", "90,230,90", "10,130,60"];
                    case "purple":
                        return ["255,235,255", "200,90,255", "100,30,200"];
                    case "white":
                        return ["255,255,255", "225,235,255", "150,170,210"];
                    }
                    return ["255,244,190", "255,150,30", "225,45,0"];
                }

                // a round dot; with 3D shading it is lit from the top left like a marble
                function ball(ctx, x, y, r, f, a): void {
                    const c = themeObj(f, a);
                    if (ExtrasState.cvShade) {
                        const g = ctx.createRadialGradient(x - r * 0.35, y - r * 0.4, r * 0.05, x, y, r);
                        g.addColorStop(0, Qt.lighter(c, 1.9).toString());
                        g.addColorStop(0.45, c.toString());
                        g.addColorStop(1, Qt.darker(c, 1.9).toString());
                        ctx.fillStyle = g;
                    } else
                        ctx.fillStyle = c.toString();
                    ctx.beginPath();
                    ctx.arc(x, y, Math.max(0.5, r), 0, 6.2832);
                    ctx.fill();
                }

                function tick(): void {
                    let busy = false;
                    const L = au.levels;
                    for (let i = 0; i < 64 && L && i < L.length; i += 4)
                        if (L[i] > 0.015) {
                            busy = true;
                            break;
                        }
                    const hasSm = sm.some(v => v > 0.01) || embers.length > 0;
                    if (!busy && !hasSm) {
                        if (!blank) {
                            getContext("2d").clearRect(0, 0, width, height);
                            requestPaint();
                            blank = true;
                        }
                        return;
                    }
                    blank = false;
                    t += 1 / Math.max(5, Number(ExtrasState.cvFps));
                    spin += Number(ExtrasState.cvSpin) * 0.02;
                    requestPaint();
                }

                property bool blank: false

                Timer {
                    interval: Math.round(1000 / Math.max(5, Number(ExtrasState.cvFps)))
                    repeat: true
                    running: true
                    onTriggered: cv.tick()
                }

                function capsule(ctx, x1, y1, x2, y2, w, color): void {
                    ctx.strokeStyle = color;
                    if (ExtrasState.cvShade && x1 === x2 && typeof color === "string") {
                        // a tube: light on one side, dark on the other
                        const q = Qt.color(color);
                        const g = ctx.createLinearGradient(x1 - w / 2, 0, x1 + w / 2, 0);
                        g.addColorStop(0, Qt.lighter(q, 1.8).toString());
                        g.addColorStop(0.4, q.toString());
                        g.addColorStop(1, Qt.darker(q, 2).toString());
                        ctx.strokeStyle = g;
                    }
                    ctx.lineWidth = w;
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.moveTo(x1, y1);
                    ctx.lineTo(x2, y2);
                    ctx.stroke();
                }

                // one flame tongue from (x, y) pointing along angle a, length len, base width w
                function tongue(ctx, x, y, a, len, w, seed): void {
                    const f = flame();
                    const fl = Number(ExtrasState.cvFlicker);
                    const ca = Math.cos(a), sa = Math.sin(a);
                    const px = -sa, py = ca;
                    for (let layer = 0; layer < 3; layer++) {
                        const k = [1, 0.68, 0.38][layer];
                        const L = len * k * (1 + Math.sin(t * 11 + seed * 2.7 + layer) * 0.06 * fl);
                        const W = w * [1, 0.7, 0.4][layer];
                        const sway = Math.sin(t * 7 + seed * 1.9 + layer * 0.8) * W * 0.9 * fl;
                        const ex = x + ca * L + px * sway, ey = y + sa * L + py * sway;
                        const g = ctx.createLinearGradient(x, y, x + ca * L, y + sa * L);
                        g.addColorStop(0, "rgba(" + f[[2, 1, 0][layer]] + "," + (layer === 0 ? 0.55 : 0.95) + ")");
                        g.addColorStop(0.55, "rgba(" + f[[1, 1, 0][layer]] + "," + (layer === 0 ? 0.65 : 0.85) + ")");
                        g.addColorStop(1, "rgba(" + f[[2, 2, 1][layer]] + ",0)");
                        ctx.fillStyle = g;
                        ctx.beginPath();
                        ctx.moveTo(x + px * W / 2, y + py * W / 2);
                        ctx.quadraticCurveTo(x + px * W * 0.5 + ca * L * 0.55 + px * sway * 0.4, y + py * W * 0.5 + sa * L * 0.55 + py * sway * 0.4, ex, ey);
                        ctx.quadraticCurveTo(x - px * W * 0.5 + ca * L * 0.55 + px * sway * 0.4, y - py * W * 0.5 + sa * L * 0.55 + py * sway * 0.4, x - px * W / 2, y - py * W / 2);
                        ctx.closePath();
                        ctx.fill();
                    }
                }

                function spawn(x, y, a, v): void {
                    if (!ExtrasState.cvEmbers || embers.length > 70 || Math.random() > v * 0.5)
                        return;
                    const sp = 25 + Math.random() * 45;
                    embers.push({
                        x: x,
                        y: y,
                        vx: Math.cos(a) * sp + (Math.random() - 0.5) * 18,
                        vy: Math.sin(a) * sp + (Math.random() - 0.5) * 18 - 10,
                        life: 1,
                        r: 1 + Math.random() * 2
                    });
                }

                function drawEmbers(ctx, dt): void {
                    const f = flame();
                    const keep = [];
                    for (const e of embers) {
                        e.x += e.vx * dt;
                        e.y += e.vy * dt;
                        e.life -= dt * 0.9;
                        if (e.life <= 0)
                            continue;
                        ctx.fillStyle = "rgba(" + f[e.life > 0.5 ? 0 : 1] + "," + (e.life * 0.9) + ")";
                        ctx.beginPath();
                        ctx.arc(e.x, e.y, e.r * (0.5 + e.life * 0.5), 0, 6.2832);
                        ctx.fill();
                        keep.push(e);
                    }
                    embers = keep;
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    ctx.clearRect(0, 0, width, height);
                    const pad = win.pad, W = win.cw, H = win.ch;
                    const style = ExtrasState.cvStyle;
                    const glow = Number(ExtrasState.cvGlow);
                    const thick = Number(ExtrasState.cvThick);
                    ctx.translate(pad, pad);
                    const dt = 1 / Math.max(5, Number(ExtrasState.cvFps));

                    if (style === "dotRing") {
                        const n = Math.round(Number(ExtrasState.cvBars));
                        const v = bands(Math.max(8, Math.floor(n / 2)));
                        const cx = W / 2, cy = H / 2, r0 = W * 0.27, maxLen = W * 0.22;
                        ctx.shadowColor = themeCol(0.2, 0.9);
                        ctx.shadowBlur = glow * 12;
                        for (let i = 0; i < n; i++) {
                            const f = i / n;
                            const mf = f < 0.5 ? f * 2 : (1 - f) * 2;
                            const a = f * 6.2832 + spin - 1.5708;
                            const vv = v[Math.min(v.length - 1, Math.floor(mf * (v.length - 1)))];
                            const rr = r0 + vv * maxLen;
                            ball(ctx, cx + Math.cos(a) * rr, cy + Math.sin(a) * rr, thick * (0.45 + vv * 0.7), f, 0.95);
                        }
                        return;
                    }

                    if (style === "ring" || style === "fireRing") {
                        const n = Math.round(Number(ExtrasState.cvBars));
                        const v = bands(Math.max(8, Math.floor(n / 2)));
                        const cx = W / 2, cy = H / 2, r0 = W * 0.26, maxLen = W * 0.24;
                        const bass = Math.min(1, (au.bass ?? 0) * 1.2);
                        const r = r0 * (1 + bass * 0.06);
                        if (style === "ring") {
                            ctx.shadowColor = themeCol(0.2, 0.9);
                            ctx.shadowBlur = glow * 14;
                            for (let i = 0; i < n; i++) {
                                const f = i / n;
                                const mf = f < 0.5 ? f * 2 : (1 - f) * 2;
                                const a = f * 6.2832 + spin - 1.5708;
                                const len = 3 + v[Math.min(v.length - 1, Math.floor(mf * (v.length - 1)))] * maxLen;
                                capsule(ctx, cx + Math.cos(a) * r, cy + Math.sin(a) * r, cx + Math.cos(a) * (r + len), cy + Math.sin(a) * (r + len), thick, themeCol(f, 0.95));
                            }
                            ctx.shadowBlur = 0;
                            ctx.strokeStyle = themeCol(0.5, 0.35);
                            ctx.lineWidth = 2;
                            ctx.beginPath();
                            ctx.arc(cx, cy, r - 6, 0, 6.2832);
                            ctx.stroke();
                        } else {
                            ctx.globalCompositeOperation = "lighter";
                            const g = ctx.createRadialGradient(cx, cy, r * 0.6, cx, cy, r * 1.05);
                            const f = flame();
                            g.addColorStop(0, "rgba(" + f[2] + ",0)");
                            g.addColorStop(1, "rgba(" + f[1] + "," + (0.18 + bass * 0.3) + ")");
                            ctx.fillStyle = g;
                            ctx.beginPath();
                            ctx.arc(cx, cy, r * 1.05, 0, 6.2832);
                            ctx.fill();
                            for (let i = 0; i < n; i++) {
                                const fr = i / n;
                                const mf = fr < 0.5 ? fr * 2 : (1 - fr) * 2;
                                const a = fr * 6.2832 + spin - 1.5708;
                                const vv = v[Math.min(v.length - 1, Math.floor(mf * (v.length - 1)))];
                                const len = 6 + vv * maxLen * 1.3;
                                tongue(ctx, cx + Math.cos(a) * r, cy + Math.sin(a) * r, a, len, Math.max(8, thick * 2.4), i);
                                if (i % 2 === 0)
                                    spawn(cx + Math.cos(a) * (r + len), cy + Math.sin(a) * (r + len), a, vv);
                            }
                            drawEmbers(ctx, dt);
                        }
                        return;
                    }

                    if (style === "wave" || style === "fireWave") {
                        const n = 48;
                        const v = bands(n);
                        const mid = H / 2;
                        const amp = H * 0.45;
                        if (style === "wave") {
                            ctx.shadowColor = themeCol(0.3, 0.9);
                            ctx.shadowBlur = glow * 14;
                            for (let side = -1; side <= 1; side += 2) {
                                const g = ctx.createLinearGradient(0, 0, W, 0);
                                for (let s = 0; s <= 4; s++)
                                    g.addColorStop(s / 4, themeCol(s / 4, 0.28));
                                ctx.beginPath();
                                ctx.moveTo(0, mid);
                                let py = mid;
                                for (let i = 0; i < n; i++) {
                                    const x = i / (n - 1) * W;
                                    const y = mid + side * (2 + v[i] * amp) * (0.8 + 0.2 * Math.sin(t * 3 + i * 0.5));
                                    if (i === 0)
                                        ctx.lineTo(x, y);
                                    else {
                                        const px = (i - 0.5) / (n - 1) * W;
                                        ctx.quadraticCurveTo((i - 1) / (n - 1) * W, py, px, (y + py) / 2);
                                    }
                                    py = y;
                                }
                                ctx.lineTo(W, mid);
                                ctx.closePath();
                                ctx.fillStyle = g;
                                ctx.fill();
                                const g2 = ctx.createLinearGradient(0, 0, W, 0);
                                for (let s = 0; s <= 4; s++)
                                    g2.addColorStop(s / 4, themeCol(s / 4, 1));
                                ctx.strokeStyle = g2;
                                ctx.lineWidth = Math.max(2, thick * 0.5);
                                ctx.lineJoin = "round";
                                ctx.stroke();
                            }
                        } else {
                            ctx.globalCompositeOperation = "lighter";
                            const f = flame();
                            for (let layer = 0; layer < 3; layer++) {
                                const k = [1, 0.68, 0.4][layer];
                                const g = ctx.createLinearGradient(0, H, 0, H - amp * 2 * k);
                                g.addColorStop(0, "rgba(" + f[[2, 1, 0][layer]] + "," + [0.7, 0.85, 0.95][layer] + ")");
                                g.addColorStop(1, "rgba(" + f[[2, 2, 1][layer]] + ",0)");
                                ctx.fillStyle = g;
                                ctx.beginPath();
                                ctx.moveTo(0, H);
                                for (let i = 0; i < n; i++) {
                                    const x = i / (n - 1) * W;
                                    const fl = 1 + Math.sin(t * 9 + i * 1.3 + layer * 2) * 0.12 * Number(ExtrasState.cvFlicker) + Math.sin(t * 17 + i * 0.7) * 0.06 * Number(ExtrasState.cvFlicker);
                                    const peak = (4 + v[i] * amp * 2 * k) * fl;
                                    ctx.lineTo(x - W / n / 4, H - peak * 0.55);
                                    ctx.lineTo(x, H - peak);
                                    ctx.lineTo(x + W / n / 4, H - peak * 0.55);
                                    if (layer === 0 && i % 3 === 0)
                                        spawn(x, H - peak, -1.5708, v[i]);
                                }
                                ctx.lineTo(W, H);
                                ctx.closePath();
                                ctx.fill();
                            }
                            drawEmbers(ctx, dt);
                        }
                        return;
                    }

                    // bars: ncs (symmetrical capsules), bars (from the bottom), mirror (up and down), fireBars
                    const n = Math.round(Number(ExtrasState.cvBars));
                    const sym = style === "ncs" || style === "dots" || style === "orbs";
                    const half = sym ? Math.ceil(n / 2) : n;
                    const v = bands(half);
                    const step = W / n;
                    const cap = Math.min(thick, step * 0.9);
                    const base = style === "bars" || style === "fireBars" ? H : H / 2;
                    const maxH = style === "bars" || style === "fireBars" ? H : H / 2;

                    if (style === "fireBars") {
                        ctx.globalCompositeOperation = "lighter";
                        for (let i = 0; i < n; i++) {
                            const x = step * (i + 0.5);
                            const val = v[i];
                            const len = 8 + val * maxH * 1.0;
                            tongue(ctx, x, H, -1.5708, len, Math.max(step * 1.8, 10), i);
                            if (i % 2 === 0)
                                spawn(x, H - len, -1.5708, val);
                        }
                        drawEmbers(ctx, dt);
                        return;
                    }

                    if (style === "dots" || style === "orbs") {
                        ctx.shadowColor = themeCol(0.3, 0.9);
                        ctx.shadowBlur = glow * 12;
                        const d = Math.min(thick, step * 0.92);
                        for (let i = 0; i < n; i++) {
                            const x = step * (i + 0.5);
                            const dd = Math.abs(i - (n - 1) / 2) / ((n - 1) / 2);
                            const val = v[Math.min(half - 1, Math.round(dd * (half - 1)))];
                            if (style === "orbs") {
                                ball(ctx, x, H / 2, d * (0.35 + val * 1.5) / 2 + 1, dd, 0.95);
                                continue;
                            }
                            const gap = d * 1.25;
                            const rows = Math.max(1, Math.floor(H / 2 / gap));
                            const lit = Math.max(1, Math.round(val * rows));
                            for (let j = 0; j < lit; j++) {
                                const a = 1 - 0.5 * (j / rows);
                                ball(ctx, x, H / 2 - j * gap - gap / 2, d / 2, dd, a);
                                ball(ctx, x, H / 2 + j * gap + gap / 2, d / 2, dd, a);
                            }
                        }
                        return;
                    }

                    ctx.shadowColor = themeCol(0.3, 0.9);
                    ctx.shadowBlur = glow * 14;
                    for (let i = 0; i < n; i++) {
                        const x = step * (i + 0.5);
                        let val, f;
                        if (sym) {
                            const d = Math.abs(i - (n - 1) / 2) / ((n - 1) / 2);
                            val = v[Math.min(half - 1, Math.round(d * (half - 1)))];
                            f = d;
                        } else {
                            val = v[i];
                            f = i / Math.max(1, n - 1);
                        }
                        const h = Math.max(cap / 2, val * maxH);
                        const c = themeCol(f, 0.95);
                        if (style === "bars")
                            capsule(ctx, x, base - cap / 2, x, base - h, cap, c);
                        else
                            capsule(ctx, x, base - h + cap / 2, x, base + h - cap / 2, cap, c);
                    }
                }
            }
        }
    }
}
