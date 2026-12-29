import kitty_custom_shader_types;

public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 px = float2(0.0012, 0.002);
    float3 glow = float3(0.0);

    for (int x = -3; x <= 3; x++) {
        for (int y = -3; y <= 3; y++) {
            float4 s = t.backbuffer.Sample(t.pos + float2(float(x), float(y)) * px);
            float lum = max(s.r, max(s.g, s.b));
            if (lum > 0.55) {
                glow += s.rgb;
            }
        }
    }
    glow /= 49.0;
    float glowAlpha = clamp(max(glow.r, max(glow.g, glow.b)) * 1.1, 0.0, 1.0);
    return float4(color.rgb + glow * 0.85, max(color.a, glowAlpha));
}
