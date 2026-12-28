// Shared look: soft wrapped light, a bright rim, and a haze that hides the
// layers far below. The haze colour follows the level theme.
global uniform vec4 haze : source_color;

float haze_amount(vec3 view_position, mat4 inv_view) {
	float below = inv_view[3].y - (inv_view * vec4(view_position, 1.0)).y;
	return smoothstep(7.5, 17.0, below) * 0.7;
}

vec3 soft_rim(vec3 normal, vec3 view, vec3 color) {
	return color * pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0) * 0.45;
}
