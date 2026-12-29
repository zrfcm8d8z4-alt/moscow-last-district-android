shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.43, 0.43, 0.40, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.88;
uniform float grain_scale = 8.0;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.055;

float hash31(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 p = world_pos * grain_scale;
    float n = hash31(floor(p)) * 0.65 + hash31(floor(p * 2.7)) * 0.35;
    float pits = smoothstep(0.58, 0.92, n);
    ALBEDO = base_color.rgb * (1.0 - grain_strength + n * grain_strength * 2.0 - pits * 0.035);
    ROUGHNESS = clamp(roughness + pits * 0.08, 0.0, 1.0);
}
