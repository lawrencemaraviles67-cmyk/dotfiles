#version 300 es
precision mediump float;
precision mediump int;

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D tex;
uniform float time; 

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float amt = 0.5;
    for (int i = 0; i < 4; i++) {
        v += amt * noise(p);
        p *= 2.0;
        amt *= 0.5;
    }
    return v;
}

void main() {
    vec4 screenTex = texture(tex, v_texcoord);
    vec2 uv = v_texcoord - 0.5;
    vec2 shiftSpeed = uv + vec2(time * 0.005, time * 0.002); 
    float nebulaStrength = fbm(uv * 3.0 + shiftSpeed);
    vec3 nebulaColor = mix(vec3(0.05, 0.0, 0.15), vec3(0.0, 0.4, 0.6), nebulaStrength);
    float starDensity = hash(floor(uv * 120.0));
    float twinkle = sin(time * 3.0 + starDensity * 6.28) * 0.5 + 0.5;
    vec3 stars = vec3(0.0);
    if (starDensity > 0.98) {
        stars = vec3(pow(twinkle, 4.0));
    }
    vec3 deepSpaceBG = nebulaColor + stars;
    vec3 finalOutput = mix(deepSpaceBG, screenTex.rgb, screenTex.a + 0.2);
    fragColor = vec4(finalOutput, screenTex.a);
}
