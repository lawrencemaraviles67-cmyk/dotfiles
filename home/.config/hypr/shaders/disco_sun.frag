#ifdef GL_ES
precision highp float;
#endif

uniform vec2 iResolution;
uniform float iTime;

// Vortex math rotational matrix
mat2 rotate2D(float angle) {
    float s = sin(angle), c = cos(angle);
    return mat2(c, -s, s, c);
}

void main() {
    // 1. Coordinate Normalization
    vec2 uv = (gl_FragCoord.xy - 0.5 * iResolution.xy) / iResolution.y;
    
    // 2. Swirl Core Calculation
    float radius = length(uv);
    float angle = atan(uv.y, uv.x);
    
    // Animate the spinning corkscrew over runtime
    angle -= iTime * 0.35 + 2.4 / (radius + 0.08);
    
    // 3. Cosmic Color Generation
    float spiralWave = sin(angle * 5.0);
    vec3 col = vec3(0.0);
    
    col += vec3(1.0, 0.65, 0.1) * smoothstep(-0.2, 0.8, spiralWave);  // Neon Gold Core
    col += vec3(0.85, 0.1, 0.0) * smoothstep(0.4, -0.6, spiralWave); // Outer Solar Crimson
    col = mix(col, vec3(0.04, 0.12, 0.28), smoothstep(0.15, 0.75, radius)); // Space Blue Dissolve
    
    // High-energy central solar glow
    col += vec3(1.0, 0.98, 0.85) * (0.035 / (radius + 0.035));

    // 4. Halftone Dotted Mesh Overlay
    vec2 gridPattern = uv * 85.0; // Changes dot mesh size density
    float dotGrid = sin(gridPattern.x) * sin(gridPattern.y);
    float lightThreshold = smoothstep(-0.3, 0.7, spiralWave);
    
    // Cut the dots into the color array matrix
    if (dotGrid < lightThreshold * 0.45 - 0.12) {
        col *= 0.22; 
    }

    gl_FragColor = vec4(col, 1.0);
}
