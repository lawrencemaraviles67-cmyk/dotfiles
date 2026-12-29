#version 330
precision highp float;

/* GLAVA Native Inputs */
uniform sampler2D audio_sz; // Audio frequency spectrum texture
uniform vec2 screen;        // Monitor resolution layout
uniform float time;         // System runtime counter
in vec4 gl_FragCoord;       // Pixel positions
out vec4 fragColor;         // Output target pixel array

// 2D Rotation Helper Matrix
mat2 rot2D(float a) {
    float c = cos(a), s = sin(a);
    return mat2(c, -s, s, c);
}

// 3D Distance Estimation Map
float map(vec3 p, float audioBass, float audioTreble) {
    // Continuous 3D rotation driven by time + music treble
    p.xy *= rot2D(time * 0.4 + audioTreble * 0.1);
    p.xz *= rot2D(time * 0.3);
    
    // Base 3D Sphere radius
    float r = 1.5;
    
    // Displace the 3D surface using audio frequencies (Warp effect)
    float displacement = sin(p.x * 4.0 + time) * sin(p.y * 4.0 - time) * sin(p.z * 4.0) * (0.2 + audioBass * 0.5);
    
    return length(p) - r - displacement;
}

// Estimate Surface Normals for 3D Shading
vec3 getNormal(vec3 p, float bass, float treble) {
    vec2 e = vec2(0.005, 0.0);
    float d = map(p, bass, treble);
    vec3 n = d - vec3(map(p - e.xyy, bass, treble), map(p - e.yxy, bass, treble), map(p - e.yyx, bass, treble));
    return normalize(n);
}

void main() {
    // Normalize pixel aspect ratio
    vec2 uv = (gl_FragCoord.xy * 2.0 - screen.xy) / screen.y;
    
    // Sample Audio Data Texture from GLAVA (0.0 = Bass, 0.5 = Mids, 1.0 = Treble)
    float bass   = texture(audio_sz, vec2(0.05, 0.0)).r;
    float mids   = texture(audio_sz, vec2(0.40, 0.0)).r;
    float treble = texture(audio_sz, vec2(0.85, 0.0)).r;
    
    // Raymarching Config
    vec3 ro = vec3(0.0, 0.0, -5.0);          // Camera position
    vec3 rd = normalize(vec3(uv, 1.3));      // Camera direction vector
    
    float t = 0.0;
    int maxSteps = 64;
    bool hit = false;
    
    // Raymarch Loop
    for(int i = 0; i < maxSteps; i++) {
        vec3 p = ro + rd * t;
        float d = map(p, bass, treble);
        if(d < 0.001) {
            hit = true;
            break;
        }
        if(t > 15.0) break;
        t += d;
    }
    
    // Dark Space Ambient Vignette Background
    vec3 color = vec3(0.01, 0.02, 0.04) * (1.0 - length(uv) * 0.6);
    
    // If Ray hits the 3D Audio Object
    if(hit) {
        vec3 p = ro + rd * t;
        vec3 n = getNormal(p, bass, treble);
        vec3 l = normalize(vec3(2.0, 4.0, -5.0)); // Light Source Position
        
        // Lighting Calculations
        float diff = max(dot(n, l), 0.0);
        float spec = pow(max(dot(reflect(-l, n), -rd), 0.0), 16.0);
        
        // Dynamic Neon Audio Palette (Changes color based on frequency intensities)
        vec3 baseColor = vec3(0.1, 0.3 + bass * 0.4, 0.8 + treble * 0.2);
        vec3 glowColor = vec3(1.0, 0.0 + mids * 0.5, 0.4);
        
        color = baseColor * diff + glowColor * spec * (1.0 + bass);
    } else {
        // Subtle background glow reactive to audio bass
        color += vec3(0.0, 0.3, 0.6) * (bass * 0.08 / (length(uv) + 0.1));
    }
    
    // Apply Gamma Correction
    color = pow(color, vec3(0.4545));
    
    fragColor = vec4(color, 1.0);
}
