shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
// Corn, grass and flowers: vertex colour is the paint, height is how far the breeze moves it.
uniform float bend = 0.05;
uniform float fill = 0.1;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.3 + w.x * 0.7 + w.z * 0.45) + 0.4 * sin(TIME * 2.9 + w.x * 2.1);
	VERTEX.x += s * bend * VERTEX.y;
	VERTEX.z += 0.5 * s * bend * VERTEX.y;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));      // the paint is given as screen colours
	ALBEDO = c;
	EMISSION = c * fill;
	ROUGHNESS = 1.0;
}
