shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A painted country sky: puffy clouds, a big low sun or moon, rolling fields and a line of trees.
uniform vec3 sky_top : source_color;
uniform vec3 sky_mid : source_color;
uniform vec3 sky_low : source_color;
uniform vec3 hill : source_color;
uniform vec3 sun_col : source_color;
uniform vec3 cloud : source_color = vec3(1.0);
uniform vec3 field : source_color = vec3(0.4, 0.55, 0.22);
uniform float stars = 0.0;
varying vec3 dir;
float h1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float puff(vec2 p) {
	// round tops, flat bottoms: overlapping discs on a loose grid
	float best = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = floor(p) + vec2(float(x), float(y));
		if (h1(c + 7.0) < 0.52) continue;
		vec2 at = c + 0.5 + 0.3 * (vec2(h1(c), h1(c + 3.0)) - 0.5);
		for (int k = 0; k < 6; k++) {
			float fk = float(k) - 2.5;
			vec2 o = at + vec2(fk * 0.15, 0.0);
			float r = 0.24 - abs(fk) * 0.05 + 0.06 * h1(c + float(k) * 1.7);
			vec2 d = p - o;
			d.y *= d.y < 0.0 ? 3.2 : 1.15;
			best = max(best, (r - length(d)) / r);
		}
	}
	return best;
}
float ridge(float a, float k) { return sin(a * 3.0 + k * 1.7) * 0.5 + sin(a * 7.0 + k * 4.1) * 0.25 + sin(a * 13.0 - k * 2.3) * 0.1; }
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir);
	float h = d.y;
	float ang = atan(d.x, -d.z);
	vec3 c = mix(sky_low, sky_mid, smoothstep(0.02, 0.24, h));
	c = mix(c, sky_top, smoothstep(0.16, 0.8, h));
	if (stars > 0.0) {
		vec2 g = vec2(ang * 42.0, h * 62.0);
		float s = h1(floor(g));
		c += vec3(0.95, 0.95, 1.0) * step(0.972, s) * smoothstep(0.2, 0.0, length(fract(g) - 0.5)) * stars * smoothstep(0.1, 0.3, h) * (0.6 + 0.4 * sin(s * 300.0 + TIME));
	}
	vec3 sd = normalize(vec3(-0.5, 0.3, -1.0));
	float dist = distance(d, sd);
	c += sun_col * exp(-dist * 4.5) * 0.4;
	c = mix(c, sun_col * 1.15, smoothstep(0.092, 0.087, dist));
	vec2 cp = vec2(ang * 3.4 + TIME * 0.004, h * 7.5);
	float pf = puff(cp) * smoothstep(0.08, 0.16, h) * smoothstep(0.75, 0.5, h);
	float top = puff(cp + vec2(0.03, -0.09));
	vec3 cc = mix(cloud, mix(sky_mid, cloud, 0.45), smoothstep(0.3, 0.0, top));
	c = mix(c, cc, smoothstep(0.0, 0.05, pf) * 0.92);
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float t = 0.1 - k * 0.032 + ridge(ang, k * 2.0 + 1.0) * (0.035 - k * 0.008);
		// treetops along the far ridge and in clumps on the nearer ones
		float tr = abs(sin(ang * (70.0 - k * 14.0) + k)) * 0.6 + abs(sin(ang * (113.0 - k * 20.0))) * 0.4;
		float clump = smoothstep(0.35, 0.6, vn(vec2(ang * 5.0 + k * 9.0, k)));
		float tt = t + tr * 0.014 * (1.0 + k * 0.6) * clump;
		vec3 fc = mix(mix(sky_mid, field, 0.42 + k * 0.26), sky_low, smoothstep(t, t - 0.1, h) * (0.3 - k * 0.1));
		float rows = smoothstep(0.35, 0.65, vn(vec2(ang * 3.0 + k * 4.0, h * 40.0)));
		fc *= 0.94 + 0.1 * rows;
		vec3 tc = mix(sky_mid, hill, 0.55 + k * 0.2);
		c = mix(c, tc, smoothstep(tt + 0.0018, tt - 0.0018, h));
		c = mix(c, fc, smoothstep(t + 0.0018, t - 0.0018, h));
	}
	ALBEDO = c * 1.12;
}
