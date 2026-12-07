@tool
class_name XRERiserTags
extends RefCounted
## The plates and text of the name tags of Riser's connectors (D-186): each turns to the eye about the
## middle of its board, upright, in the vertex shader, as a billboard turned to the camera's place (mockup
## https://claude.ai/artifact/BwkHUjYgywkoSR9WDhx8wJ). A board is a node with the meta [constant BOARD];
## its plates' meshes are about its middle. Drawn alone a plate turns about its own origin; merged
## ([XRECardMerge]) each vertex is the board's middle plus its place on the board, the middle in CUSTOM0.
## The engine's billboard is not used: it is flat to the view, so it rolls with the head.

## Meta of a tag's board.
const BOARD := &"board"

## The eye is the main camera's place, the same for both eyes. Straight over or under a board its side
## leans to the camera's right, so that the board never spins. A board is seen in its place but tested
## against the depth as if [constant OVER] nearer the eye: wires and arrows just before it, and the node it
## is by, pass behind it (the author, 2026-12-05).
const _TURN := """
const float OVER = @OVER@;
void vertex() {
	vec3 pivot = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 z = normalize(MAIN_CAM_INV_VIEW_MATRIX[3].xyz - pivot);
	vec3 side = cross(vec3(0.0, 1.0, 0.0), z) + MAIN_CAM_INV_VIEW_MATRIX[0].xyz * 0.05;
	vec3 x = normalize(side - z * dot(side, z));
	vec3 y = cross(z, x);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * size, 0.0), vec4(y * size, 0.0), vec4(z * size, 0.0), vec4(pivot, 1.0));
	VERTEX = VERTEX - CUSTOM0.xyz;
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * seen;
	vec4 nearer = PROJECTION_MATRIX * vec4(seen.xyz * max(1.0 - OVER / length(seen.xyz), 0.25), 1.0);
	POSITION = vec4(clip.xy, nearer.z / nearer.w * clip.w, clip.w);
}
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
"""

## How far nearer the eye a board is tested against the depth than it is seen, in meters; a ray is on a board
## that far before what is behind it too.
const OVER := 0.08

static var _shader: Shader
static var _text: Shader
static var _text_top: Shader
static var _materials: Dictionary[Color, ShaderMaterial] = {}


## The shader of a board's plates: unlit and see-through by its alpha, [code]tint[/code] times the
## vertices' colour (sRGB), which a merge gives them.
static func shader() -> Shader:
	if _shader != null: return _shader
	_shader = Shader.new()
	_shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
""" + _TURN.replace("@OVER@", str(OVER)) + """
void fragment() {
	ALBEDO = to_linear(COLOR.rgb) * tint.rgb;
	ALPHA = COLOR.a * tint.a;
}
"""
	return _shader


## The shader of the boards' merged text, [param top] over everything: Label3D's unshaded alpha-blended
## material (its MSDF sampling as BaseMaterial3D's, a bitmap font where [code]pixel_range[/code] is 0),
## turned as the plates.
static func text_shader(top: bool) -> Shader:
	var result := _text_top if top else _text
	if result != null: return result
	result = Shader.new()
	result.code = """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled%s;
uniform sampler2D atlas : filter_linear_mipmap;
uniform float pixel_range = 0.0;
uniform float outline_size = 0.0;
""" % (", depth_test_disabled" if top else "") + _TURN.replace("@OVER@", str(OVER)) + """
void fragment() {
	vec4 texel = texture(atlas, UV);
	if (pixel_range > 0.0) {
		vec2 range = vec2(pixel_range) / vec2(textureSize(atlas, 0));
		float pixels = max(0.5 * dot(range, vec2(1.0) / fwidth(UV)), 1.0);
		float distance = max(min(texel.r, texel.g), min(max(texel.r, texel.g), texel.b));
		float alpha = clamp((distance - 0.5) * pixels + 0.5, 0.0, 1.0);
		if (outline_size > 0.0) {
			float reach = clamp(outline_size, 0.0, pixel_range / 2.0 - 1.0) / pixel_range;
			alpha = clamp((min(distance, texel.a) - 0.5 + reach) * pixels, 0.0, 1.0);
		}
		texel = vec4(1.0, 1.0, 1.0, alpha);
	} else {
		texel.rgb = to_linear(texel.rgb);
	}
	ALBEDO = to_linear(COLOR.rgb) * texel.rgb;
	ALPHA = COLOR.a * texel.a;
}
"""
	if top: _text_top = result
	else: _text = result
	return result


## The material of a plate in [param color], drawn as a card's overlay parts are.
static func material(color: Color) -> ShaderMaterial:
	if _materials.has(color): return _materials[color]
	var result := ShaderMaterial.new()
	result.shader = shader()
	result.render_priority = Material.RENDER_PRIORITY_MAX
	result.set_shader_parameter(&"tint", color)
	_materials[color] = result
	return result


## A mesh of a plate's triangles [param vertices] about the board's middle, its bounds a cube that holds it
## however it turns.
static func plate(vertices: PackedVector3Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.BACK)
	var pivots := PackedFloat32Array()
	pivots.resize(vertices.size() * 3)
	var reach := 0.0
	for vertex: Vector3 in vertices: reach = maxf(reach, vertex.length())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_CUSTOM0] = pivots
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	return mesh


## Where the ray from [param origin] along [param direction] meets a board's plate, in the units of
## [param direction] (the plate as the shader turns it, to the eye at [param head], about the world's
## vertical [param up]; all in one space), or -1.0 if it misses the plate [param half] wide and high from
## its middle [param pivot], or is past [param maximum]. The ray's end lies on the plate, not on a box round it.
static func hit(origin: Vector3, direction: Vector3, pivot: Vector3, head: Vector3, up: Vector3, half: Vector2, maximum: float) -> float:
	var z := head - pivot
	if z.is_zero_approx(): return -1.0
	z = z.normalized()
	var across := direction.dot(z)
	if absf(across) < 0.000001: return -1.0
	var distance := (pivot - origin).dot(z) / across
	if distance < 0.0 or distance > maximum: return -1.0
	var side := up.cross(z)
	var x := side.normalized() if not side.is_zero_approx() else (Vector3.RIGHT - z * z.x).normalized()
	var off := origin + direction * distance - pivot
	if absf(off.dot(x)) > half.x or absf(off.dot(z.cross(x))) > half.y: return -1.0
	return distance


## The board [param part] is on, between it and [param card] (itself included), else null.
static func board_of(part: Node, card: Node) -> Node3D:
	var node := part
	while node != null:
		if node.has_meta(BOARD): return node as Node3D
		if node == card: break
		node = node.get_parent()
	return null
