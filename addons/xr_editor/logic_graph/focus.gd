@tool
class_name XREBlueprintFocus
extends RefCounted
## Focus on what a ray is on in the graph (D-072). With many blocks their
## ports and wires are hard to follow; a card under a ray, or a variable's
## box, is in focus with its ports, details, adapters and wires, and the
## rest is out of it. Two settings: [constant XREFeatureSettings.FOCUS] lights
## what is in focus, [constant XREFeatureSettings.DEFOCUS] makes the rest
## darker or see-through. A port or a detail under the ray grows as before,
## over the focus of its card.
##
## A look is painted on a node and every geometry under it: its material is
## swapped for a lighter or darker copy, made once for each material and kept
## in its meta, and the one it had is kept in the geometry's meta; a label's
## color is darkened. See-through is a layer of [method XREBlueprintFade.set_seen].
## A geometry with the meta [code]painted[/code] has its material set by its
## owner (a card's frame) and only takes the transparency.
##
## With Focus on Front (D-075) what is in focus is painted [constant TOP]: as
## it is, but drawn over everything — its materials' copies skip the depth
## test, its labels too, it goes through the transparent pass (a faint layer
## of [XREBlueprintFade]), so that nothing transparent drawn after it, as a
## panel, covers it, and it is sorted after the rest of the graph, as the
## petals are over the cards (D-062). Without the depth test its own parts are
## sorted by how far toward its front they stand: a socket under the token in
## it, the face under its ports, labels last. The hands' rays are drawn over
## it in turn ([method XREHand.set_on_top]).
##
## A node with volume (Graph space Riser, the meta [constant SOLID]) can't be
## sorted so: from above, its lower end would show through it (D-191). Its solid
## parts keep their materials and depth test, and are drawn over the graph after
## an unseen box of their size ([constant COVER]) has taken the depth there back
## to the farthest; its labels and tag boards lie over them as a card's do.

## How a card, a wire or a box is in focus: as it is, the focus, the end of
## a wire in focus or a port a wire may end on (as it is), out of focus.
const NORMAL := 0
const FOCUSED := 1
const KEPT := 2
const OUT := 3
## How it is painted: as it is, lighter, darker, as it is over everything (D-075).
const PLAIN := 0
const LIT := 1
const DARK := 2
const TOP := 3
## A solid part's material under [constant TOP] that isn't of the overlays' render priority.
const RAISED := 4
## Meta of a node with volume, and the name of its cover.
const SOLID := &"solid"
const COVER := &"FrontCover"
## When a solid node's cover and its solid parts are drawn under [constant TOP]: after the rest of the
## graph and each node's cover before any node's parts. What lies over them keeps this much of its order
## front to back.
const COVER_SORTING := TOP_SORTING - 30.0
const SOLID_SORTING := TOP_SORTING - 10.0
const SOLID_ORDER := 0.05
## How much a cover is larger than the parts it was laid on, each way, in meters.
const COVER_MARGIN := 0.012
## How much later than the rest of the graph what is painted [constant TOP]
## is drawn; how much later for each meter its part stands toward the front
## of what is painted (a card), so that its parts are drawn back to front
## with no depth test; how much later a label than a geometry where it stands;
## how much of it is seen, just under all of it, for the transparent pass.
const TOP_SORTING := 100.0
const DEPTH_SORTING := 1000.0
const TEXT_SORTING := 0.5
const TOP_SEEN := 0.999
static var _cover_look: ShaderMaterial
static var _cover_box: BoxMesh
## How far toward white what is in focus goes, how bright what is out of
## focus stays with Dim, and how much of it is seen with Transparent.
const LIGHT := 0.3
const DIM := 0.35
const SEEN := 0.25
## The frame of a card in focus.
const FRAME := Color("ffd75e")


