shader_type canvas_item;
// A round hole that opens from the ball. amount 0 is fully open.
uniform float amount = 0.0;
uniform vec2 center = vec2(0.5, 0.35);
uniform float aspect = 0.5625;
void fragment() {
	float d = length((UV - center) * vec2(aspect, 1.0));
	float r = (1.0 - amount) * 1.0;
	COLOR.a *= smoothstep(r - 0.004, r + 0.004, d) * step(0.001, amount);
}
