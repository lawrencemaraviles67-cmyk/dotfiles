pragma ComponentBehavior: Bound

import QtQuick
import qs.services

// Weather theming for the weather tab: a sky drawn behind the cards.
// Theme 1: sunshine when it is hot, snow in winter, cumulus clouds when it is cloudy, stars on a clear night.
// Theme 2: rain, and storms with lightning.
Item {
    id: root

    readonly property int code: Weather.cc ? Number(Weather.cc.weatherCode) : -1
    readonly property real temp: Weather.cc ? Number(Weather.cc.tempC) : 20
    readonly property bool day: Weather.cc ? Number(Weather.cc.isDay) !== 0 : true
    readonly property bool south: parseFloat((Weather.loc || "0").split(",")[0]) < 0
    readonly property bool winter: {
        const m = new Date().getMonth();
        return south ? (m >= 5 && m <= 7) : (m === 11 || m <= 1);
    }

    // what the sky looks like right now
    readonly property string detected: {
        const c = code;
        if (c === 95 || c === 96 || c === 99)
            return "storm";
        if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82))
            return "rain";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86)
            return "snow";
        if (c >= 0 && temp >= ExtrasState.wxHot && (c <= 2))
            return "sun";
        if (ExtrasState.wxSeason && winter && temp < ExtrasState.wxHot)
            return "snow";
        if (c === 2 || c === 3 || c === 45 || c === 48)
            return "cloud";
        if (c < 0)
            return "";
        return day ? "sun" : "night";
    }
    readonly property string picked: ExtrasState.wxForce !== "auto" ? ExtrasState.wxForce : detected
    readonly property bool rainy: picked === "rain" || picked === "storm"
    // theme 2 draws the rain, theme 1 draws the rest. A rainy sky without theme 2 shows clouds.
    readonly property string kind: rainy ? (ExtrasState.wxRain ? picked : (ExtrasState.wxTheme ? "cloud" : "")) : (ExtrasState.wxTheme ? picked : "")

    property real k: ExtrasState.wxIntensity
    property real t: 0
    property real flash: 0
    property real nextBolt: 3
    property var bolt: []
    property var flakes: []
    property var drops: []
    property var clouds: []
    property var stars: []

    visible: kind !== ""
    clip: true

    function reseed(): void {
        const w = Math.max(100, width), h = Math.max(100, height);
        const f = [], d = [], c = [], s = [];
        for (let i = 0; i < Math.round(110 * k); i++)
            f.push({x: Math.random() * w, y: Math.random() * h, r: 1.5 + Math.random() * 3.2, v: 18 + Math.random() * 40, ph: Math.random() * 6.28, dr: 8 + Math.random() * 18});
        for (let i = 0; i < Math.round(170 * k); i++)
            d.push({x: Math.random() * w * 1.2, y: Math.random() * h, l: 10 + Math.random() * 18, v: 520 + Math.random() * 380, a: 0.25 + Math.random() * 0.4});
        for (let i = 0; i < 6; i++)
            c.push({x: Math.random() * w, y: h * (0.05 + Math.random() * 0.45), s: 0.7 + Math.random() * 0.9, v: 6 + Math.random() * 14, a: 0.5 + Math.random() * 0.3});
        for (let i = 0; i < 70; i++)
            s.push({x: Math.random() * w, y: Math.random() * h * 0.7, r: 0.6 + Math.random() * 1.4, ph: Math.random() * 6.28});
        flakes = f;
        drops = d;
        clouds = c;
        stars = s;
    }

    onKChanged: reseed()
    onWidthChanged: reseed()
    onHeightChanged: reseed()
    Component.onCompleted: reseed()

    function cloud(ctx, x, y, s, a, dark): void {
        // a flat bottomed cumulus: a row of big puffs with smaller ones on top
        const puffs = [[0, 0, 46], [58, -10, 58], [122, -4, 50], [176, 6, 38], [30, -34, 40], [88, -50, 50], [140, -32, 38]];
        for (const p of puffs) {
            const px = x + p[0] * s, py = y + p[1] * s, r = p[2] * s;
            const g = ctx.createRadialGradient(px, py - r * 0.35, r * 0.1, px, py, r);
            const top = dark ? "rgba(150,160,175," : "rgba(255,255,255,";
            const bot = dark ? "rgba(90,98,112," : "rgba(205,215,230,";
            g.addColorStop(0, top + a + ")");
            g.addColorStop(0.75, bot + (a * 0.9) + ")");
            g.addColorStop(1, bot + "0)");
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(px, py, r, 0, 6.2832);
            ctx.fill();
        }
    }

    FrameAnimation {
        running: root.visible && root.kind !== ""
        onTriggered: {
            const dt = Math.min(0.05, frameTime);
            root.t += dt;
            const w = root.width, h = root.height;
            for (const f of root.flakes) {
                f.y += f.v * dt;
                f.x += Math.sin(root.t + f.ph) * f.dr * dt;
                if (f.y > h + 6) {
                    f.y = -6;
                    f.x = Math.random() * w;
                }
            }
            for (const d of root.drops) {
                d.y += d.v * dt;
                d.x -= d.v * 0.18 * dt;
                if (d.y > h + 20 || d.x < -30) {
                    d.y = -20;
                    d.x = Math.random() * w * 1.2;
                }
            }
            for (const c of root.clouds) {
                c.x += c.v * dt * (root.kind === "storm" ? 2 : 1);
                if (c.x > w + 60)
                    c.x = -260 * c.s;
            }
            if (root.kind === "storm") {
                root.nextBolt -= dt;
                if (root.nextBolt <= 0) {
                    root.nextBolt = 2.5 + Math.random() * 5;
                    root.flash = 1;
                    let x = w * (0.2 + Math.random() * 0.6), y = 0;
                    const b = [[x, y]];
                    while (y < h * 0.7) {
                        y += 20 + Math.random() * 30;
                        x += (Math.random() - 0.5) * 50;
                        b.push([x, y]);
                    }
                    root.bolt = b;
                }
                root.flash = Math.max(0, root.flash - dt * 2.6);
            }
            cv.requestPaint();
        }
    }

    Canvas {
        id: cv

        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height, k = root.kind, I = ExtrasState.wxIntensity;
            if (k === "")
                return;

            // a tint of the sky colour over the whole tab
            if (ExtrasState.wxTint) {
                const g = ctx.createLinearGradient(0, 0, 0, h);
                const col = {sun: ["255,196,90,0.30", "255,140,60,0.05"], snow: ["190,215,255,0.28", "230,240,255,0.05"], cloud: ["150,170,200,0.26", "120,135,160,0.04"], rain: ["70,95,135,0.34", "40,60,90,0.08"], storm: ["35,45,70,0.46", "20,26,44,0.12"], night: ["20,30,80,0.38", "10,14,40,0.06"]}[k];
                g.addColorStop(0, "rgba(" + col[0] + ")");
                g.addColorStop(1, "rgba(" + col[1] + ")");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, w, h);
            }

            if (k === "sun") {
                const sx = w * 0.84, sy = h * 0.17, pulse = 1 + Math.sin(root.t * 1.4) * 0.04;
                let g = ctx.createRadialGradient(sx, sy, 10, sx, sy, 340 * pulse * I);
                g.addColorStop(0, "rgba(255,220,120,0.55)");
                g.addColorStop(0.35, "rgba(255,170,70,0.20)");
                g.addColorStop(1, "rgba(255,150,50,0)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, w, h);
                ctx.save();
                ctx.translate(sx, sy);
                ctx.rotate(root.t * 0.12);
                for (let i = 0; i < 16; i++) {
                    ctx.rotate(6.2832 / 16);
                    const len = (i % 2 ? 150 : 220) * I * pulse;
                    const rg = ctx.createLinearGradient(0, 0, len, 0);
                    rg.addColorStop(0, "rgba(255,225,130,0.34)");
                    rg.addColorStop(1, "rgba(255,200,90,0)");
                    ctx.fillStyle = rg;
                    ctx.beginPath();
                    ctx.moveTo(46, -7);
                    ctx.lineTo(len, -2);
                    ctx.lineTo(len, 2);
                    ctx.lineTo(46, 7);
                    ctx.closePath();
                    ctx.fill();
                }
                ctx.restore();
                g = ctx.createRadialGradient(sx - 8, sy - 8, 4, sx, sy, 48);
                g.addColorStop(0, "rgba(255,250,215,0.95)");
                g.addColorStop(1, "rgba(255,196,80,0.85)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(sx, sy, 46, 0, 6.2832);
                ctx.fill();
                // heat shimmer: faint lines that rise
                ctx.strokeStyle = "rgba(255,220,160,0.07)";
                ctx.lineWidth = 2;
                for (let i = 0; i < 7; i++) {
                    ctx.beginPath();
                    const bx = w * (0.1 + i * 0.13);
                    for (let y = h; y > h * 0.55; y -= 8)
                        ctx.lineTo(bx + Math.sin(y * 0.05 + root.t * 2 + i) * 6, y);
                    ctx.stroke();
                }
            }

            if (k === "night") {
                for (const s of root.stars) {
                    ctx.fillStyle = "rgba(255,255,255," + (0.35 + 0.4 * Math.sin(root.t * 1.6 + s.ph)) + ")";
                    ctx.beginPath();
                    ctx.arc(s.x, s.y, s.r, 0, 6.2832);
                    ctx.fill();
                }
                const mx = w * 0.85, my = h * 0.16;
                ctx.fillStyle = "rgba(235,238,255,0.9)";
                ctx.beginPath();
                ctx.arc(mx, my, 34, 0, 6.2832);
                ctx.fill();
                ctx.fillStyle = "rgba(25,32,70,0.95)";
                ctx.beginPath();
                ctx.arc(mx + 14, my - 6, 30, 0, 6.2832);
                ctx.fill();
            }

            if (k === "cloud" || k === "rain" || k === "storm" || k === "snow") {
                const dark = k === "rain" || k === "storm";
                const count = k === "cloud" ? root.clouds.length : (k === "snow" ? 3 : 5);
                for (let i = 0; i < count; i++) {
                    const c = root.clouds[i];
                    root.cloud(ctx, c.x, c.y, c.s * (k === "cloud" ? 1 : 0.9) * Math.min(1.4, I), c.a * (dark ? 0.9 : (k === "snow" ? 0.45 : 1)), dark);
                }
            }

            if (k === "snow") {
                ctx.fillStyle = "rgba(255,255,255,0.85)";
                for (const f of root.flakes) {
                    ctx.beginPath();
                    ctx.arc(f.x, f.y, f.r, 0, 6.2832);
                    ctx.fill();
                }
                // a little snow settled along the bottom
                const g = ctx.createLinearGradient(0, h - 26, 0, h);
                g.addColorStop(0, "rgba(255,255,255,0)");
                g.addColorStop(1, "rgba(255,255,255,0.35)");
                ctx.fillStyle = g;
                ctx.fillRect(0, h - 26, w, 26);
            }

            if (k === "rain" || k === "storm") {
                ctx.lineWidth = 1.4;
                const n = k === "storm" ? root.drops.length : Math.round(root.drops.length * 0.8);
                for (let i = 0; i < n; i++) {
                    const d = root.drops[i];
                    ctx.strokeStyle = "rgba(190,215,255," + d.a + ")";
                    ctx.beginPath();
                    ctx.moveTo(d.x, d.y);
                    ctx.lineTo(d.x + d.l * 0.18, d.y - d.l);
                    ctx.stroke();
                }
                if (k === "storm" && root.flash > 0) {
                    ctx.fillStyle = "rgba(235,240,255," + (root.flash * 0.35) + ")";
                    ctx.fillRect(0, 0, w, h);
                    if (root.bolt.length > 1) {
                        ctx.strokeStyle = "rgba(255,255,255," + Math.min(1, root.flash * 1.4) + ")";
                        ctx.lineWidth = 3;
                        ctx.beginPath();
                        ctx.moveTo(root.bolt[0][0], root.bolt[0][1]);
                        for (const p of root.bolt)
                            ctx.lineTo(p[0], p[1]);
                        ctx.stroke();
                    }
                }
            }
        }
    }
}
