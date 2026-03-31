shader_type canvas_item;

uniform float pulse_speed : hint_range(0.5, 5.0) = 2.2;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i); float b = hash(i+vec2(1,0));
    float c = hash(i+vec2(0,1)); float d = hash(i+vec2(1,1));
    return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
float fbm(vec2 p) {
    return 0.5*noise(p) + 0.25*noise(p*2.1+vec2(5.2,1.3)) + 0.125*noise(p*4.3+vec2(9.4,7.1));
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float t  = TIME * pulse_speed;

    // Remap white legs → lava colours matching the body texture
    // Base: dark rocky brown-orange
    vec3 lava_dark   = vec3(0.28, 0.10, 0.02);  // dark rock
    vec3 lava_mid    = vec3(0.75, 0.28, 0.04);  // mid orange
    vec3 lava_bright = vec3(1.00, 0.55, 0.08);  // hot orange glow

    // Use original brightness to drive lava tone mapping
    float bright = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

    // Animated noise for lava glow pulse
    float n  = fbm(UV * 3.5 + vec2(t * 0.25, t * 0.18));
    float n2 = fbm(UV * 6.0 + vec2(t * 0.40 + 1.3, t * 0.30));
    float pulse = 0.5 + 0.5 * sin(t * 1.4 + n * 3.0);

    // Map brightness: dark→rock, mid→orange, bright→hot glow
    vec3 lava_col = mix(lava_dark, lava_mid, smoothstep(0.1, 0.6, bright));
    lava_col      = mix(lava_col, lava_bright, smoothstep(0.55, 0.95, bright) * (0.6 + 0.4*pulse));

    // Add subtle crack-like darker veins via noise
    float crack = smoothstep(0.55, 0.35, n2);
    lava_col = mix(lava_col, lava_dark * 0.6, crack * 0.45);

    // Emissive pulse on the bright areas — lava glows
    float glow = smoothstep(0.5, 1.0, bright) * (0.3 + 0.3 * pulse);
    lava_col = mix(lava_col, vec3(1.0, 0.70, 0.15), glow * n);

    COLOR = vec4(lava_col, tex.a);
}
