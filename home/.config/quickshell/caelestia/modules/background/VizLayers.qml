import QtQuick
import QtQuick.Effects
import Caelestia.Config
import qs.services
import qs.modules.launcher

// One visualiser layer: bars, wave, glow or particles. BgStack makes up to five of them.
Item {
    id: root

    required property int idx
    required property var audio

    visible: ExtrasState.vz && idx <= Math.round(ExtrasState.vzCount) && !ExtrasState.ultraPerf && !(ExtrasState.vizAutoHide && ExtrasState.windowsOpen)

    function opt(k: string, i: int): var {
        return ExtrasState[k + "_" + i];
    }

    function col(mode: string, t: real, a: real): color {
        const p = Colours.palette;
        if (mode === "rainbow")
            return Qt.hsla((t * 0.85 + audio.phase * 0.05) % 1, 0.8, 0.65, a);
        if (mode === "white")
            return Qt.rgba(1, 1, 1, a);
        if (mode === "secondary")
            return Qt.alpha(p.m3secondary, a);
        if (mode === "tertiary")
            return Qt.alpha(p.m3tertiary, a);
        if (mode === "theme") {
            const c = t < 0.5 ? Qt.tint(p.m3primary, Qt.alpha(p.m3secondary, t * 2)) : Qt.tint(p.m3secondary, Qt.alpha(p.m3tertiary, (t - 0.5) * 2));
            return Qt.alpha(c, a);
        }
        return Qt.alpha(p.m3primary, a);
    }

    // value of band k out of n, from the 64 smoothed levels
    function lv(k: int, n: int): real {
        const L = audio.levels;
        if (!L || L.length === 0)
            return 0;
        const q = n <= 1 ? 0 : k / (n - 1) * (L.length - 1);
        const a = Math.floor(q), c = Math.min(L.length - 1, a + 1);
        return L[a] + (L[c] - L[a]) * (q - a);
    }

    property var parts: [[], [], [], [], []]
    property var beatPrev: 0
    property var coolDown: [0, 0, 0, 0, 0]

    Timer {
        interval: Math.round(1000 / Math.max(5, ExtrasState.vzFps))
        repeat: true
        running: root.visible
        onTriggered: cv.tick()
    }

    // shapes glow: the picture blurred and laid under itself, so every shape gets a soft halo in its own colour
    MultiEffect {
        visible: root.opt("vzNeon", root.idx) === true
        source: cv
        width: cv.width
        height: cv.height
        scale: cv.scale
        transformOrigin: Item.TopLeft
        blurEnabled: true
        blurMax: 48
        blur: 1.0
        brightness: 0.2
        saturation: 0.3
        opacity: Math.min(1, 0.6 * Number(root.opt("vzNeonAmt", root.idx)))
    }

    MultiEffect {
        visible: root.opt("vzNeon", root.idx) === true
        source: cv
        width: cv.width
        height: cv.height
        scale: cv.scale
        transformOrigin: Item.TopLeft
        blurEnabled: true
        blurMax: 20
        blur: 0.5
        brightness: 0.12
        opacity: Math.min(1, 0.7 * Number(root.opt("vzNeonAmt", root.idx)))
    }

    Canvas {
        id: cv

        readonly property real k: Math.max(0.2, Math.min(1, ExtrasState.vzScale))
        property real lastT: 0
        property bool blank: false

        // a smaller canvas scaled up to the whole screen, which is much lighter
        width: Math.max(2, Math.round(root.width * k))
        height: Math.max(2, Math.round(root.height * k))
        scale: 1 / k
        transformOrigin: Item.TopLeft
        smooth: true
        renderTarget: Canvas.FramebufferObject

        // skips the work while it is quiet and nothing is on screen
        function tick(): void {
            let busy = false;
            const L = audio.levels;
            for (let i = 0; i < 64 && L && i < L.length; i += 4)
                if (L[i] > 0.015) {
                    busy = true;
                    break;
                }
            for (let i = 0; i < 5 && !busy; i++)
                if (root.parts[i].length > 0)
                    busy = true;
            if (!busy && blank)
                return;
            blank = !busy;
            requestPaint();
        }

        function rr(ctx, x, y, w, h, r): void {
            r = Math.max(0, Math.min(r, w / 2, h / 2));
            ctx.beginPath();
            ctx.moveTo(x + r, y);
            ctx.lineTo(x + w - r, y);
            ctx.arc(x + w - r, y + r, r, -Math.PI / 2, 0);
            ctx.lineTo(x + w, y + h - r);
            ctx.arc(x + w - r, y + h - r, r, 0, Math.PI / 2);
            ctx.lineTo(x + r, y + h);
            ctx.arc(x + r, y + h - r, r, Math.PI / 2, Math.PI);
            ctx.lineTo(x, y + r);
            ctx.arc(x + r, y + r, r, Math.PI, Math.PI * 1.5);
            ctx.closePath();
        }

        function drawBars(ctx, i, Lw, Th): void {
            const n = Math.max(4, Math.min(120, Math.round(root.opt("vzBars", i))));
            const sens = root.opt("vzSens", i), mode = root.opt("vzColor", i);
            const gs = root.opt("vzGlowStr", i), gi = root.opt("vzGlowInt", i);
            const bw = Lw / n, gap = Math.min(4 * k, bw * 0.28);
            let tot = 0;
            for (let k = 0; k < n; k++)
                tot += root.lv(k, n);
            const avg = tot / n * sens;
            if (gs > 0) {
                const a0 = ctx.globalAlpha;
                ctx.globalAlpha = a0 * Math.min(0.5, gi * 0.22);
                for (let k = 0; k < n; k++) {
                    const v = Math.min(1, root.lv(k, n) * sens);
                    const h = Math.max(3, v * Th);
                    const e = gs * 5 * cv.k;
                    ctx.fillStyle = root.col(mode, k / n, 1);
                    rr(ctx, k * bw + gap / 2 - e, -e, Math.max(1, bw - gap) + e * 2, h + e * 2, (bw - gap) / 2 + e);
                    ctx.fill();
                }
                ctx.globalAlpha = a0;
            }
            for (let k = 0; k < n; k++) {
                const v = Math.min(1, root.lv(k, n) * sens);
                const h = Math.max(3, v * Th);
                ctx.fillStyle = root.col(mode, k / n, 1);
                rr(ctx, k * bw + gap / 2, 0, Math.max(1, bw - gap), h, (bw - gap) / 2);
                ctx.fill();
            }
        }

        // levels: every bar is a stack of separate blocks, lit up to the level (like an LED meter)
        function drawLevels(ctx, i, Lw, Th): void {
            const n = Math.max(4, Math.min(120, Math.round(root.opt("vzBars", i))));
            const S = Math.max(3, Math.min(40, Math.round(root.opt("vzSegs", i))));
            const sens = root.opt("vzSens", i), mode = root.opt("vzColor", i);
            const bw = Lw / n, gap = Math.min(4 * k, bw * 0.28), sg = Math.max(1, 2 * k);
            const bh = Math.max(1, (Th - sg * (S - 1)) / S);
            for (let c = 0; c < n; c++) {
                const lit = Math.ceil(Math.min(1, root.lv(c, n) * sens) * S - 0.001);
                for (let j = 0; j < S; j++) {
                    ctx.fillStyle = root.col(mode, j / S, j < lit ? 1 : 0.07);
                    rr(ctx, c * bw + gap / 2, j * (bh + sg), Math.max(1, bw - gap), bh, Math.min(3 * k, bh / 2));
                    ctx.fill();
                }
            }
        }

        // dots: every column is a stack of round dots that rises with the level
        function drawDots(ctx, i, Lw, Th): void {
            const n = Math.max(4, Math.min(120, Math.round(root.opt("vzBars", i))));
            const S = Math.max(3, Math.min(40, Math.round(root.opt("vzSegs", i))));
            const sens = root.opt("vzSens", i), mode = root.opt("vzColor", i);
            const bw = Lw / n, pitch = Th / S, r = Math.max(1, Math.min(bw, pitch) * 0.36);
            for (let c = 0; c < n; c++) {
                const lit = Math.ceil(Math.min(1, root.lv(c, n) * sens) * S - 0.001);
                for (let j = 0; j < S; j++) {
                    ctx.fillStyle = root.col(mode, j / S, j < lit ? 1 : 0.07);
                    ctx.beginPath();
                    ctx.arc((c + 0.5) * bw, (j + 0.5) * pitch, r, 0, 6.2832);
                    ctx.fill();
                }
            }
        }

        function drawWave(ctx, i, Lw, Th): void {
            const n = 56;
            const sens = root.opt("vzSens", i), mode = root.opt("vzColor", i);
            const gs = root.opt("vzGlowStr", i), gi = root.opt("vzGlowInt", i);
            const pts = [];
            let tot = 0;
            for (let k = 0; k < n; k++) {
                const v = Math.min(1, root.lv(k, n) * sens);
                tot += v;
                pts.push([k / (n - 1) * Lw, 2 + v * Th]);
            }
            const g = ctx.createLinearGradient(0, 0, Lw, 0);
            g.addColorStop(0, root.col(mode, 0, 0.55));
            g.addColorStop(0.5, root.col(mode, 0.5, 0.55));
            g.addColorStop(1, root.col(mode, 1, 0.55));
            const path = () => {
                ctx.beginPath();
                ctx.moveTo(0, pts[0][1]);
                for (let k = 1; k < n - 1; k++)
                    ctx.quadraticCurveTo(pts[k][0], pts[k][1], (pts[k][0] + pts[k + 1][0]) / 2, (pts[k][1] + pts[k + 1][1]) / 2);
                ctx.lineTo(Lw, pts[n - 1][1]);
            };
            path();
            ctx.lineTo(Lw, 0);
            ctx.lineTo(0, 0);
            ctx.closePath();
            ctx.fillStyle = g;
            ctx.fill();
            if (gs > 0) {
                const a0 = ctx.globalAlpha;
                ctx.strokeStyle = root.col(mode, 0.5, 1);
                ctx.lineJoin = "round";
                for (const w of [(3 + gs * 14) * cv.k, (3 + gs * 6) * cv.k]) {
                    ctx.globalAlpha = a0 * Math.min(0.4, gi * 0.16);
                    ctx.lineWidth = w;
                    path();
                    ctx.stroke();
                }
                ctx.globalAlpha = a0;
            }
            path();
            const g2 = ctx.createLinearGradient(0, 0, Lw, 0);
            g2.addColorStop(0, root.col(mode, 0, 1));
            g2.addColorStop(0.5, root.col(mode, 0.5, 1));
            g2.addColorStop(1, root.col(mode, 1, 1));
            ctx.strokeStyle = g2;
            ctx.lineWidth = 3 * cv.k;
            ctx.lineJoin = "round";
            ctx.stroke();
        }

        function drawGlow(ctx, i, Lw, Th): void {
            const n = 14;
            const sens = root.opt("vzSens", i), mode = root.opt("vzColor", i);
            const gs = root.opt("vzGlowStr", i), gi = root.opt("vzGlowInt", i);
            let tot = 0;
            for (let k = 0; k < n; k++)
                tot += Math.min(1, root.lv(k * 3, 64) * sens);
            const avg = tot / n;
            const band = ctx.createLinearGradient(0, 0, 0, Th * (0.35 + avg * 0.9) * (0.5 + gs * 0.5));
            band.addColorStop(0, root.col(mode, 0.5, Math.min(1, (0.25 + avg) * gi)));
            band.addColorStop(1, root.col(mode, 0.5, 0));
            ctx.fillStyle = band;
            ctx.fillRect(0, 0, Lw, Th * 2);
            for (let k = 0; k < n; k++) {
                const v = Math.min(1, root.lv(k * 3, 64) * sens);
                const x = (k + 0.5) / n * Lw;
                const r = Th * (0.45 + v * 1.1) * (0.5 + gs * 0.6);
                const g = ctx.createRadialGradient(x, 0, 0, x, 0, r);
                g.addColorStop(0, root.col(mode, k / n, Math.min(1, v * gi * 1.2)));
                g.addColorStop(1, root.col(mode, k / n, 0));
                ctx.fillStyle = g;
                ctx.fillRect(x - r, -r, r * 2, r * 2);
            }
        }

        function spawn(ctx, i, W, H, lvl, big): void {
            const list = root.parts[i - 1];
            const origin = root.opt("vzPOrigin", i), side = root.opt("vzSide", i);
            const speed = root.opt("vzPSpeed", i), size = root.opt("vzPSize", i);
            let shape = root.opt("vzPShape", i);
            if (shape === "all")
                shape = ["circle", "gradcircle", "square", "gradsquare", "material"][Math.floor(Math.random() * 5)];
            const p = {t: Math.random(), shape: shape, rot: Math.random() * 6.28, vr: (Math.random() - 0.5) * 2.2, life: 0, max: 1.6 + Math.random() * 2.2};
            let x, y, dx, dy;
            if (origin === "center" || origin === "ring") {
                const a = Math.random() * 6.2832;
                const r = origin === "ring" ? Math.min(W, H) * 0.18 : 6 * k;
                x = W / 2 + Math.cos(a) * r;
                y = H / 2 + Math.sin(a) * r;
                dx = Math.cos(a);
                dy = Math.sin(a);
            } else {
                const u = Math.random();
                if (side === "bottom") { x = u * W; y = H; dx = (Math.random() - 0.5) * 0.4; dy = -1; }
                else if (side === "top") { x = u * W; y = 0; dx = (Math.random() - 0.5) * 0.4; dy = 1; }
                else if (side === "left") { x = 0; y = u * H; dx = 1; dy = (Math.random() - 0.5) * 0.4; }
                else { x = W; y = u * H; dx = -1; dy = (Math.random() - 0.5) * 0.4; }
            }
            const sp = (40 + Math.random() * 90) * speed * k * (0.4 + lvl * 1.4) * (big ? 1.6 : 1);
            p.x = x; p.y = y; p.vx = dx * sp; p.vy = dy * sp;
            p.s = size * k * (0.5 + Math.random() * 0.9) * (big ? 1.3 : 1);
            if (shape === "material") {
                p.lobes = 4 + Math.floor(Math.random() * 6);
                p.amp = 0.14 + Math.random() * 0.2;
            }
            list.push(p);
        }

        function drawParticles(ctx, i, W, H, dt): void {
            const list = root.parts[i - 1];
            const sens = root.opt("vzSens", i), mode = root.opt("vzColor", i);
            const maxN = Math.round(root.opt("vzPCount", i));
            const gs = root.opt("vzPGlowSens", i), gi = root.opt("vzGlowInt", i);
            const op = root.opt("vzOpacity", i);
            let tot = 0;
            for (let k = 0; k < 24; k++)
                tot += root.lv(k, 64);
            const lvl = Math.min(1, tot / 24 * sens * 1.4);
            const rate = maxN / 2.6 * (0.15 + lvl * 1.6);
            let want = rate * dt + (list.acc ?? 0);
            while (want >= 1 && list.length < maxN) {
                spawn(ctx, i, W, H, lvl, false);
                want -= 1;
            }
            list.acc = want % 1;
            if (audio.beat * sens > 0.55 && root.coolDown[i - 1] <= 0) {
                const burst = Math.ceil(maxN * 0.12);
                for (let k = 0; k < burst && list.length < maxN; k++)
                    spawn(ctx, i, W, H, lvl, true);
                root.coolDown[i - 1] = 0.18;
            }
            root.coolDown[i - 1] -= dt;
            for (let k = list.length - 1; k >= 0; k--) {
                const p = list[k];
                p.life += dt;
                if (p.life >= p.max) {
                    list.splice(k, 1);
                    continue;
                }
                p.x += p.vx * dt;
                p.y += p.vy * dt;
                p.rot += p.vr * dt;
                const f = p.life / p.max;
                const a = Math.sin(f * Math.PI) * op;
                const s = p.s * (0.55 + lvl * 0.9) * (1 - f * 0.4);
                ctx.save();
                ctx.translate(p.x, p.y);
                ctx.rotate(p.rot);
                if (gs > 0) {
                    // a cheap halo instead of a real blur
                    ctx.fillStyle = root.col(mode, p.t, a * Math.min(0.5, 0.12 * gi * (1 + gs * lvl)));
                    ctx.beginPath();
                    ctx.arc(0, 0, s * (1.7 + gs * lvl * 0.9), 0, 6.2832);
                    ctx.fill();
                }
                if (p.shape === "circle") {
                    ctx.fillStyle = root.col(mode, p.t, a);
                    ctx.beginPath();
                    ctx.arc(0, 0, s, 0, 6.2832);
                    ctx.fill();
                } else if (p.shape === "gradcircle") {
                    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, s * 1.6);
                    g.addColorStop(0, root.col(mode, p.t, a));
                    g.addColorStop(1, root.col(mode, p.t, 0));
                    ctx.fillStyle = g;
                    ctx.beginPath();
                    ctx.arc(0, 0, s * 1.6, 0, 6.2832);
                    ctx.fill();
                } else if (p.shape === "square") {
                    ctx.fillStyle = root.col(mode, p.t, a);
                    ctx.fillRect(-s, -s, s * 2, s * 2);
                } else if (p.shape === "gradsquare") {
                    const g = ctx.createLinearGradient(-s, -s, s, s);
                    g.addColorStop(0, root.col(mode, p.t, a));
                    g.addColorStop(1, root.col(mode, (p.t + 0.3) % 1, a * 0.15));
                    ctx.fillStyle = g;
                    ctx.fillRect(-s, -s, s * 2, s * 2);
                } else {
                    ctx.fillStyle = root.col(mode, p.t, a);
                    ctx.beginPath();
                    for (let m = 0; m <= 28; m++) {
                        const th = m / 28 * 6.2832;
                        const r = s * (1 + p.amp * Math.cos(th * p.lobes));
                        if (m === 0)
                            ctx.moveTo(r, 0);
                        else
                            ctx.lineTo(Math.cos(th) * r, Math.sin(th) * r);
                    }
                    ctx.closePath();
                    ctx.fill();
                }
                ctx.restore();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            const W = width, H = height;
            ctx.reset();
            ctx.clearRect(0, 0, W, H);
            const now = Date.now() / 1000;
            const dt = Math.min(0.06, lastT > 0 ? now - lastT : 0.016);
            lastT = now;
            for (let i = root.idx; i <= root.idx; i++) {
                const type = root.opt("vzType", i);
                const op = root.opt("vzOpacity", i);
                ctx.save();
                ctx.globalAlpha = op;
                if (type === "particles") {
                    ctx.globalAlpha = 1;
                    drawParticles(ctx, i, W, H, dt);
                } else {
                    const side = root.opt("vzSide", i);
                    const vertical = side === "left" || side === "right";
                    const Th = Math.round((vertical ? W : H) * root.opt("vzSize", i));
                    let Lw = W;
                    if (side === "bottom") {
                        ctx.translate(0, H);
                        ctx.scale(1, -1);
                    } else if (side === "left") {
                        ctx.translate(0, H);
                        ctx.rotate(-Math.PI / 2);
                        Lw = H;
                    } else if (side === "right") {
                        ctx.translate(W, 0);
                        ctx.rotate(Math.PI / 2);
                        Lw = H;
                    }
                    if (type === "bars")
                        drawBars(ctx, i, Lw, Th);
                    else if (type === "levels")
                        drawLevels(ctx, i, Lw, Th);
                    else if (type === "dots")
                        drawDots(ctx, i, Lw, Th);
                    else if (type === "wave")
                        drawWave(ctx, i, Lw, Th);
                    else
                        drawGlow(ctx, i, Lw, Th);
                }
                ctx.restore();
            }
        }
    }
}