## Paints [param node] and every geometry under it [param paint_as]: [constant LIT],
## [constant DARK], [constant TOP] or back [constant PLAIN].
## [param root] is what its parts are sorted in with [constant TOP]: [param node] if null.
static func paint(node: Node, paint_as: int, root: Node3D = null) -> void:
	if root == null: root = node as Node3D
	if node.name == COVER: return
	var geometry_node := node as GeometryInstance3D
	var solid := paint_as == TOP and geometry_node != null and root != null and root.has_meta(SOLID) and is_solid(geometry_node, root)
	if geometry_node != null: raise(geometry_node, paint_as == TOP, root)
	var label := node as Label3D
	if label != null:
		if paint_as == DARK and not label.has_meta(&"unpainted"):
			label.set_meta(&"unpainted", [label.modulate, label.outline_modulate])
			label.modulate = _darker(label.modulate)
			label.outline_modulate = _darker(label.outline_modulate)
		elif paint_as != DARK and label.has_meta(&"unpainted"):
			var before: Array = label.get_meta(&"unpainted")
			label.modulate = before[0]
			label.outline_modulate = before[1]
			label.remove_meta(&"unpainted")
	elif node is GeometryInstance3D and not node.has_meta(&"painted"):
		var geometry := node as GeometryInstance3D
		var own: Material = geometry.get_meta(&"unpainted") if geometry.has_meta(&"unpainted") else geometry.material_override
		if paint_as == PLAIN:
			if geometry.has_meta(&"unpainted"):
				geometry.material_override = own
				geometry.remove_meta(&"unpainted")
		elif own != null:
			geometry.set_meta(&"unpainted", own)
			geometry.material_override = variant(own, RAISED if solid else paint_as)
	for child: Node in node.get_children(): paint(child, paint_as, root)
	if node == root and root.has_meta(SOLID): _cover(root, paint_as == TOP)


## Whether [param geometry] of the solid node [param root] is of its volume: not text, nor on a name
## tag's board.
static func is_solid(geometry: GeometryInstance3D, root: Node) -> bool:
	return geometry is MeshInstance3D and XRERiserTags.board_of(geometry, root) == null


## Lays the cover of the solid node [param root] round its parts as they stand, if it is shown: as it is
## painted [constant TOP], and as it is stretched while it is.
static func lay_cover(root: Node3D) -> void:
	var cover := root.get_node_or_null(NodePath(COVER)) as MeshInstance3D
	if cover == null or not cover.visible: return
	var bounds := _bounds(root, root, Transform3D.IDENTITY, AABB()).grow(COVER_MARGIN)
	cover.transform = Transform3D(Basis.from_scale(bounds.size), bounds.get_center())


## Shows the cover of the solid node [param root], made the first time, or hides it.
static func _cover(root: Node3D, shown: bool) -> void:
	var cover := root.get_node_or_null(NodePath(COVER)) as MeshInstance3D
	if cover == null:
		if not shown: return
		cover = XRERig.create_vr_mesh(_unit_box(), _cover_material())
		cover.name = COVER
		cover.set_meta(&"painted", true)
		cover.sorting_offset = COVER_SORTING
		root.add_child(cover)
	cover.visible = shown
	lay_cover(root)


## The bounds, in [param root]'s axes, of the shown solid parts under [param node], placed at [param place].
static func _bounds(node: Node, root: Node3D, place: Transform3D, bounds: AABB) -> AABB:
	for child: Node in node.get_children():
		var part := child as Node3D
		if part == null or not part.visible or part.name == COVER: continue
		var at := place * part.transform
		var geometry := part as MeshInstance3D
		if geometry != null and geometry.mesh != null and is_solid(geometry, root):
			var box := at * geometry.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
		bounds = _bounds(part, root, at, bounds)
	return bounds


static func _unit_box() -> BoxMesh:
	if _cover_box == null: _cover_box = BoxMesh.new()
	return _cover_box


