shader_type canvas_item;

uniform float pulse_speed      : hint_range(0.5, 5.0)  = 2.2;
uniform float fire_intensity   : hint_range(0.0, 2.0)  = 0.75;
uniform float flicker_strength : hint_range(0.0, 0.5)  = 0.10;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    float a=hash(i); float b=hash(i+vec2(1,0));
    float c=hash(i+vec2(0,1)); float d=hash(i+vec2(1,1));
    return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
float fbm(vec2 p) {
    return 0.5*noise(p) + 0.25*noise(p*2.1+vec2(5.2,1.3))
         + 0.125*noise(p*4.3+vec2(9.4,7.1));
}

void fragment() {
    vec4  tex    = texture(TEXTURE, UV);
    float t      = TIME * pulse_speed;
    bool  opaque = tex.a > 0.05;
    vec2  px     = TEXTURE_PIXEL_SIZE;
    float nb_max = 0.0;
    float nb_min = 1.0;
    for (int xi = -3; xi <= 3; xi++) {
        for (int yi = -3; yi <= 3; yi++) {
            float a = texture(TEXTURE, UV + vec2(float(xi),float(yi)) * px * 1.2).a;
            nb_max = max(nb_max, a);
            nb_min = min(nb_min, a);
        }
    }
    float near_edge = opaque ? smoothstep(0.0, 0.5, 1.0 - nb_min) : 0.0;

    float n_body    = fbm(UV * 2.2 + vec2(0.0, -t * 0.35));
    float flicker   = 1.0 - flicker_strength + flicker_strength * n_body;
    float vert_heat = 1.0 - UV.y;
    float heat_blend = fire_intensity * (0.20 + 0.35 * vert_heat) * flicker;
    float pulse_b   = 0.5 + 0.5 * sin(t + UV.y * 3.0);
    vec3  tint_hot  = vec3(1.0, 0.80, 0.40);
    vec3  tint_warm = vec3(1.0, 0.45, 0.10);
    vec3  tint      = mix(tint_warm, tint_hot, pulse_b);
    vec3  body      = mix(tex.rgb, tex.rgb * tint, heat_blend);

    body = mix(body, body * 1.15, fire_intensity * 0.3);

    float fire_edge = 0.0;
    vec3  fire_edge_col = vec3(0.0);

    if (near_edge > 0.01) {
        float n1 = fbm(UV * 5.0 + vec2(0.0, -t * 0.6)); 
        float n2 = fbm(UV * 9.0 + vec2(t * 0.4, t * 0.3));
        float n3 = noise(UV * 3.0 + vec2(-t * 0.3, 0.0));

        float fire_noise = n1 * 0.5 + n2 * 0.3 + n3 * 0.2;

        float fire_mask = smoothstep(0.42, 0.72, fire_noise);

        float flicker2  = 0.6 + 0.4 * sin(t * 3.5 + UV.x * 8.0 + UV.y * 6.0);

        fire_edge = near_edge * fire_mask * flicker2 * fire_intensity;

        float heat_lvl  = fire_noise;
        fire_edge_col   = mix(
            vec3(1.0, 0.35, 0.00),
            vec3(1.0, 0.92, 0.30),
            smoothstep(0.5, 0.85, heat_lvl)
        );
        fire_edge_col = mix(fire_edge_col, vec3(1.0, 1.0, 0.80),
                            smoothstep(0.75, 0.95, heat_lvl) * 0.6);
    }

    float outside_glow = (!opaque) ? 0.0 : 0.0;
    float nb_max_out   = opaque ? 0.0 : nb_max;
    float halo = (1.0 - float(opaque)) * nb_max_out;
    float halo_n = fbm(UV * 6.0 + vec2(t * 0.25, -t * 0.2));
    float halo_a = halo * (0.25 + 0.20 * halo_n) * fire_intensity;
    vec3  halo_col = mix(vec3(1.0, 0.35, 0.0), vec3(1.0, 0.75, 0.1),
                         0.5 + 0.5*sin(t*1.8 + UV.y*4.0));

    vec3  out_col = body;
    float out_a   = tex.a;

    out_col = mix(out_col, fire_edge_col * 1.4, fire_edge * near_edge);

    vec3  final_col = opaque ? out_col : halo_col;
    float final_a   = opaque ? out_a   : halo_a;

    COLOR = vec4(final_col, final_a);
}
