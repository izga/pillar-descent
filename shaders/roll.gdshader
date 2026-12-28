shader_type canvas_item;
// Rainbow light around the screen edge while Plop is on a roll.
uniform float amount = 0.0;

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float edge = max(smoothstep(0.72, 1.0, p.x), smoothstep(0.86, 1.0, p.y) * 0.8);
	vec3 rainbow = 0.6 + 0.4 * cos(6.2831 * (UV.y * 1.2 + UV.x * 0.4 - TIME * 0.6) + vec3(0.0, 2.1, 4.2));
	COLOR = vec4(rainbow, edge * amount * (0.55 + 0.15 * sin(TIME * 9.0)));
}
