shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

global uniform vec4 lamps;
global uniform float van_lamp;
global uniform float stall_lamp;
global uniform vec4 daylight : source_color;

uniform sampler2D albedo : filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
uniform float bump = 0.0;
uniform float rough : hint_range(0.0, 1.0) = 0.8;
uniform float shine : hint_range(0.0, 1.0) = 0.1;

varying float lamp;
varying vec3 tube;

void vertex() {
	float z = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	vec4 d = z - vec4(5.2, 12.2, 17.75, 25.0);
	vec4 near = exp(-d * d * 0.07);
	float far = exp(-(z - 35.0) * (z - 35.0) * 0.07);
	lamp = (dot(near, lamps) + far * van_lamp) / max(dot(near, vec4(1.0)) + far, 0.001);
	tube = z > 32.0 ? vec3(1.0, 0.72, 0.4) : vec3(0.92, 1.0, 0.86);
}

void fragment() {
	vec3 col = sqrt(COLOR.rgb) * texture(albedo, UV).rgb;
	ALBEDO = col * col;
	ROUGHNESS = rough;
	SPECULAR = shine;
	if (bump > 0.0) {
		NORMAL_MAP = texture(bumps, UV).rgb;
		NORMAL_MAP_DEPTH = bump;
	}
	vec2 light = UV2 * UV2;
	EMISSION = col * col * 1.7 * (daylight.rgb * COLOR.a * COLOR.a + tube * light.x * 1.3 * lamp + vec3(1.0, 0.76, 0.52) * light.y * 1.0 * stall_lamp);
}
