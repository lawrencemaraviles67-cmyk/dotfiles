#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float level;
    float bass;
    float treble;
    float beat;
    float aspect;
    float flip;
    float idle;
    float glow;
    float waviness;
    vec4 col1;
    vec4 col2;
    vec4 col3;
    vec4 col4;
    vec4 b0; vec4 b1; vec4 b2; vec4 b3;
    vec4 b4; vec4 b5; vec4 b6; vec4 b7;
};

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float bandAt(int i) {
    vec4 v = i < 4 ? b0 : i < 8 ? b1 : i < 12 ? b2 : i < 16 ? b3
           : i < 20 ? b4 : i < 24 ? b5 : i < 28 ? b6 : b7;
    int k = i - (i / 4) * 4;
    return k == 0 ? v.x : k == 1 ? v.y : k == 2 ? v.z : v.w;
}

// Spectrum, ping-ponged so it never has a seam
float spectrum(float x) {
    float p = (1.0 - abs(mod(x, 2.0) - 1.0)) * 31.0;
    int i = int(floor(p));
    return mix(bandAt(i), bandAt(min(i + 1, 31)), smoothstep(0.0, 1.0, fract(p)));
}

vec3 palette(float k) {
    k = clamp(k, 0.0, 1.0) * 3.0;
    if (k < 1.0) return mix(col1.rgb, col2.rgb, k);
    if (k < 2.0) return mix(col2.rgb, col3.rgb, k - 1.0);
    return mix(col3.rgb, col4.rgb, k - 2.0);
}

void main() {
    float x = qt_TexCoord0.x;
    float y = mix(1.0 - qt_TexCoord0.y, qt_TexCoord0.y, flip); // 0 = base
    float ax = x * aspect;
    float energy = mix(idle, 1.0, clamp(level * 1.5, 0.0, 1.0));
    vec3 sum = vec3(0.0);

    for (int L = 0; L < 5; L++) {
        float f = float(L);
        float depth = f / 4.0; // 0 = back, 1 = front
        float t = time * (0.55 + 0.11 * f);

        // Horizontal sway makes the curtain fold over itself
        float sway = sin(y * 7.0 - t * 1.6 + f * 1.3) * 0.05
                   + (noise(vec2(y * 3.0 - t * 0.5, f * 7.0)) - 0.5) * 0.18;
        float wx = ax + sway * waviness;
        float v = spectrum(x * (0.9 + 0.12 * f) + f * 0.23 + sway * 0.15);

        // Rolling lower edge
        float amp = waviness * (0.045 + 0.055 * bass + 0.02 * beat);
        float edge = 0.36 - 0.065 * f
                   + amp * sin(wx * 2.3 + t * 1.3 + f * 2.1)
                   + amp * 0.6 * sin(wx * 5.1 - t * 2.1 + f * 4.0)
                   + amp * 0.3 * sin(wx * 11.0 + t * 3.0 + f)
                   + (noise(vec2(wx * 1.7 + f * 9.0, t * 0.35)) - 0.5) * 0.12 * waviness
                   + v * 0.11;
        float d = y - edge;

        // Vertical light pillars
        float r1 = noise(vec2(wx * 16.0 + f * 31.0, t * 0.8));
        float r2 = noise(vec2(wx * 47.0 - f * 17.0, t * 1.7));
        float ray = pow(r1 * 0.65 + r2 * 0.35, 3.0) * 3.2;

        float len = 0.07 + 0.30 * v + 0.10 * noise(vec2(wx * 3.0, t * 0.6 + f)) + 0.05 * beat;
        float body = smoothstep(-0.015, 0.02, d) * exp(-max(d, 0.0) / len) * (0.2 + ray);
        float core = exp(-abs(d) * (150.0 - 60.0 * v));
        float halo = exp(-abs(d) * (19.0 - 8.0 * clamp(v + beat * 0.5, 0.0, 1.0)));

        float hue = depth * 0.45 + smoothstep(0.0, len * 2.2, d) * 0.65
                  + 0.14 * sin(wx * 1.4 - t * 0.7);
        vec3 c = palette(hue);
        float strength = energy * (0.45 + 0.9 * v) * (0.6 + 0.4 * depth);

        sum += c * body * strength * 0.75;
        sum += mix(c, vec3(1.0), 0.45) * core * strength * 0.55;
        sum += c * halo * strength * 0.33 * glow * (1.0 + beat);
    }

    // Soft ambient bloom behind everything
    float mist = noise(vec2(ax * 1.6 - time * 0.2, y * 2.5 + time * 0.1));
    sum += palette(mist) * exp(-y * 3.2) * (0.05 + 0.22 * level + 0.15 * beat) * glow * mist;

    // Twinkling stars, excited by treble
    vec2 g = vec2(ax, y) * 55.0;
    vec2 id = floor(g);
    float h = hash(id);
    if (h > 0.965) {
        vec2 o = fract(g) - 0.5 - (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6;
        float tw = pow(0.5 + 0.5 * sin(time * (2.0 + 5.0 * hash(id + 1.7)) + h * 90.0), 4.0);
        sum += mix(vec3(1.0), palette(hash(id + 5.0)), 0.4)
             * exp(-dot(o, o) * 90.0) * tw * (0.25 + 2.0 * treble + 0.6 * beat);
    }

    sum *= 1.0 + 0.35 * beat;
    sum *= smoothstep(1.0, 0.7, y) * smoothstep(0.0, 0.07, y);

    // Filmic roll-off keeps the hues instead of clipping to white
    vec3 rgb = 1.0 - exp(-sum * 1.25);
    float a = clamp(max(rgb.r, max(rgb.g, rgb.b)) * 0.85, 0.0, 1.0);
    fragColor = vec4(rgb, a) * qt_Opacity; // premultiplied; a < rgb gives an additive glow
}
