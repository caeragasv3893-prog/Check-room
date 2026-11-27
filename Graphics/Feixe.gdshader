shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.83, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.14;
uniform int samples : hint_range(8, 24) = 12;
varying vec3 local_exit;
varying vec3 local_eye;
varying float exit_view_z;
void vertex() {
    local_exit = VERTEX;
    exit_view_z = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
    local_eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}
void fragment() {
    vec3 to_exit = local_exit - local_eye;
    float exit_distance = length(to_exit);
    vec3 ray = to_exit / max(exit_distance, 1e-6);
    vec3 inv_ray = sign(ray + vec3(1e-8)) / max(abs(ray), vec3(1e-6));
    vec3 bound = vec3(1.17, 1.90723, 1.17);
    vec3 a = (-bound - local_eye) * inv_ray;
    vec3 b = (bound - local_eye) * inv_ray;
    vec3 near_face = min(a, b);
    vec3 far_face = max(a, b);
    float start = max(0.0, max(near_face.x, max(near_face.y, near_face.z)));
    float end_box = min(far_face.x, min(far_face.y, far_face.z));
    float raw = texture(scene_depth, SCREEN_UV).r;
    float z = mix(CLIP_SPACE_FAR, 1.0, raw);
    // Perspective camera: local ray distance and view-space depth have the same ratio.
    float view_z = (INV_PROJECTION_MATRIX[2].z * z + INV_PROJECTION_MATRIX[3].z)
                 / (INV_PROJECTION_MATRIX[2].w * z + INV_PROJECTION_MATRIX[3].w);
    float surface_distance = exit_distance * (view_z / min(exit_view_z, -1e-6));
    float end = min(end_box, surface_distance - 0.015);
    if (end <= start) { discard; }
    float step_size = max(0.0, end - start) / float(samples);
    float sum = 0.0;
    for (int i = 0; i < 24; i++) {
        if (i >= samples) { break; }
        vec3 p = local_eye + ray * (start + (float(i) + 0.5) * step_size);
        float h = clamp(1.5 - p.y, 0.0, 3.4);
        vec2 cross_pos = p.xz / (0.055 + 0.364 * h);
        float r = dot(cross_pos, cross_pos);
        if (r >= 1.0) { continue; }
        float edge = 1.0 - smoothstep(0.20, 1.0, r);
        float core = 0.4 + 0.6 * exp(-3.2 * r);
        float source_fade = smoothstep(0.0, 0.16, h);
        float haze = 0.97 + 0.03 * sin(3.7 * p.y + 2.3 * p.x + TIME * 0.22);
        sum += source_fade * edge * core * haze * step_size / (0.6 + 0.72 * h);
    }
    ALBEDO = tint.rgb;
    ALPHA = min(0.18, 1.0 - exp(-sum * density));
}
