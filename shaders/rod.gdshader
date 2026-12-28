shader_type spatial;
#include "soft_light.gdshaderinc"
// A candy cane. The stripes also show the player how fast the rod turns.
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.7, 0.8, 1.0);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float turn = fract(atan(local.x, local.z) / TAU * 3.0 + local.y * 0.16);
	float edge = max(fwidth(local.y) * 0.16, 0.004) * 1.5;
	float stripe = smoothstep(0.28 - edge, 0.28 + edge, abs(turn - 0.5));
	vec3 color = mix(color_b.rgb, color_a.rgb * vec3(0.95, 0.89, 0.88), stripe);
	float h = haze_amount(VERTEX, INV_VIEW_MATRIX);
	ALBEDO = color * (1.0 - h);
	EMISSION = soft_rim(NORMAL, VIEW, color) * (1.0 - h) + haze.rgb * h;
	SPECULAR = 0.0;
}

void light() {
	float wrap = smoothstep(-0.6, 1.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * mix(0.62, 1.0, ATTENUATION);
}
