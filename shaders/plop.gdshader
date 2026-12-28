shader_type spatial;
// Plop's body and face. The face is drawn with maths, so it stays sharp at any
// size and every expression is a mix of these numbers.
uniform vec4 body : source_color = vec4(1.0, 0.72, 0.16, 1.0);
uniform vec4 stripe : source_color = vec4(1.0, 0.86, 0.42, 1.0);
uniform mat3 spin = mat3(1.0);
uniform vec2 look = vec2(0.0);
uniform float eye_size = 1.0;
uniform float pupil_size = 1.0;
uniform float lid = 0.0;
uniform float mouth_open = 0.0;
uniform float mouth_curve = 1.0;
uniform float mouth_width = 1.0;
// 0 open, 1 crosses, 2 happy arcs, 3 dizzy spirals
uniform int eye_mode = 0;
uniform float glow = 0.0;
varying vec3 local;

void vertex() {
	local = normalize(VERTEX);
}

float disc(vec2 p, vec2 r) {
	float d = (length(p / r) - 1.0) * min(r.x, r.y);
	return 1.0 - smoothstep(-fwidth(d), fwidth(d), d);
}

float line(vec2 p, vec2 a, vec2 b, float r) {
	vec2 ab = b - a;
	float d = length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)) - r;
	return 1.0 - smoothstep(-fwidth(d), fwidth(d), d);
}

void fragment() {
	vec3 q = spin * local;
	float sector = abs(fract(atan(q.x, q.y) / TAU * 3.0) - 0.5);
	vec3 color = mix(body.rgb, stripe.rgb, smoothstep(0.24, 0.27, sector) * 0.8);
	vec3 ink = vec3(0.045, 0.02, 0.07);
	if (local.z > 0.0) {
		vec2 p = local.xy - vec2(look.x * 0.16, look.y * 0.12);
		for (float s = -1.0; s < 2.0; s += 2.0) {
			color = mix(color, vec3(1.0, 0.25, 0.3), disc(p - vec2(s * 0.62, -0.2), vec2(0.15, 0.1)) * 0.6);
			vec2 e = p - vec2(s * 0.31, 0.14);
			if (eye_mode == 0) {
				vec2 r = vec2(0.27, 0.32) * eye_size;
				float white = disc(e, r);
				vec2 pupil = e - look * 0.1 * eye_size;
				vec3 eye = mix(vec3(1.0), ink, disc(pupil, vec2(0.15, 0.17) * pupil_size));
				eye = mix(eye, vec3(1.0), disc(pupil - vec2(0.05, 0.07), vec2(0.05)));
				float cut = e.y - r.y * (1.0 - 2.0 * lid);
				eye = mix(eye, body.rgb * 0.8, smoothstep(-0.015, 0.015, cut) * step(0.01, lid));
				eye = mix(eye, ink, (1.0 - smoothstep(0.02, 0.035, abs(cut))) * step(0.01, lid));
				float shut = step(0.9, lid);
				float lash = max(line(e, vec2(-0.18, 0.03), vec2(0.0, -0.09), 0.04), line(e, vec2(0.18, 0.03), vec2(0.0, -0.09), 0.04));
				color = mix(mix(color, eye, white), mix(color, ink, lash), shut);
			} else if (eye_mode == 1) {
				color = mix(color, ink, max(line(e, vec2(-0.16), vec2(0.16), 0.045), line(e, vec2(-0.16, 0.16), vec2(0.16, -0.16), 0.045)));
			} else if (eye_mode == 2) {
				float arc = max(line(e, vec2(-0.18, -0.07), vec2(0.0, 0.12), 0.045), line(e, vec2(0.18, -0.07), vec2(0.0, 0.12), 0.045));
				color = mix(color, ink, arc);
			} else {
				float swirl = sin(length(e) * 48.0 - atan(e.y, e.x) * s + TIME * 9.0);
				color = mix(color, mix(vec3(1.0), ink, smoothstep(-0.2, 0.2, swirl)), disc(e, vec2(0.27)));
			}
		}
		vec2 m = p - vec2(0.0, -0.36);
		float w = 0.2 * mouth_width;
		if (mouth_open > 0.05) {
			vec2 r = vec2(w, 0.24 * mouth_open);
			float hole = disc(m, r);
			vec3 inside = mix(vec3(0.3, 0.02, 0.07), vec3(1.0, 0.35, 0.42), disc(m + vec2(0.0, r.y * 0.75), r * vec2(0.8, 0.7)));
			color = mix(color, inside, hole);
		} else {
			float y = m.y + 0.05 * mouth_curve - mouth_curve * 0.1 * pow(m.x / w, 2.0);
			float d = max(abs(y) - 0.032, abs(m.x) - w);
			color = mix(color, ink, 1.0 - smoothstep(-0.01, 0.01, d));
		}
	}
	ALBEDO = color;
	SPECULAR = 0.0;
	EMISSION = color * (0.12 + glow) + vec3(1.0, 0.95, 0.8) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.35;
}

void light() {
	float wrap = smoothstep(-0.7, 0.9, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0) * 0.5;
}
