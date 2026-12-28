shader_type spatial;
#include "soft_light.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform float gloss = 0.35;
uniform float glow = 0.0;

void fragment() {
	vec3 color = COLOR.rgb * tint.rgb;
	float h = haze_amount(VERTEX, INV_VIEW_MATRIX);
	ALBEDO = color * (1.0 - h);
	SPECULAR = 0.0;
	EMISSION = (soft_rim(NORMAL, VIEW, mix(color, vec3(1.0), 0.4)) + color * glow) * (1.0 - h) + haze.rgb * h;
}

void light() {
	float wrap = smoothstep(-0.45, 1.0, dot(NORMAL, LIGHT));
	float shade = mix(0.42, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * shade;
	float highlight = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 48.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * highlight * gloss * ATTENUATION;
}
