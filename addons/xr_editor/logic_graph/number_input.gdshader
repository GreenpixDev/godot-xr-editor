// The drums and the clock face of a number (D-199): every part of the input
// is an instance of one MultiMesh, its kind and figures in INSTANCE_CUSTOM,
// its color in COLOR (linear), so that the whole input is a few draw calls.
// Drawn over everything (D-058): no depth test, the instances in order.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// 0 - 9, +, −, ., ×, ✓, ⌨: white on clear, in cells of 128 × 96 pixels, four a row.
uniform sampler2D glyphs : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 dim_digit : source_color = vec4(0.561, 0.592, 0.659, 1.0);
uniform vec4 drum_body : source_color = vec4(0.165, 0.188, 0.231, 1.0);
uniform vec4 drum_cap : source_color = vec4(0.227, 0.259, 0.314, 1.0);
uniform vec4 stroke : source_color = vec4(1.0, 1.0, 1.0, 0.16);
// Meters between digits on a drum, its width and the angle between digits.
uniform float pitch = 0.018;
uniform float drum_width = 0.024;
uniform float digit_angle = 0.6283185;

const float COLUMNS = 4.0;
const float ROWS = 4.0;
const float PLUS = 10.0;
const float MINUS = 11.0;

varying flat vec4 part;
varying vec3 local;
// A drum's own normal, in view space: its far side is not drawn.
varying vec3 facing;

void vertex() {
	part = INSTANCE_CUSTOM;
	local = VERTEX;
	facing = (MODELVIEW_MATRIX * vec4(0.0, VERTEX.y, VERTEX.z, 0.0)).xyz;
	if (abs(NORMAL.x) > 0.5) facing = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// Glyph [index] at [uv] (0 - 1 in its cell, y down), its alpha; the gradients of a continuous uv.
float glyph(float index, vec2 uv, vec2 dx, vec2 dy) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0.0;
	vec2 cell = vec2(mod(index, COLUMNS), floor(index / COLUMNS));
	vec2 size = vec2(1.0 / COLUMNS, 1.0 / ROWS);
	return textureGrad(glyphs, (cell + uv) * size, dx * size, dy * size).a;
}

// The glyph a place's digit [d] shows: 0 - 9, or + and − on the sign's drum ([modulus] 2).
float digit_glyph(float d, float modulus) {
	if (modulus < 5.0) return mod(d, 2.0) > 0.5 ? MINUS : PLUS;
	return mod(d, 10.0);
}

// The concept's opacity [a] as the renderer blends: its page mixes colors as
// they are written (sRGB), the renderer in linear light, where a light 0.08 or a
// dim 0.45 over the dark plate would look far brighter. The opacity that gives
// on the plate (#1d2026) the light the concept's gives there.
float as_drawn(float a) {
	float plate = 0.125;
	float seen = plate + clamp(a, 0.0, 1.0) * (1.0 - plate);
	float light = seen <= 0.04045 ? seen / 12.92 : pow((seen + 0.055) / 1.055, 2.4);
	float under = 0.0144;
	return clamp((light - under) / (1.0 - under), 0.0, 1.0);
}

