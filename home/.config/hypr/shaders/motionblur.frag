#version 300 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;

uniform sampler2D tex;

void main() {
    // Look up the exact color of the current screen pixel
    vec4 screenColor = texture(tex, v_texcoord);
    
    // Invert the red, green, and blue channels, but keep the window alpha/transparency intact
    fragColor = vec4(1.0 - screenColor.rgb, screenColor.a);
}
