shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 cor_azulejos : source_color = vec4(0.48, 0.60, 0.56, 1.0);
uniform vec4 cor_tinta : source_color = vec4(0.82, 0.805, 0.75, 1.0);
uniform float altura_do_chao = 0.0;
uniform float repeticao : hint_range(0.05, 20.0) = 1.0;
uniform float intensidade_normal : hint_range(0.0, 2.0) = 1.0;
uniform sampler2D mapa_cor_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa_rugosidade : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa_mascara : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int qualidade : hint_range(0, 2) = 1;
varying vec3 mundo;
varying vec3 perpendicular;
vec3 original(vec3 c) {
    if (OUTPUT_IS_SRGB) { return c; }
    return pow((c + 0.055) / 1.055, vec3(2.4));
}
void vertex() {
    mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    perpendicular = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
    vec2 horizontal = normalize(vec2(perpendicular.z, -perpendicular.x) + vec2(0.00001));
    float horizontal_distance = dot(mundo.xz, horizontal);
    float height = mundo.y - altura_do_chao;
    float vertical = clamp(1.0 - height / 3.0, 0.001, 0.999);
    if (height > 2.5) {
        vertical = 0.10 + 0.06667 * cos((height - 2.5) * 5.0);
    }
    vec2 uv = vec2(horizontal_distance * repeticao / 3.0, vertical);
    vec3 base = texture(mapa_cor_base, uv).rgb;
    vec3 mask = texture(mapa_mascara, uv).rgb;
    vec3 color = base;
    color += mask.r * base * (cor_azulejos.rgb / original(vec3(0.52549020, 0.64705882, 0.60784314)) - 1.0);
    color += mask.g * base * (cor_tinta.rgb / original(vec3(0.85882353, 0.83137255, 0.75294118)) - 1.0);
    float foot_dirt = 1.0 - smoothstep(0.13, 0.52, height);
    ALBEDO = clamp(color * (1.0 - foot_dirt * 0.055), vec3(0.0), vec3(0.92));
    if (qualidade > 0) {
        NORMAL_MAP = texture(mapa_normal, uv).rgb;
        NORMAL_MAP_DEPTH = intensidade_normal;
    }
    float rough = 0.65;
    if (qualidade > 0) { rough = texture(mapa_rugosidade, uv).r; }
    ROUGHNESS = mix(clamp(rough * 0.45 + 0.49, 0.65, 0.94), clamp(rough * 0.62 + 0.13, 0.25, 0.64), mask.r);
    METALLIC = 0.0;
    SPECULAR = mix(0.27, 0.42, mask.r);
    CLEARCOAT = qualidade == 2 ? 0.11 * mask.r : 0.0;
    CLEARCOAT_ROUGHNESS = 0.34;
    AO = mix(0.75, 1.0, clamp(mask.r + mask.g, 0.0, 1.0));
    AO_LIGHT_AFFECT = 0.04;
}