## Writes the farthest depth wherever anything stands before it, and no colour: passing only where it is
## farther than what is there, with the vertices put on the far plane. Its alpha is a uniform's, zero:
## written as the constant 0.0 it hung Quest 2's GPU (Adreno 650, Mobile renderer) at its first draw (D-196).
static func _cover_material() -> ShaderMaterial:
	if _cover_look != null: return _cover_look
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, depth_test_inverted, depth_draw_always, cull_front, shadows_disabled, fog_disabled;
uniform float seen = 0.0;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = vec4(clip.xy, 0.0, clip.w);
}
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = seen;
}
"""
	_cover_look = ShaderMaterial.new()
	_cover_look.shader = shader
	_cover_look.render_priority = Material.RENDER_PRIORITY_MAX
	return _cover_look


## Gives [param label] the colour [param color] as [method paint] left it:
## darker while it is painted [constant DARK] (D-114).
static func recolor(label: Label3D, color: Color) -> void:
	if not label.has_meta(&"unpainted"):
		label.modulate = color
		return
	var before: Array = label.get_meta(&"unpainted")
	before[0] = color
	label.modulate = _darker(color)


## Draws [param geometry] over the rest of the graph, or as before (D-075):
## in the transparent pass, sorted [constant TOP_SORTING] later and more the
## farther toward the front of [param root] it stands, a label after a
## geometry and with no depth test; what it had is kept in its meta.
static func raise(geometry: GeometryInstance3D, enabled: bool, root: Node3D = null) -> void:
	if enabled == geometry.has_meta(&"untop"): return
	var label := geometry as Label3D
	XREBlueprintFade.set_layer(geometry, &"top", TOP_SEEN if enabled else 1.0)
	if enabled:
		geometry.set_meta(&"untop", Vector2(geometry.sorting_offset, 1.0 if label != null and label.no_depth_test else 0.0))
		var front := 0.0
		if root != null and root != geometry and root.is_inside_tree() and geometry.is_inside_tree():
			front = (root.global_transform.affine_inverse() * geometry.global_transform * geometry.get_aabb().get_center()).z
		var text := TEXT_SORTING if label != null else 0.0
		if root == null or not root.has_meta(SOLID): geometry.sorting_offset += TOP_SORTING + front * DEPTH_SORTING + text
		elif is_solid(geometry, root): geometry.sorting_offset += SOLID_SORTING
		else: geometry.sorting_offset += TOP_SORTING + front * DEPTH_SORTING * SOLID_ORDER + text
		if label != null: label.no_depth_test = true
		return
	var before: Vector2 = geometry.get_meta(&"untop")
	geometry.sorting_offset = before.x
	if label != null: label.no_depth_test = before.y > 0.5
	geometry.remove_meta(&"untop")


## [param material] painted [param paint_as]: itself for [constant PLAIN], else
## a copy, lighter, darker or skipping the depth test, made once and kept in its meta.
static func variant(material: Material, paint_as: int) -> Material:
	if material == null or paint_as == PLAIN: return material
	if paint_as == RAISED and material.render_priority == Material.RENDER_PRIORITY_MAX: return material
	var key := &"focus_lit" if paint_as == LIT else &"focus_dark" if paint_as == DARK else &"focus_raised" if paint_as == RAISED else &"focus_top"
	if material.has_meta(key): return material.get_meta(key)
	var copy := material.duplicate() as Material
	for meta: StringName in [&"focus_lit", &"focus_dark", &"focus_top", &"focus_raised"]:
		if copy.has_meta(meta): copy.remove_meta(meta)
	if paint_as == RAISED:
		copy.render_priority = Material.RENDER_PRIORITY_MAX
		if copy is BaseMaterial3D: (copy as BaseMaterial3D).depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	elif copy is BaseMaterial3D:
		var standard := copy as BaseMaterial3D
		if paint_as == TOP:
			standard.no_depth_test = true
			standard.render_priority = Material.RENDER_PRIORITY_MAX
		else: standard.albedo_color = _changed(standard.albedo_color, paint_as)
	elif copy is ShaderMaterial:
		var shader := copy as ShaderMaterial
		if paint_as == TOP:
			shader.shader = _top_shader(shader.shader)
			shader.render_priority = Material.RENDER_PRIORITY_MAX
		else:
			for parameter: StringName in [&"tint", &"face_tint"]:
				var value: Variant = shader.get_shader_parameter(parameter)
				if value is Color: shader.set_shader_parameter(parameter, _changed(value as Color, paint_as))
	material.set_meta(key, copy)
	return copy


## [param shader] skipping the depth test: a copy made once and kept in its meta.
static func _top_shader(shader: Shader) -> Shader:
	if shader == null or shader.code.contains("depth_test_disabled"): return shader
	if shader.has_meta(&"focus_top"): return shader.get_meta(&"focus_top")
	var copy := Shader.new()
	copy.code = shader.code.replace("render_mode ", "render_mode depth_test_disabled, ")
	shader.set_meta(&"focus_top", copy)
	return copy


static func _changed(color: Color, paint_as: int) -> Color:
	if paint_as == LIT:
		var lighter := color.lerp(Color.WHITE, LIGHT)
		return Color(lighter.r, lighter.g, lighter.b, color.a)
	return _darker(color)


static func _darker(color: Color) -> Color:
	return Color(color.r * DIM, color.g * DIM, color.b * DIM, color.a)
