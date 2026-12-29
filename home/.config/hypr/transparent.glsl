precision mediump float;
varying vec2 v_texcoord;
uniform sampler2D tex;

void main() {
    vec4 color = texture2D(tex, v_texcoord);
    
    # If the pixel is dark space-black (like our background), make it 100% transparent
    if (color.r < 0.08 && color.g < 0.08 && color.b < 0.1) {
        discard;
    }
    
    gl_FragColor = color;
}
