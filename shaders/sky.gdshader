shader_type canvas_item;
uniform vec4 top : source_color;
uniform vec4 bottom : source_color;
uniform vec4 glow : source_color;
uniform float stars = 0.0;
// Camera angle and height, so the lights drift as the player descends.
uniform vec2 drift = vec2(0.0);
uniform float aspect = 0.5625;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec3 color = mix(top.rgb, bottom.rgb, smoothstep(0.0, 1.0, uv.y));
	vec2 p = vec2(uv.x * aspect, uv.y);
	color += glow.rgb * exp(-7.0 * length((p - vec2(aspect * 0.5, 0.36)) * vec2(1.3, 1.0))) * 0.55;
	for (int layer = 0; layer < 2; layer++) {
		float size = layer == 0 ? 3.5 : 6.0;
		vec2 g = p * size + drift * (layer == 0 ? 0.5 : 0.25) + float(layer) * 7.3;
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 c = fract(g) - vec2(0.35 + 0.3 * h, 0.35 + 0.3 * fract(h * 17.0));
		float r = 0.1 + 0.2 * fract(h * 31.0);
		float soft = smoothstep(r, r - 0.05, length(c));
		color += mix(glow.rgb, vec3(1.0), 0.4) * soft * 0.10 * step(0.45, h) * (0.6 + 0.4 * sin(TIME * 0.8 + h * 40.0));
	}
	if (stars > 0.0) {
		vec2 g = p * 26.0 + drift * 0.3;
		float h = hash(floor(g));
		float d = length(fract(g) - 0.5);
		color += vec3(1.0, 0.95, 0.85) * smoothstep(0.12, 0.0, d) * step(0.86, h) * stars * (0.5 + 0.5 * sin(TIME * 2.0 + h * 90.0));
	}
	COLOR = vec4(color, 1.0);
}
