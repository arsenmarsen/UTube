shader_type spatial;
render_mode cull_back, diffuse_burley;

uniform sampler2D face_tex : source_color, filter_nearest;
uniform sampler2D side_tex : source_color, filter_nearest;
uniform sampler2D updown_tex : source_color, filter_nearest;

varying vec3 v_normal;

void vertex() {
    v_normal = NORMAL;
}

void fragment() {
    vec3 n = normalize(v_normal);
    vec3 albedo;
    if (abs(n.y) > 0.5) {
        albedo = texture(updown_tex, UV).rgb;
    } else if (n.z > 0.5) {
        albedo = texture(face_tex, UV).rgb;
    } else {
        albedo = texture(side_tex, UV).rgb;
    }
    ALBEDO = albedo;
    ROUGHNESS = 1.0;
}
