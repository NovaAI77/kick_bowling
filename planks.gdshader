shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
// Painted or bare boards, laid out in world space: every board its own shade, with grain, gaps, nail heads and worn paint.
uniform vec3 base : source_color = vec3(0.55, 0.38, 0.25);
uniform float board = 0.16;       // board width in metres
uniform float flat_way = 0.0;     // 1 = boards lie across the lanes / run sideways on walls, 0 = boards stand upright
uniform float worn = 0.0;         // how much bare gray wood shows through the paint
varying vec3 wp;
varying vec3 wn;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wn);
	vec2 uv;                       // x = across the boards, y = along them
	if (an.y > max(an.x, an.z)) uv = flat_way > 0.5 ? vec2(wp.z, wp.x) : vec2(wp.x, wp.z);
	else {
		float s = an.x > an.z ? wp.z : wp.x;
		uv = flat_way > 0.5 ? vec2(wp.y, s) : vec2(s, wp.y);
	}
	float id = floor(uv.x / board);
	float f = fract(uv.x / board);
	float px = fwidth(uv.x / board);
	float far = smoothstep(0.12, 0.5, px);
	float len = 2.6;
	float along = uv.y / len + h1(vec2(id, 3.0));
	float part = floor(along);
	float tone = h1(vec2(id, part)) - 0.5;
	vec3 c = base * (1.0 + tone * 0.3);
	float grain = vn(vec2(uv.x * 46.0 + id * 7.0, uv.y * 2.2 + tone * 9.0));
	c *= mix(1.0, 0.86 + 0.22 * grain, 1.0 - far);
	float streak = smoothstep(0.72, 0.78, vn(vec2(uv.x * 24.0, uv.y * 1.1 + id * 5.0)));
	c *= 1.0 - 0.14 * streak * (1.0 - far);
	float bare = smoothstep(0.62, 0.68, vn(vec2(uv.x * 9.0 + id, uv.y * 1.6)) * 0.6 + grain * 0.4 + worn * 0.25 - 0.1) * step(0.01, worn);
	c = mix(c, vec3(0.42, 0.34, 0.28), bare * min(worn * 1.6, 0.85));
	float gap = 1.0 - smoothstep(0.0, 0.05 + px, min(f, 1.0 - f));
	float e = fract(along);
	float butt = 1.0 - smoothstep(0.0, 0.006, min(e, 1.0 - e));
	c *= 1.0 - max(gap * 0.62 * (1.0 - far * 0.6), butt * 0.6 * (1.0 - far));
	vec2 nail = vec2((abs(f - 0.5) - 0.25) * board, (min(e, 1.0 - e) - 0.018) * len);
	c *= 1.0 - 0.55 * smoothstep(0.009, 0.006, length(nail)) * (1.0 - far);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);     // tubes are wound either way round
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