// A rounded rectangle [extent] wide and high with corners of [radius]: its signed distance at [p].
float box(vec2 p, vec2 extent, float radius) {
	vec2 q = abs(p) - extent + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	int kind = int(part.x + 0.5);
	vec4 color = vec4(0.0);
	vec2 at = local.xy;
	if (kind == 0) {
		// A glyph filling the quad.
		vec2 uv = vec2(at.x + 0.5, 0.5 - at.y);
		color = vec4(COLOR.rgb, as_drawn(COLOR.a) * glyph(part.y, uv, dFdx(uv), dFdy(uv)));
	} else if (kind == 1) {
		// A flat drum: a column of digits rolled to [part.y], the middle one large and white,
		// those off it smaller and paler; a light behind when lit (COLOR.a).
		float down = -at.y * 5.0;
		float f = part.y + down;
		float d = round(f);
		float off = d - part.y;
		float a = abs(off);
		float s = max(0.45, 1.0 - 0.16 * a);
		vec2 uv = vec2(at.x / (0.92 * s) + 0.5, (down - off) * pitch / (pitch * 0.92 * s) + 0.5);
		vec2 even_uv = vec2(at.x / 0.92 + 0.5, f * pitch / (pitch * 0.92));
		float alpha = a > 2.55 ? 0.0 : as_drawn(max(0.0, 1.0 - 0.36 * a) * part.w);
		alpha *= glyph(digit_glyph(d, part.z), uv, dFdx(even_uv) / s, dFdy(even_uv) / s);
		vec3 ink = a < 0.5 ? vec3(1.0) : dim_digit.rgb;
		float behind = as_drawn(COLOR.a);
		color = vec4(mix(vec3(1.0), ink, alpha / max(alpha + behind * (1.0 - alpha), 0.0001)), alpha + behind * (1.0 - alpha));
	} else if (kind >= 2 && kind <= 6) {
		vec2 size = part.zw;
		vec2 p = at * size;
		float edge = max(length(fwidth(p)), 0.00001);
		if (kind == 2 || kind == 3) {
			// A rounded rectangle, filled; a panel (3) with a thin light edge.
			float dist = box(p, size * 0.5, part.y);
			float inside = clamp(0.5 - dist / edge, 0.0, 1.0);
			color = vec4(COLOR.rgb, as_drawn(COLOR.a) * inside);
			if (kind == 3) {
				float line = clamp(0.5 - abs(dist + 0.00085) / edge + 0.00085 / edge, 0.0, 1.0);
				color.rgb = mix(color.rgb, stroke.rgb, line * as_drawn(stroke.a));
			}
		} else if (kind == 4) {
			// A frame: the outline of a rounded rectangle.
			float width = size.y * 7.0 / 96.0;
			float dist = box(p, size * 0.5 - width * 0.5, part.y);
			color = vec4(COLOR.rgb, as_drawn(COLOR.a) * clamp(0.5 - (abs(dist) - width * 0.5) / edge, 0.0, 1.0));
		} else {
			// A disc (5), or a ring (6) with its hole [part.y] of its radius.
			float r = length(p);
			float outer = min(size.x, size.y) * 0.5;
			float inside = clamp(0.5 - (r - outer) / edge, 0.0, 1.0);
			if (kind == 6) inside *= clamp(0.5 + (r - outer * part.y) / edge, 0.0, 1.0);
			color = vec4(COLOR.rgb, as_drawn(COLOR.a) * inside);
		}
	} else if (kind == 7) {
		// A drum in 3D: a cylinder about X, its digits on its side rolled to [part.y];
		// those turned away fade, the front one white. Its far side is not drawn.
		if (dot(facing, -VERTEX) < 0.0) discard;
		if (UV.y < 0.0) {
			color = vec4(drum_cap.rgb, 1.0);
		} else {
			float angle = atan(-local.y, local.z);
			float f = angle / digit_angle + part.y;
			float d = round(f);
			float turned = angle - (f - d) * digit_angle;
			float c = cos(turned);
			float alpha = as_drawn((c > 0.05 ? pow(c, 1.4) : 0.0) * part.w);
			vec2 uv = vec2(local.x / (drum_width * 0.86) + 0.5, (f - d) / 0.9 + 0.5);
			vec2 even_uv = vec2(uv.x, f / 0.9);
			alpha *= glyph(digit_glyph(d, part.z), uv, dFdx(even_uv), dFdy(even_uv));
			vec3 ink = abs(turned) < digit_angle * 0.5 ? vec3(1.0) : dim_digit.rgb;
			vec3 body = drum_body.rgb * (0.55 + 0.45 * max(cos(angle), 0.0));
			color = vec4(mix(body, ink, alpha), 1.0);
		}
		color.rgb = mix(color.rgb, vec3(1.0), as_drawn(COLOR.a));
	}
	if (color.a < 0.002) discard;
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
