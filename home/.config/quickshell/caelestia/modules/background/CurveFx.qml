import QtQuick

// Animation curves: t goes from 0 to 1, the answer goes from 0 to 1 (and may overshoot).
QtObject {
    function bezier(curve: string, t: real): real {
        const c = (curve || "0.25,0.1,0.25,1").split(",").map(Number);
        const x1 = c[0] ?? 0.25, y1 = c[1] ?? 0.1, x2 = c[2] ?? 0.25, y2 = c[3] ?? 1;
        const bx = s => 3 * (1 - s) * (1 - s) * s * x1 + 3 * (1 - s) * s * s * x2 + s * s * s;
        const by = s => 3 * (1 - s) * (1 - s) * s * y1 + 3 * (1 - s) * s * s * y2 + s * s * s;
        let lo = 0, hi = 1;
        for (let i = 0; i < 24; i++) {
            const mid = (lo + hi) / 2;
            if (bx(mid) < t)
                lo = mid;
            else
                hi = mid;
        }
        return by((lo + hi) / 2);
    }

    function ease(style: string, curve: string, t: real): real {
        if (t <= 0)
            return 0;
        if (t >= 1)
            return 1;
        switch (style) {
        case "sine":
            return -(Math.cos(Math.PI * t) - 1) / 2;
        case "ease":
            return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
        case "expo":
            return 1 - Math.pow(2, -10 * t);
        case "elastic":
            return Math.pow(2, -10 * t) * Math.sin((t * 10 - 0.75) * (2 * Math.PI / 3)) + 1;
        case "bounce": {
            const n = 7.5625, d = 2.75;
            if (t < 1 / d)
                return n * t * t;
            if (t < 2 / d)
                return n * (t -= 1.5 / d) * t + 0.75;
            if (t < 2.5 / d)
                return n * (t -= 2.25 / d) * t + 0.9375;
            return n * (t -= 2.625 / d) * t + 0.984375;
        }
        case "back": {
            const c1 = 1.70158, c3 = c1 + 1;
            return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2);
        }
        case "custom":
            return bezier(curve, t);
        default:
            return t;
        }
    }
}
