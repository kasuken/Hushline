shader_type canvas_item;

uniform bool rain = true;
uniform float damage = 0.0;
uniform float alarm = 0.0;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec2 pt = UV * vec2(1440.0, 810.0);
	float edge = smoothstep(0.26, 0.74, length(UV - 0.5));
	float noise = hash(floor(pt * 1.5));
	float alpha = edge * 0.46 + noise * 0.072;
	vec3 color = mix(vec3(0.01, 0.02, 0.04), vec3(0.65, 0.01, 0.04), alarm * edge);
	color = mix(color, vec3(0.98, 0.09, 0.04), damage);
	if (rain && pt.y > 76.0 && pt.y < 554.0 && pt.x > 470.0) {
		vec2 wind = vec2(pt.x + pt.y * 0.27, pt.y - TIME * 390.0);
		vec2 cell = wind / vec2(21.0, 68.0);
		float seed = hash(floor(cell));
		vec2 local = fract(cell);
		float streak = (1.0 - smoothstep(0.0, 0.037, abs(local.x - seed)))
			* smoothstep(0.66, 1.0, local.y) * step(0.5, seed);
		color += vec3(streak);
		alpha += 0.18 * streak;
	}
	COLOR = vec4(color, alpha + damage * edge * 0.42);
}
