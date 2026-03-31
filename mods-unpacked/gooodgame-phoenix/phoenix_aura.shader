shader_type canvas_item;

uniform float radius    : hint_range(10.0, 900.0) = 200.0;
uniform float half_size : hint_range(10.0, 1000.0) = 650.0;

float hash(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash2(i);
    float b = hash2(i + vec2(1.0, 0.0));
    float c = hash2(i + vec2(0.0, 1.0));
    float d = hash2(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    return 0.5 * noise(p) + 0.25 * noise(p * 2.1 + vec2(5.2, 1.3)) + 0.125 * noise(p * 4.3 + vec2(9.4, 7.1));
}

vec2 spirit_pos(float fi, float spd, float t) {
    float orb  = radius * (0.55 + hash(fi * 1.7) * 0.35);
    float phase = fi * 1.2566 + t * spd;
    float bob  = 6.0 * sin(t * 2.3 + fi * 1.9);
    return vec2(cos(phase) * orb, sin(phase) * orb + bob);
}

vec2 orb_pos(float fi, float t) {
    float phase = fi * 2.094 + t * 0.28;
    return vec2(cos(phase) * radius, sin(phase) * radius);
}

void fragment() {
    vec2 pos  = (UV - 0.5) * (half_size * 2.0);
    float t   = TIME;
    float dist = length(pos);
    float ang  = atan(pos.y, pos.x);

    vec3  col   = vec3(0.0);
    float alpha = 0.0;

    vec2 noise_uv = pos / (radius * 1.5) + vec2(t * 0.08, t * 0.05);
    float distort = fbm(noise_uv * 2.5) * 0.18;
    float eff_dist = dist / radius - distort;

    float core_fill = smoothstep(0.55, 0.0, eff_dist);
    col   = mix(col, vec3(1.0, 0.55, 0.05), core_fill * 0.62);
    alpha = max(alpha, core_fill * 0.52);

    float mid_fill  = smoothstep(1.0, 0.2, eff_dist) * smoothstep(0.0, 0.3, eff_dist);
    float pulse_mid = 0.10 + 0.04 * sin(t * 2.1 + dist * 0.03);
    col   = mix(col, vec3(1.0, 0.35, 0.00), mid_fill * pulse_mid * 6.0);
    alpha = max(alpha, mid_fill * pulse_mid * 2.5);

    float rim_fill = smoothstep(1.05, 0.75, eff_dist) * smoothstep(0.6, 0.95, eff_dist);
    float pulse_rim = 0.14 + 0.06 * sin(t * 1.8 + ang * 3.0);
    col   = mix(col, vec3(1.0, 0.30, 0.00), rim_fill * pulse_rim * 7.0);
    alpha = max(alpha, rim_fill * pulse_rim * 3.0);

    for (int band = 1; band <= 3; band++) {
        float fb     = float(band);
        float band_r = radius * (0.25 * fb);
        float band_d = abs(dist - band_r * (1.0 + 0.04 * sin(t * 1.5 + fb)));
        float band_a = smoothstep(6.0, 0.0, band_d) * (0.06 + 0.04 * sin(t * 2.4 + fb * 1.7));
        col   = mix(col, vec3(1.0, 0.50 + fb * 0.10, 0.05), band_a * 2.0);
        alpha = max(alpha, band_a);
    }

    for (int fi = 0; fi < 16; fi++) {
        float fif     = float(fi);
        float base_ang = fif * 0.3927 + t * 0.4;
        float sway     = 0.12 * sin(t * 2.2 + fif * 1.3);
        float tip_ang  = base_ang + sway;
        float height   = radius * (0.22 + 0.12 * sin(t * 1.8 + fif * 2.1));
        float width    = 0.28 + 0.09 * sin(t * 2.5 + fif * 1.7);

        vec2 anchor = vec2(cos(base_ang), sin(base_ang)) * radius;

        vec2 tip_dir = vec2(cos(tip_ang), sin(tip_ang));
        vec2 tip     = anchor + tip_dir * height;

        vec2 axis    = tip - anchor;
        float axis_len = length(axis);
        vec2 axis_n  = axis / max(axis_len, 0.001);
        vec2 rel     = pos - anchor;
        float along  = dot(rel, axis_n);
        float perp   = abs(rel.x * axis_n.y - rel.y * axis_n.x);

        float prog    = clamp(along / axis_len, 0.0, 1.0);
        float half_w  = (axis_len * width) * (1.0 - prog * 0.85);
        float inside  = smoothstep(half_w, half_w * 0.5, perp);
        float shape   = inside
                      * smoothstep(0.0, 0.12, prog)
                      * smoothstep(1.0, 0.5, prog);

        float n = fbm(pos * 0.015 + vec2(fif * 0.31, t * 0.4));
        shape *= 0.6 + 0.4 * n;

        float fa = shape * (0.92 + 0.08 * sin(t * 3.0 + fif * 2.3));
        vec3 f_col = mix(
            vec3(1.0, 0.92, 0.10),
            mix(vec3(1.0, 0.40, 0.00), vec3(0.55, 0.05, 0.00), prog),
            prog
        );
        float half_wc = half_w * 0.45;
        float inside_c = smoothstep(half_wc, 0.0, perp) * smoothstep(0.0, 0.18, prog) * smoothstep(1.0, 0.6, prog);
        f_col = mix(f_col, vec3(1.0, 1.0, 0.75), inside_c * 0.7);

        col   = mix(col, f_col, fa);
        alpha = max(alpha, fa);
    }

    float ring_r = radius * (1.0 + 0.022 * sin(t * 25.76 + 0.8));
    float ring_d = abs(dist - ring_r);
    float ring_a = smoothstep(4.5, 0.0, ring_d) * (0.88 + 0.07 * sin(t * 16.34));
    col   = mix(col, vec3(1.0, 0.65, 0.12), ring_a);
    alpha = max(alpha, ring_a);

    float halo_a = smoothstep(16.0, 0.0, abs(dist - (ring_r + 10.0))) * 0.20;
    col   = mix(col, vec3(1.0, 0.35, 0.00), halo_a);
    alpha = max(alpha, halo_a);

    float inner_a = smoothstep(2.5, 0.0, abs(dist - (ring_r - 4.5))) * 0.30;
    col   = mix(col, vec3(1.0, 0.35, 0.00), inner_a);
    alpha = max(alpha, inner_a);

    for (int i = 0; i < 6; i++) {
        float fi      = float(i);
        float arc_ang = t * 0.7 + fi * 1.047;
        float arc_len = 0.18 + 0.12 * sin(t * 2.3 + fi);
        float ang_diff = abs(mod(ang - arc_ang + 3.14159, 6.28318) - 3.14159);
        float on_arc  = smoothstep(arc_len, arc_len * 0.3, ang_diff);
        float on_ring = smoothstep(5.0, 0.0, abs(dist - (ring_r + 3.0)));
        float spark_a = on_arc * on_ring * (0.35 + 0.25 * sin(t * 3.1 + fi * 1.4));
        col   = mix(col, vec3(1.0, 0.95, 0.35), spark_a);
        alpha = max(alpha, spark_a);
    }

    for (int i = 0; i < 5; i++) {
        float fi   = float(i);
        float spd  = 0.55 + hash(fi * 3.1) * 0.45;
        vec2  cp   = spirit_pos(fi, spd, t);

        for (int j = 1; j <= 8; j++) {
            float fj   = float(j);
            vec2  tp   = spirit_pos(fi, spd, t - fj * 0.12 / spd);
            float fade = 1.0 - fj / 9.0;
            float tr   = (3.5 - fj * 0.35) * fade;
            float td   = length(pos - tp);
            float ta   = smoothstep(tr, 0.0, td) * fade * 0.55;
            col   = mix(col, vec3(1.0, 0.40 + fade * 0.30, 0.0), ta);
            alpha = max(alpha, ta);
        }

        float sd      = length(pos - cp);
        float pulse_s = 1.0 + 0.18 * sin(t * 4.5 + fi * 2.1);
        float core_r  = (6.0 + hash(fi * 2.3) * 3.0) * pulse_s;

        col   = mix(col, vec3(1.0, 0.35, 0.0),  smoothstep(core_r * 2.2, 0.0, sd) * 0.18);
        col   = mix(col, vec3(1.0, 0.55, 0.05), smoothstep(core_r * 1.5, 0.0, sd) * 0.35);
        col   = mix(col, vec3(1.0, 0.80, 0.20), smoothstep(core_r,        0.0, sd) * 0.85);
        col   = mix(col, vec3(1.0, 1.00, 0.80), smoothstep(core_r * 0.45, 0.0, sd) * 0.95);
        alpha = max(alpha, smoothstep(core_r * 2.2, 0.0, sd) * 0.5);

        for (int k = 0; k < 3; k++) {
            float fk      = float(k) - 1.0;
            float flame_h = core_r * 1.4 * (0.7 + 0.3 * sin(t * 3.2 + fi + float(k)));
            float sway_f  = core_r * 0.4 * sin(t * 2.8 + fi * 1.6 + float(k) * 2.2);
            vec2  tip2    = cp + vec2(sway_f + fk * core_r * 0.55, -flame_h);
            vec2  base2   = cp + vec2(fk * core_r * 0.3, -core_r * 0.3);
            for (int s = 0; s < 6; s++) {
                float prog2 = float(s) / 5.0;
                vec2  fp    = mix(base2, tip2, prog2);
                float fr    = core_r * (0.45 * (1.0 - prog2 * 0.85));
                float fa2   = smoothstep(fr, 0.0, length(pos - fp)) * (1.0 - prog2) * 0.70;
                col   = mix(col, vec3(1.0, mix(0.75, 0.10, prog2), 0.0), fa2);
                alpha = max(alpha, fa2);
            }
        }
    }

    for (int i = 0; i < 3; i++) {
        float fi      = float(i);
        vec2  op      = orb_pos(fi, t);
        float od      = length(pos - op);
        float pulse_o = 1.0 + 0.22 * sin(t * 2.8 + fi * 3.1);
        float orb_sz  = 9.0 * pulse_o;

        col   = mix(col, vec3(1.0, 0.30, 0.00), smoothstep(orb_sz * 2.8, 0.0, od) * 0.12);
        col   = mix(col, vec3(1.0, 0.50, 0.05), smoothstep(orb_sz * 1.8, 0.0, od) * 0.25);
        col   = mix(col, vec3(1.0, 0.75, 0.10), smoothstep(orb_sz,        0.0, od) * 0.80);
        col   = mix(col, vec3(1.0, 1.00, 0.70), smoothstep(orb_sz * 0.5,  0.0, od) * 0.95);
        alpha = max(alpha, smoothstep(orb_sz * 2.8, 0.0, od) * 0.4);

        for (int j = 0; j < 5; j++) {
            float fj     = float(j);
            float sp_ang = fi * 2.094 * 3.0 + fj * 1.2566 + t * (1.5 + fi * 0.3);
            vec2  sp_p   = op + vec2(cos(sp_ang), sin(sp_ang)) * orb_sz * 1.8;
            float sp_r   = 1.8 + 0.8 * sin(t * 5.0 + fj + fi);
            float sp_a   = smoothstep(sp_r, 0.0, length(pos - sp_p)) * 0.70;
            col   = mix(col, vec3(1.0, 0.90, 0.30), sp_a);
            alpha = max(alpha, sp_a);
        }
    }

    COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
