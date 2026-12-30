shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// The yard: soft painted patches of grass, with worn dirt where people walk.
uniform vec3 field : source_color = vec3(0.4, 0.55, 0.22);
uniform vec3 dirt : source_color = vec3(0.55, 0.4, 0.25);
varying vec3 wp;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float n = vn(p * 0.35) * 0.6 + vn(p * 1.3) * 0.4;
	vec3 c = field * mix(0.8, 1.16, smoothstep(0.42, 0.5, n) * 0.5 + smoothstep(0.58, 0.64, n) * 0.5);
	c *= 0.93 + 0.14 * vn(p * 11.0) * (1.0 - smoothstep(10.0, 30.0, length(p)));
	// a drive from the porch out past the truck
	float path = abs(p.x - 7.0 - sin(p.y * 0.25) * 0.8) - 1.35 + (vn(p * 1.8) - 0.5) * 0.7;
	c = mix(c, dirt * (0.88 + 0.24 * vn(p * 3.0)), smoothstep(0.12, -0.12, path) * (1.0 - smoothstep(20.0, 40.0, length(p))));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
