#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float thickness;
    float rounding;
    float reach;
    float time;
    float level;
    float intensity;
    float idle;
    float bolts;
    float rainbow;
    vec4 low;
    vec4 high;
    vec4 colourA;
    vec4 colourB;
    vec4 colourC;
};

float hash(float n) { return fract(sin(n) * 43758.5453); }

float noise(float x) {
    float i = floor(x);
    return mix(hash(i), hash(i + 1.0), fract(x)) * 2.0 - 1.0;
}

float band(int i) { return i < 4 ? low[i] : high[i - 4]; }

vec3 gradient(float x) {
    if (rainbow > 0.5)
        return 0.6 + 0.4 * cos(6.28318 * (x + vec3(0.0, 0.67, 0.33)));
    return colourA.rgb;
}

void main() {
    vec2 p = qt_TexCoord0 * size;

    // Inner rectangle of the border, the same thickness on all four sides
    vec2 inner_size = max(size - vec2(2.0 * thickness), vec2(1.0));
    vec2 q = p - vec2(thickness);
    vec2 h = inner_size * 0.5;

    // Distance from the inner edge (positive = into the screen), with rounded corners
    float r = min(rounding, min(h.x, h.y));
    vec2 e = abs(q - h) - h + r;
    float d = r - length(max(e, 0.0)) - min(max(e.x, e.y), 0.0);

    // Nothing to draw in the middle of the screen
    if (d > reach * 1.05) {
        fragColor = vec4(0.0);
        return;
    }

    // Position around the border, clockwise from the top centre. Uses wider
    // corners than the visible ones so there are no seams in the glow
    float R = min(max(rounding, reach), min(h.x, h.y));
    vec2 c = clamp(q, vec2(R), inner_size - R);
    vec2 v = q - c;
    float L = inner_size.x - 2.0 * R;
    float H = inner_size.y - 2.0 * R;
    float A = R * 1.5707963;
    float P = 2.0 * L + 2.0 * H + 4.0 * A;
    float u;
    if (v.x > 0.0 && v.y < 0.0) u = L * 0.5 + atan(v.x, -v.y) * R;
    else if (v.x > 0.0 && v.y > 0.0) u = L * 0.5 + A + H + atan(v.y, v.x) * R;
    else if (v.x < 0.0 && v.y > 0.0) u = L * 1.5 + 2.0 * A + H + atan(-v.x, v.y) * R;
    else if (v.x < 0.0 && v.y < 0.0) u = L * 1.5 + 3.0 * A + 2.0 * H + atan(-v.y, -v.x) * R;
    else if (v.x > 0.0) u = L * 0.5 + A + (c.y - R);
    else if (v.x < 0.0) u = L * 1.5 + 3.0 * A + H + (inner_size.y - R - c.y);
    else if (v.y > 0.0) u = L * 0.5 + 2.0 * A + H + (inner_size.x - R - c.x);
    else u = c.x >= h.x ? c.x - h.x : P - (h.x - c.x);
    float around = u / P;

    // Spectrum mirrored left and right: bass at top and bottom, treble on the sides
    float m = 1.0 - abs(around * 2.0 - 1.0);
    float f = clamp(1.0 - abs(m * 2.0 - 1.0), 0.0, 1.0) * 7.0;
    int i = int(min(floor(f), 6.0));
    float amp = mix(band(i), band(i + 1), smoothstep(0.0, 1.0, f - float(i)));
    float bass = (low.x + low.y) * 0.5;

    float energy = clamp(max(idle, idle * 0.6 + amp * 0.8 + bass * 0.35), 0.0, 1.0);

    // A crisp line on the inner edge with a soft glow fading into the screen.
    // Nothing is painted over the border itself
    float width = 1.6 + amp * 2.0 + bass * 1.0;
    float line = exp(-pow(d / width, 2.0));
    float spread = 2.0 + reach * 0.3 * (0.4 + amp * 0.6 + bass * 0.4);
    float inner = max(d, 0.0);
    float glow = exp(-inner / spread) * smoothstep(-2.0, 1.0, d);

    // Gentle light travelling along the border
    float flow = 0.8 + 0.2 * sin(6.28318 * (around * 3.0) - time * 1.5);
    float a = (line + glow * 0.65) * energy * flow;

    // One thin arc, only on louder parts
    float arc = 0.0;
    if (bolts > 0.5) {
        float seed = floor(time * 10.0) * 5.3;
        float jag = noise(u / 60.0 + seed) * 0.7 + noise(u / 20.0 + seed * 2.0) * 0.3;
        float y = 2.0 + reach * 0.2 * (1.0 + jag) * amp;
        float gate = smoothstep(0.0, 0.4, noise(u / 190.0 + seed * 3.0)) * smoothstep(0.0, 30.0, min(u, P - u));
        arc = exp(-abs(d - y) / 0.9) * gate * smoothstep(0.15, 0.55, amp) * step(0.0, d) * 0.7;
    }

    vec3 colour = gradient(around - time * 0.08);
    float ends = 1.0 - smoothstep(reach * 0.35, reach, inner);
    float alpha = clamp((a + arc) * intensity * ends, 0.0, 1.0) * qt_Opacity;
    fragColor = vec4(colour * alpha, alpha);
}
