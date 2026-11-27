shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 cor_azulejo_a : source_color = vec4(0.82, 0.805, 0.745, 1.0);
uniform vec4 cor_azulejo_b : source_color = vec4(0.89, 0.875, 0.82, 1.0);
uniform float repeticao : hint_range(0.05, 20.0) = 0.625;
uniform float intensidade_normal : hint_range(0.0, 2.0) = 1.05;
uniform float acabamento : hint_range(0.0, 1.0) = 0.24;
uniform sampler2D mapa_cor_base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa_rugosidade : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mapa_mascara : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int qualidade : hint_range(0, 2) = 1;
varying vec3 mundo;

vec3 original(vec3 value) {
    if (OUTPUT_IS_SRGB) { return value; }
    return pow((value + 0.055) / 1.055, vec3(2.4));
}
float hash12(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void vertex() {
    mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    vec2 uv = mundo.xz * repeticao;
    vec3 base = texture(mapa_cor_base, uv).rgb;
    vec3 mask = texture(mapa_mascara, uv).rgb;
    float tile = clamp(mask.r + mask.g, 0.0, 1.0);
    vec3 color = base;
    color += mask.r * base * (cor_azulejo_a.rgb / original(vec3(0.76078431, 0.75686275, 0.67058824)) - 1.0);
    color += mask.g * base * (cor_azulejo_b.rgb / original(vec3(0.47450980, 0.61568627, 0.58039216)) - 1.0);
    float variation = mix(0.975, 1.025, hash12(floor(uv * 4.0)));
    ALBEDO = clamp(color * mix(1.0, variation, tile), vec3(0.0), vec3(0.92));
    if (qualidade > 0) {
        NORMAL_MAP = texture(mapa_normal, uv).rgb;
        NORMAL_MAP_DEPTH = intensidade_normal;
    }
    float rough = 0.65;
    if (qualidade > 0) { rough = texture(mapa_rugosidade, uv).r; }
    float scuffs = smoothstep(0.42, 0.72, rough) * 0.15;
    ROUGHNESS = mix(0.88, clamp(rough * 0.52 + 0.09 + scuffs, 0.20, 0.56), tile);
    METALLIC = 0.0;
    SPECULAR = 0.5;
    CLEARCOAT = qualidade == 2 ? acabamento * tile : 0.0;
    CLEARCOAT_ROUGHNESS = 0.24;
    AO = mix(0.65, 1.0, tile);
    AO_LIGHT_AFFECT = 0.05;
}
