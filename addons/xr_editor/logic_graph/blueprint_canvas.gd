@tool
class_name XREBlueprintCanvas
extends Node3D
## Spatial cards and typed ports over the same resource used by GraphEdit.
## Cached card/port arrays are picked analytically; wires reuse meshes during dragging.
## Cards turn to the head as [constant XREFeatureSettings.NODE_FACING] says — all,
## only the shorthands, or none, which stand in their graph's or part's
## orientation — and are flat or solid as [constant XREFeatureSettings.NODE_VOLUME]
## says ([method set_node_modes], D-115, after D-039's Node display). A card
## that doesn't turn shows from behind its blank back or its face as a
## mirror's ([constant XREFeatureSettings.NODE_BACK]); a card that turns lays
## itself out as a mirror's past 90° from its front with
## [constant XREFeatureSettings.CARD_MIRROR]. The graph, or each of its parts,
## may turn to the head ([constant XREFeatureSettings.GRAPH_TURN],
## [method set_turn_modes]); wires may carry arrowheads ([method set_arrow_modes]). Ports are drawn as
## [constant XREFeatureSettings.PORT_DISPLAY] says ([method set_port_display],
## D-043): flat discs, or shaded spheres standing out of the face. A port under
## a ray grows, as the plus and the trash do, and one wire on it thickens: the
## one a click on the port would detach (D-044, D-045). With several wires on a port,
## the height the ray meets the port at picks one: the higher the hit, the
## higher the wire's other end.
##
## Parameters show on the cards as the parameter settings say
## ([method set_parameter_modes], D-052): literals as tokens — pucks in slots,
## or plugs in the ports — in the rows of their ports or in square sockets for
## settings without a port; the target's member after the Target ("Target ·
## visible") and an event's Source; Play Animation's Finished output for its
## wait; a Variable socket wired to its variable's box, which stands among the
## cards and moves as they do (D-078, [XREBlueprintBoxes]).
##
## An operator (D-065: Equal and the Operator blocks) is a small card as in
## Unreal: no title, its inputs and their tokens on the left, its symbol in the
## middle, its result on the right; its trash and plus stand above it.
##
## The cards and boxes a ray is on are in focus (D-072, [method set_focus]):
## lit with their ports, details and wires as [constant XREFeatureSettings.FOCUS]
## says, or drawn over everything with them (D-075), the rest darker or
## see-through as [constant XREFeatureSettings.DEFOCUS] says.
##
## A wire to a variable's box or to a scene object may be a link (D-074,
## [XREBlueprintLinks]): a plug in its port with a ring at its far end, the
## variable's name or the object's projection on it as
## [constant XREFeatureSettings.LINK_PREVIEW] says, and the wire hidden — or
## drawn faint from the ring, in focus or always, as
## [constant XREFeatureSettings.LINK_WIRES] says ([method set_link_modes]).
##
## With [constant XREFeatureSettings.WIRE_BENDS] on ([method set_bends_shown],
## D-081) a wire goes smoothly through its bends, drawn as knots, one tube from
## each bend to the next; the ray picks wires and knots too, behind ports and
## the cards' buttons. A drag previews bends here and [method commit_bends]
## keeps them as one edit.
##
## [constant XREFeatureSettings.NODE_STYLE] ([method set_style], D-099) says
## what a card shows of its block: as before, or as an archetype — a header in
## its group's color with its icon ([XREBlueprintIcons]), none on a pure
## function, framed in its result's color, and a trash only on the card in focus.
## An archetype's operator is a sign ([XREBlueprintShapes], D-100): a circle, a
## diamond or a pill in its result's color, and so are math functions as
## [constant XREFeatureSettings.NODE_SHRINK] says ([method set_shrink]).
## An archetype's card (D-101) has its execution In and Then on its header's
## edges, its target — Target, Source or Variable — on the row under it, an
## event's policy as a chip in its header; its header says the operation or
## the member, as [constant XREFeatureSettings.NODE_HEADING] or its block's
## [code]vr_heading[/code] says ([method heading_of]); ⇄ by its trash switches it.
## Further, as Node shrink says, a block may be a bead (D-103): a circle in its
## group's colour with the execution's white rim, or a pure function's ring in
## its result's colour, its icon inside, its ports on its arcs.

const PIXEL_SIZE := 0.0009
const CARD_WIDTH := 0.26
const CARD_THICKNESS := 0.001
## Depth of a solid card (Node volume 3D): it reads as a solid from the side,
## and is thinner than a port's 2 cm, so that ports on its edge stand out of
## its faces too (D-115; 3 cm before).
const CUBOID_DEPTH := 0.012
const ROW_HEIGHT := 0.045
const PORT_RADIUS := 0.010
const PORT_DEPTH := 0.001
## How far a collection port's grid stands out of the port (D-143): past a lit
## wire's tube, 2.2 mm and as much grown, so that the wire runs under it.
const GRID_LIFT := 0.005
const PORT_SIZE := Vector3(PORT_RADIUS * 2.0, PORT_RADIUS * 2.0, PORT_DEPTH * 2.0)
const PORT_HIT_MARGIN := 0.006
## How far past its plate's edge a ray still counts on a Riser tag.
const TAG_HIT_MARGIN := 0.002
## How far a sphere port's center stands out of the card's face, in its radii.
const SPHERE_LIFT := 0.35
## How much a port, the plus or the trash grows under a ray, and a port that a wire may end on.
const HOVER_SCALE := 1.6
const COMPATIBLE_SCALE := 1.3
## How much thicker the wire a click would detach is drawn, in meters added
## to its radius: twice the tube's 2.2 mm (D-045).
const LIT_WIRE_GROW := 0.0022
const PLUS_RADIUS := 0.010
## The copy button's color (D-093): a light blue, as neither the plus's white nor the trash's pink.
const COPY_COLOR := Color("a9d4ff")
## A call of the graph's own function opens its body by a box with an arrow
## going in, in the teal of its header (docs/blueprint_functions.md); a pure
## one's in the color of its frame.
const OPEN_COLOR := Color("6fd3dc")
## An Entry's pure switch on its header: its pill, on in the green of a
## number, off grey, and how large; the hourglass of a call whose body waits.
const PURE_ON := Color("7be5b3")
const PURE_OFF := Color("3a3f49")
const PURE_SIZE := Vector2(0.026, 0.014)
const WAIT_COLOR := Color("f2d878")
const TOUCH_RADIUS := 0.035
## Lift only the contact dot towards the controller; ray picking stays unchanged.
const HIT_DOT_OFFSET := 0.012
## Colors of the port types of [XREBlueprintGraph], as the 2D view has them:
## execution, any value, bool, int (lime, apart from float since D-080), float
## (sea green), text, the vectors, object, color.
# The built-in compound values (D-139): vectors blue, whole vectors green, boxes teal, a rotation violet, transforms orange.
const COLORS: Array[Color] = [Color("eeeeee"), Color("63c6ea"), Color("e8879b"), Color("b4e05a"), Color("7be5b3"), Color("e5b57b"), Color("89adff"), Color("89adff"), Color("b991eb"), Color("f2d878"), Color("89adff"), Color("9fd36a"), Color("9fd36a"), Color("6fc3c8"), Color("6fc3c8"), Color("c38bf0"), Color("f0a35e"), Color("f0a35e"), Color("f0a35e"), Color("6fc3c8")]


## The colour of port category [param type] ([constant COLORS]): a
## collection's is its element's, a dictionary's its value's (D-141).
static func type_color(type: int) -> Color:
	var element := XREBlueprintCollections.element_of(type)
	return COLORS[element] if element >= 0 and element < COLORS.size() else COLORS[XREBlueprintGraph.VALUE]


## Dark saturated faces: events, properties/motion, flow, values, audio, animation.
const CARD_PALETTE: Array[Color] = [Color("174479"), Color("155947"), Color("553478"), Color("323e73"), Color("785016"), Color("743351")]
## Faces of the native blocks; a call's face follows its function ([method card_group]).
const CARD_GROUPS: Dictionary[String, int] = {
	"signal": 0,
	"get_property": 1, "set_property": 1,
	"branch": 2,
	"value": 3, "equals": 3, "operator": 3, "get_variable": 3, "set_variable": 3,
}
## Faces of the library's categories.
const CATEGORY_GROUPS: Dictionary[String, int] = {"Motion": 1, "Flow": 2, "Audio": 4, "Animation": 5}
## Kinds of a card's sockets besides its ports (D-052): a token on an input
## port's row, a square socket for a setting without a port, Play Animation's
## Finished output, an event's Source, a Variable, and the member name after
## Target or Source.
const TOKEN := 0
const SQUARE := 1
const FINISHED := 2
const SOURCE := 3
const VARIABLE := 4
const MEMBER := 5
## A link in a port or in a Source or Variable socket (D-074).
const LINK := 6
## The outer radius of a link's ring, in meters, and how much of the wire a
## link hides is seen while it is drawn: faint, it reads as a link's.
const LINK_RING := 0.012
const LINK_SEEN := 0.5
## How near the ray must pass a wire to be on it, in meters, and how much of
## a wire at each end is left to its ports (D-074).
const WIRE_REACH := 0.012
const WIRE_MARGIN := 0.1
## A puck's depth on the card, a plug's, how far left of the port a plug's
## body is, and how faint a token is under a wire.
const PUCK_DEPTH := 0.008
## How far a Switch case's puck ends left of the card's right edge (D-140):
## just short of its output's port.
const CASE_INSET := 0.02
const PLUG_DEPTH := 0.012
const PLUG_GAP := 0.022
const FADED := 0.35
## How much a token or a member grows under a ray.
const SOCKET_HOVER := 1.15
const MEMBER_COLOR := Color("dcc8fa")
## A member in a header under the ray (D-110): the focus's yellow.
const MEMBER_HOVER := Color("ffd75e")
## An operator's card: how much taller than its rows, its symbol's font sizes
## (a sign, a word such as AND) and the room on each side of the symbol.
const OPERATOR_PAD := 0.03
const SYMBOL_SIZE := 44
const WORD_SIZE := 26
const SYMBOL_ROOM := 0.034
const TOKEN_FACE := Color("151a26")
## The frame of a card that keeps a variable from being deleted, while it flashes (D-079).
const FLASH_FRAME := Color("ff6b7a")
## How much nearer a token's text and swatch sort than its face, in meters.
const TOKEN_SORTING := 0.01
## Pixel size of the cards' labels, for measuring their text.
const LABEL_PIXEL := 0.0007
## The head moves this far, in meters, from where the cards last faced it before they face it again.
## The headset's head never rests, and facing every card and relaying every wire each frame costs a
## standalone headset the better part of a frame (the sway of a standing user is a fraction of this).
const HEAD_STEP := 0.005
## Bent wires (D-081): a knot's radius; how near the ray must pass a wire or a
## knot to take it; how far out of a port the wire's direction at the first
## or the last bend is measured from.
const KNOT_RADIUS := 0.005
const WIRE_HIT_RADIUS := 0.01
const KNOT_HIT_RADIUS := 0.012
const BEND_LEAD := 0.05
## Keys of links ([method link_key]) start here, above any edge's index.
const LINK_KEYS := 1 << 20
## An archetype's header (D-099): its height; its icon's size on the card,
## the circle's and a pure function's, and in pixels; the trash, coral and
## larger than a classic card's, standing over the card; the font size of
## the ƒ a call without an icon shows, larger on a pure function, as its glyphs are.
const HEAD_HEIGHT := 0.04
const ICON_SIZE := 0.032
const PURE_ICON_SIZE := 0.026
## How much of the circle an image icon (a class's) takes: it has its own margins.
const IMAGE_SHARE := 0.6
const ICON_PIXELS := 64
const TRASH_COLOR := Color("ff6b7a")
const TRASH_SCALE := 1.3
const TRASH_RISE := 0.02
## The grey of the × that removes an input (D-137), how far right of its
## port it stands, inside the node, and how wide its cross and its hit square are.
const PIN_MARK_COLOR := Color("9aa1b1")
const PIN_MARK_SHIFT := 0.018
const PIN_MARK_SIZE := 0.012
const FALLBACK_SIZE := 30
## A sign (D-100): the width of its rim and of a math function's inner rim, how
## far in the inner rim is and how much of it is seen; the font size of a
## function's name, and of a longer one.
const RIM := 0.0022
const INNER_RIM := 0.0012
const INNER_INSET := 0.0055
const INNER_SEEN := 0.4
const SIGN_WORD_SIZE := 30
const SIGN_LONG_SIZE := 24
## An archetype's card (D-101): the gap between its header and its rows; the
## switch of its heading, its size, how far left of the trash it stands.
const HEAD_GAP := 0.006
## An archetype card's corners (D-109), as the mockup's: 1,5 cm, an event's top
## left 2,5 cm — its "hat".
const CORNER := 0.015
const HAT := 0.025
## An event's policy chip in its header (D-106): its height, its icon's size,
## its text's, how dark its face is of the header's colour, its border.
const CHIP_HEIGHT := 0.024
const CHIP_ICON := 0.016
const CHIP_TEXT := 15
const CHIP_SHADE := 0.72
const CHIP_BORDER := Color(1, 1, 1, 0.25)
## Branch's tabs on its right edge (D-106): their height, colours of
## True and False, how much of their colour their opaque face has (D-108: a
## see-through tab looked lit only in focus).
const TAB_HEIGHT := PORT_RADIUS * 2.0
## How far a tab reaches left of the mark's centre (D-111: a tab no wider than its mark and name).
const TAB_LEAD := 0.012
const TAB_COLORS: Array[Color] = [Color("7be5b3"), Color("e8879b")]
const TAB_TINT := 0.28
## A Get Variable's tag (D-106): its height, how much of its type's colour its face has.
const TAG_HEIGHT := 0.035
const TAG_TINT := 0.22
const SWAP_SIZE := 0.024
const SWAP_SHIFT := 0.034
## The values of Node shrink from fewest signs to most, each with the ones before it: the
## setting lists its default first (D-114), not in this order.
const SHRINK_LEVELS: Array[StringName] = [XREFeatureSettings.OPERATORS, XREFeatureSettings.MATH, XREFeatureSettings.SYSTEM, XREFeatureSettings.ICONS]
## A bead (D-103): its radius, and with three ports on a side; its icon's size
## in its radii, an image's; how far under it its name shows under the ray,
## and its font size (D-106: 18 was too small to read; back in D-108).
const BEAD_RADIUS := 0.036
const BEAD_LARGE := 0.042
const BEAD_ICON := 1.15
const BEAD_IMAGE := 0.85
const BEAD_TIP := 0.02
const TIP_SIZE := 26
## How much of a bead the face of Get Time and Random covers, in its radii.
const BEAD_FACE := 1.9
const PURE_FALLBACK_SIZE := 38
## How far past a threshold the head must go before a node or a part changes
## its mind (D-115): mirrored, turned round, its pins on its back, its turn.
const MARGIN := deg_to_rad(5.0)
## A card's wires that run across the view less than this, as a sum of lengths 1, leave its mirror to its part (D-132).
const MIN_FLOW := 0.25
## A rack (D-143): the gap from its port to it, its row of a puck, its padding.
const RACK_TAIL := 0.02
const RACK_ROW := 0.022
const RACK_PAD := 0.006
## How fast a graph or a part turns to its new front: the gap left after a second, as a share.
const TURN_RATE := 12.0
## A turn of a held card about the vertical goes in steps of 15° (D-115).
const YAW_STEP := deg_to_rad(15.0)
## Wire arrowheads (D-115): how far apart chevrons are, how fast they run, how
## much of a wire at each end has none, how far before its input the one at the
## end is and how much larger, and the most drawn of each style.
const ARROW_STEP := 0.09
const ARROW_SPEED := 0.12
const ARROW_MARGIN := 0.035
const ARROW_END := 0.025
const ARROW_END_SCALE := 1.5
## Graph space Riser (docs/graph_3d_riser.md): the top of a column above the floor and how far down it
## goes (1.70 to 0.95 m), proposals; a pin turns only past [constant BELT_STEP]; an execution pipe's
## arrowheads are this much larger than a wire's, to stand out of the pipe, and a data wire's this large
## on its thinner tube ([constant RISER_WIRE_RADIUS]; the author, 2026-11-30: thinner wires, smaller arrows).
const RISER_TOP := 1.70
const RISER_SPAN := 0.75
const BELT_STEP := deg_to_rad(1.0)
## A free connector moves only when its place on the end is this far from where it stands (D-186).
const END_STEP := 0.001
## A ray at least this steep to a node's end (the share of its direction along the node's axis, about 20°)
## moves a connector held on it where it meets the end's level; a flatter one, with the hand.
const END_STEEP := 0.35
const PIPE_ARROW := 1.5
const RISER_DATA_ARROW := 0.6
## How far a Riser node leans anew, in radians, before its connectors' tags are laid again.
const RELEAN := 0.02
const RISER_WIRE_RADIUS := 0.0016
## A wire's radius in Graph space Cards: [code]RADIUS[/code] of graph_wire.h.
const WIRE_RADIUS := 0.0022
const RISER_BOX_ASIDE := 0.2
## How far over a box another by the same place stands (Graph space Riser).
const RISER_BOX_STEP := 0.07
const ELBOW_LEAD := 0.03
const ELBOW_SIDE := 0.085
## Riser: the name under a ray stands this far over the node's top, in metres (the mockup's 5 cm).
const RISER_TIP_GAP := 0.05
## Riser: how much nearer than it is the tip sorts, in metres: past any node of the graph.
const RISER_TIP_SORT := 10.0
## Name tip (D-188, the mockup's): how far towards the head the plate stands from the ray's point or the
## node's middle; At ray, how far across and up from it; Auto, the gaps beside and over the node as seen a
## metre ahead, how far nodes are looked at, the cover that still counts as free, and the head's move that
## places it again.
const TIP_TOWARDS := 0.07
const TIP_OFF := Vector2(0.008, 0.01)
const TIP_ASIDE := 0.007
const TIP_ABOVE := 0.009
const TIP_NEIGHBOURS := 0.8
const TIP_FREE := 0.000001
const TIP_HEAD_STEP := 0.05
## A node let go nearer than this to a column's axis, horizontally, stands on it (item 6, proposal).
const COLUMN_SNAP := 0.05
## A Target pin turns to its scene object again once the object has moved this far.
const SCENE_STEP := 0.01
const ARROW_LIMIT := 1024

## A socket of a card that is not one of its block's ports (D-052).
class Socket:
	var kind := TOKEN
	## The parameter the socket shows or sets.
	var key := ""
	## Its port type, for colors; a token's value's.
	var type := 0
	## The input port a token belongs to; -1 for a square, 0 for Finished.
	var port := -1
	var center := Vector3.ZERO
	var size := Vector3.ZERO
	var visual: Node3D
	var text: Label3D
	## A wire comes into the token's port: the token is faint, or not plugged in.
	var wired := false
	var value: Variant
	## The visual's scale when not under a ray.
	var base_scale := Vector3.ONE
	## A link's (D-074): the block whose field holds it, the socket it is in
	## (-1 a port, [constant SOURCE], [constant VARIABLE]), and where the wire
	## it hides leaves it, in its card's space.
	var flag_block := -1
	var link_kind := -1
	var end := Vector3.ZERO
	## Where it was built: a sign's token goes round with its port from there (Sign ports Rim, D-115).
	var home := Vector3.ZERO

class Card:
	var id: int
	var node: Node3D
	var height: float
	var width := CARD_WIDTH
	## An operator's small card (D-065).
	var compact := false
	## A sign's shape ([enum XREBlueprintShapes.Shape], D-100), its outline and its inputs' places.
	var shape := 0
	var outline: PackedVector2Array
	var shape_inputs: Array[Vector2] = []
	## An archetype's card with its header row (D-101): row 0 is in the header.
	var headed := false
	## The switch of its heading, where it is, null without one.
	var swap: Node3D
	var swap_point: Vector3
	## A bead (D-103): its outputs' places on its right arc, its name under it
	## shown under the ray.
	var bead := false
	var shape_outputs: Array[Vector2] = []
	var tip: Label3D
	## Whether its tokens say their ports' names: a bead of two values or more.
	var named_tokens := false
	## A Get Variable's tag (D-106): a pill of its type's colour with its name.
	var tag := false
	## The height of the first row's ports; a compact card's output is in its middle.
	var first_row := 0.0
	## How far the front face is in front of a billboard's: ports, labels and icons sit on it.
	var face := 0.0
	var bounds: AABB
	## All a ray can hit of the card, in its node's space ([method _measure_reach], D-158).
	var reach: AABB
	var reach_known := false
	var mesh: MeshInstance3D
	var normal: Material
	var frame: MeshInstance3D
	## The frame's material while the card is neither selected nor in focus:
	## a pure function's is its result's type color (D-099).
	var frame_material: Material
	var plus: Node3D
	var plus_point: Vector3
	var plus_faces: Array[Node3D] = []
	var trash: Node3D
	var trash_point: Vector3
	## The copy button (D-093), or null while cards have none.
	var copy: Node3D
	var copy_point: Vector3
	## A function call's button that opens its body, left of the copy in their
	## row, or null; an Entry's pure switch on its header, or null, and whether it is on.
	var open: Node3D
	var open_point: Vector3
	var pure_switch: Node3D
	var pure_point: Vector3
	var pure_on := false
	## A body's Entry or Return: no trash and no copy (docs/blueprint_functions.md);
	## its trash node stays, empty, as the anchor of its other buttons.
	var fixed := false
	## How many ports of the pins' side come before the pins that change: an
	## Entry's Then, a Return's In (docs/blueprint_functions.md).
	var pin_offset := 0
	## A variadic operator's plus that adds an input (D-137), under its trash,
	## or null; the grey × that removes each input, by input port, null for
	## none while it has the fewest.
	var pin_plus: Node3D
	var pin_plus_point: Vector3
	var pin_marks: Array[Node3D] = []
	## Whether those pins are inputs or outputs (D-138), and how far each × is
	## right of its pin (left of an output's name, negative).
	var pin_input := true
	var pin_shifts: Array[float] = []
	var pin_front := 0.0
	## A Break's or a Make's marks are eyes that hide a field, not × (D-139),
	## and its chip of hidden fields under it, where it is and how large; null
	## while none is hidden.
	var pin_eyes := false
	var hidden_chip: Node3D
	var hidden_chip_point: Vector3
	var hidden_chip_size: Vector2
	## Its rack (Collection literal Rack, D-143): where its list stands and its
	## plus under it, in the card's space; an empty rect without one.
	var rack_rect := AABB()
	var rack_plus_point: Vector3
	var inputs: Array[Vector3] = []
	var outputs: Array[Vector3] = []
	var input_types: Array[int] = []
	var output_types: Array[int] = []
	var ports: Array[MeshInstance3D] = []
	## Graph space Riser: the way each port's wire leaves, in the card's space, inputs then outputs as
	## [member ports]; empty for a card, whose wires leave its sides ([method _side]).
	var directions: Array[Vector3] = []
	## Graph space Riser: its pins, belts and ends ([XREBlueprintRiser]); null for a card.
	var riser: XREBlueprintRiser.Parts
	## Its ports drawn as one mesh of each look (Graph drawing Merged, D-168), or null.
	var merge: XRECardMerge
	## Graph detail By distance (D-172): its level of detail, 0 full to 3 a plate in the distant mesh, and the one
	## its distance asks for; the frame a hand last moved it in, which keeps its level as it is.
	var level := 0
	var target_level := 0
	var held_frame := -10
	## The pass of [method XREBlueprintCanvas._lay_held] that laid it last: a node held and a neighbour of another
	## held one is laid once in a frame, and only the wires of the nodes of the pass are laid again.
	var lay_pass := 0
	## Tag drawing Per graph: it moved again within a few frames of a move, and draws its own tags till it
	## stands; the frame it last moved in.
	var tags_moving := false
	var tags_stirred := -100
	var tags_place := Transform3D.IDENTITY
	## Its plate and large title at level 2, made when it first gets there.
	var plate: MeshInstance3D
	var plate_titles: Array[Label3D] = []
	var plate_color := Color.BLACK
	## Its flat plate in the distant mesh at level 3, made once.
	var distant_plate: Mesh
	var sockets: Array[Socket] = []
	## The wire of output 0 leaves the Finished socket: its block waits (D-052).
	var waits := false
	var finished := -1
	## It covers an input in use and is see-through (D-066).
	var faded := false
	## Its focus (D-072): a state of [XREBlueprintFocus], the ports (bits of
	## [member ports]) and sockets kept as they are out of focus, and how it is
	## painted now: paint, see-through, those ports and sockets.
	var focus := XREBlueprintFocus.NORMAL
	var keep_ports := 0
	var keep_sockets := 0
	var look := Vector4i(-1, 0, 0, 0)
	## It keeps a variable from being deleted: its frame flashes (D-079).
	var flash := false
	## Its orientation in its graph about the vertical (D-115), its block's
	## [code]vr_rotation.y[/code] in radians; a held card's preview of it, and its block's own.
	var yaw := 0.0
	var block_yaw := 0.0
	## A Riser node's turn after its yaw (Node turn Free): a held node's, and its block's own.
	var tilt := Basis.IDENTITY
	var block_tilt := Basis.IDENTITY
	## Its place in the graph before its part's turn, and its part's index in the canvas's parts.
	var base := Vector3.ZERO
	var part := 0
	## Laid out as a mirror's (D-115): its node's x scaled by -1, its labels by -1 again, their sides swapped.
	var mirrored := false
	## Not turned to the head and seen from behind: turned round to show its face as a mirror's (Node back Labelled).
	var turned_round := false
	## Its ports on its back face, turned to the head (Pins Both faces).
	var pins_back := false
	## Its labels, which a mirror leaves readable.
	var labels: Array[Label3D] = []
	## The words of a heading of two labels, verb and member, and the sum of its
	## left and right ends, about which a mirror swaps them back to read in order.
	var heading: Array[Label3D] = []
	var heading_ends := 0.0
	## While held and not facing the head: its yaw towards the head, in steps of 15°; INF when not held.
	var held_face := INF
	## A sign's ports on its rim (Sign ports Rim): where each was built, by its index in [member ports].
	var rim_built: Array[Vector3] = []
	## The level way its wires run through it, in the canvas's space (D-132): a
	## sum of one length from each input's far end and one to each output's.
	var flow := Vector3.ZERO
	## Whether a wire runs through it at all: one without reads in order (D-142).
	var wired := false

## A part of the graph (D-115): its cards of one orientation wired together,
## or every card while the graph turns as a whole. It turns about its centre.
class Part:
	var cards: Array[Card] = []
	## Its centre in the canvas's space and its front's yaw.
	var pivot := Vector3.ZERO
	var yaw := 0.0
	## Its turn now and the turn it goes to, in radians; whether its cards are mirrored.
	var turn := 0.0
	var target := 0.0
	var mirrored := false
	## Its cards' ids, sorted: a part keeps its turn across rebuilds while it keeps its cards.
	var key := PackedInt32Array()

## A wire that bends (D-081): a graph's edge, or a link — a block's wire to
## its object in the scene, or from its Variable socket to the variable's box.
class Wire:
	var from: Card
	var to: Card
	var from_port: int
	var to_port: int
	## Index of the wire's edge in the graph's edges; a link's key ([method link_key]).
	var edge: int
	## A link's block, whose [member stored] keeps its bends; -1 for an edge,
	## whose own [code]vr_bends[/code] do. A Variable link's socket on [member from].
	var owner := -1
	var stored := "vr_bends"
	var socket := -1
	## A wire straight from a variable's box (D-061): [member from] is null and
	## this names the variable of the inline Get Variable it stands for.
	var variable := ""
	## That inline Get Variable's block.
	var getter := -1
	## The link (D-074) in its port, or in a Variable link's socket, which hides the wire; null for none.
	var link: Socket
	var mesh: XREGraphWire
	var normal: Material
	var lit: Material
	var faded := false
	## Its focus (D-072) and how it is painted now: paint and see-through, -1 not yet.
	var focus := XREBlueprintFocus.NORMAL
	var look := -1
	## A Variable link's material while its variable flashes (D-079), or null.
	var flash: Material
	## Where the wire bends (D-081), in the canvas's space, from its output to
	## its input: its edge's bends, or a drag's preview of them. An Array, not
	## a packed one: a drag moves a bend in place every frame without a copy.
	var bends: Array[Vector3] = []
	## A wire to a scene object: the port it leaves and where its object was when a Riser belt last turned to it.
	var scene_port := -1
	var scene_end := Vector3.INF
	## The tubes drawn: [member mesh] up to the first bend, then one after each
	## bend shown; and a knot at each. Only [member mesh] while bends are off.
	var pieces: Array[XREGraphWire] = []
	var knots: Array[MeshInstance3D] = []
	## The component of its variable's box it comes from (D-105), -1 for the whole value.
	var component := -1
	## Whether it is a Set's wire to its variable's box: it writes it (D-106).
	var writes := false
	## Its colour, its arrowheads' too (D-115).
	var color := Color.WHITE
	## Its level of detail (D-172): its more detailed end's.
	var lod := 0

var _cards: Array[Card] = []
var _wires: Array[Wire] = []
var _selected_material: Material
var _port_mesh: CylinderMesh
var _sphere_mesh: SphereMesh
var _trash_mesh: ArrayMesh
var _trash_material: Material
var _preview: XREGraphWire
var _offset := Vector2.ZERO
## The VR depth at the canvas's origin: a block stands at its depth less this.
## Not 0 only while a function's body stands where it was opened from ([method center_at]).
var _depth := 0.0
## The file's graph's [member _offset], kept while a body is shown: the boxes
## of its variables stay where they were ([method _box_places]).
var _root_offset := Vector2.ZERO
var _structure: Array = []
## The selected blocks (D-122), drawn with a white frame.
var _selected: Array[int] = []
var _hit_id := -1
var _hit_port := -1
var _hit_input := false
var _hit_plus := false
var _hit_delete := false
var _hit_copy := false
## Whether the last ray hit a call's open button or an Entry's pure switch,
## and at what distance: a later, nearer hit takes the ray back.
var _hit_open := false
var _hit_pure := false
var _button_distance := -1.0
var _open_right := -1
var _open_left := -1
var _pure_right := -1
var _pure_left := -1
var _open_mesh: ArrayMesh
var _open_material: Material
## The signature of the function whose body the canvas shows, empty for a file's graph.
var _function: Dictionary = {}
## Where the last ray met the port it hit, -1 at its bottom to 1 at its top, and the edge that picks.
var _hit_height := 0.0
var _hit_edge := -1
## Edges lit under each hand's ray, or -1.
var _edge_right := -1
var _edge_left := -1
var _frame_material: Material
var _flash_frame: Material
var _hover_right := -1
var _hover_left := -1
var _delete_right := -1
var _delete_left := -1
var _copy_right := -1
var _copy_left := -1
## The card whose heading switch (D-101) is under each hand's ray, or -1.
var _swap_right := -1
var _swap_left := -1
## Whether cards have the copy button ([constant XREFeatureSettings.BLOCK_COPY], D-093).
var _copy_shown := false
var _copy_mesh: ArrayMesh
var _copy_material: Material
## The pins of a variadic operator (D-137): what the last ray hit — its plus,
## or the × of an input, by port, -1 for none — and how far, and what is under
## each hand's ray, as [code](card, port)[/code] for a ×.
var _hit_pin_plus := false
var _hit_pin_mark := -1
## Whether the last ray hit a Break's or a Make's chip of hidden fields (D-139).
var _hit_hidden_chip := false
var _hit_rack := false
var _hit_rack_plus := false
var _rack_card := -1
var _eye_mesh: ArrayMesh
var _pin_distance := -1.0
var _pin_plus_right := -1
var _pin_plus_left := -1
var _pin_mark_right := Vector2i(-1, -1)
var _pin_mark_left := Vector2i(-1, -1)
## The pin whose half-row each hand's ray is on — its port, its name, its × or
## eye, a Switch case's puck (D-140) —, (card, pin) or (-1, -1).
var _pin_row_right := Vector2i(-1, -1)
var _pin_row_left := Vector2i(-1, -1)
## The pin whose half-row the last ray hit, of card [member _pin_row_card].
var _hit_pin_row := -1
var _pin_row_card := -1
var _pin_mark_mesh: ArrayMesh
var _pin_mark_material: Material
var _pin_plus_material: Material
var _body_materials: Array[ShaderMaterial] = []
## Archetypes (D-099): the headers by [enum XREBlueprintIcons.Group], the faces
## under a header, of a pure function and of an operator, the frames by port
## type, the trash.
var _style := XREFeatureSettings.CLASSIC
var _head_materials: Array[ShaderMaterial] = []
var _archetype_faces: Array[ShaderMaterial] = []
var _type_frames: Dictionary[int, Material] = {}
var _archetype_trash: Material
## The faces' shader, and the tags' faces by port type (D-106).
var _card_shader: Shader
var _tag_faces: Dictionary[int, ShaderMaterial] = {}
var _class_icon: Callable
var _shrink := XREFeatureSettings.OPERATORS
var _heading := XREFeatureSettings.OPERATION
var _port_shapes := false
## How a collection's ports, lists and wires show (D-143): Collection port,
## Collection literal, Collection wire; grids built once per category.
var _collection_port := XREFeatureSettings.GRID
var _collection_literal := XREFeatureSettings.MAKE
var _collection_wire := false
var _grids: Dictionary[int, ArrayMesh] = {}
var _composite := XREFeatureSettings.WHOLE
var _hit_swap := false
var _faces_user := false
## Node facing, Node volume, Node back, Pins and Card mirror (D-115).
var _facing := XREFeatureSettings.ON
var _solid := false
var _labelled_back := false
var _pins := XREFeatureSettings.FACE
var _card_mirror := false
## Sign ports on the rim (D-115).
var _rim_ports := false
## Graph turn and Graph parts (D-115): the parts, and whether nothing may turn
## now — something is held or drawn.
var _turn_mode := XREFeatureSettings.FIXED
var _by_parts := false
var _parts: Array[Part] = []
var _turn_frozen := false
## Wire arrowheads (D-115): the modes of execution and data wires, open or
## filled, a multimesh of each style, and the time the running ones run by.
var _exec_arrows := XREFeatureSettings.OFF
var _data_arrows := XREFeatureSettings.OFF
var _open_arrows := false
## An execution port's arrowhead on a node's edge (Pins On the edge), made once.
var _edge_arrow: CylinderMesh
var _arrows_filled: MultiMeshInstance3D
var _arrows_open: MultiMeshInstance3D
var _arrow_clock := 0.0
## The process frame the cards last turned to the head in, and the wires were laid with them.
var _viewed_frame := -1
## The arrowheads' poses as drawn, kept here too: a renderer need not give them back.
var _arrow_poses: Array[Transform3D] = []
var _arrow_tints: Array[Color] = []
## Arrow layout Native (D-166): [XREGraphArrows] lays them in one call from the tubes listed here, by index up to
## the count of a layout; the lists only grow. Script: [method _arrows_on] as before.
var _native_arrows := true
## Graph drawing Merged (D-168): each card's ports are drawn as one mesh of each look ([XRECardMerge]).
var _merging := false
## Card merged (D-170): every flat part of a card is merged, not only its ports.
var _merge_whole := false
## Graph text Merged (D-171): a card's labels are drawn as one mesh of glyphs.
var _merge_text := false
## Graph drawing and Graph text as the settings ask; Graph space Riser merges its nodes whole whatever they ask.
var _asked_merge := XREFeatureSettings.PER_NODE
var _asked_text := false
## Graph space ([constant XREFeatureSettings.GRAPH_SPACE]): Cards or Riser (docs/graph_3d_riser.md).
var _space := XREFeatureSettings.CARDS
## Graph space Riser: places of nodes with none of their own yet, laid out at the last rebuild (Riser layout).
var _riser_laid: Dictionary[int, Vector3] = {}
var _riser_yaws: Dictionary[int, float] = {}
## Riser's variants: how its nodes are made, Belt ports, Pipe route and Riser layout.
var _riser_options := XREBlueprintRiser.Options.new()
var _belt_mode := XREFeatureSettings.DRAW_IO
var _riser_layout := XREFeatureSettings.COLUMNS
## Name tip (D-188), and the node a second hand stretches, drawn unmerged but for its tags; -1 for none.
var _name_tip := XREFeatureSettings.AUTO
var _stretching := -1
## The way each Riser node's faces were turned, by its block, for the node made again.
var _riser_ways: Dictionary[int, PackedInt32Array] = {}
## Graph detail By distance (D-172): cards lose detail with their distance from the head, by Detail distance's scale.
var _detail := false
var _detail_scale := 1.0
## The cards whose level is to change, a few each frame; all at once when [member _levels_now].
var _level_queue: Array[Card] = []
var _levels_now := false
## The plates of the cards at level 3 and the ribbons of their wires, one mesh (D-172).
var _distant: MeshInstance3D
var _distant_dirty := false
## Where the head was when the distant mesh was made: it is made again as the cards turn, once the head moved [constant DISTANT_STEP].
var _distant_head := Vector3.INF
## The title over a far card under a ray (D-172), and the cards under each hand's ray.
var _tip: Node3D
var _tip_label: Label3D
## Name tip Auto and At ray (D-188): the plate; the node it is for, where that and the head were when Auto
## placed it, and the side it took; where each hand's ray meets a node.
var _plate: XRERiserTip
var _plate_of := -1
var _plate_node := Transform3D.IDENTITY
var _plate_head := Vector3.ZERO
var _plate_side := -1
var _tip_point_right := Vector3.INF
var _tip_point_left := Vector3.INF
var _tip_right := -1
var _tip_left := -1
## How many cards changed their level, for the lab and the tests.
var level_changes := 0
## The parts a card merge takes, gathered again for each merge.
var _merge_parts: Array[GeometryInstance3D] = []
## How many card merges there have been, for the lab and the tests.
var merges := 0
## The card [method _merge_changed] checked last.
var _merge_turn := 0
## How many cards [method _merge_changed] checks before each frame.
const MERGE_CHECKS := 1
## The canvas's process priority: after every other node's.
const MERGE_PRIORITY := 1000000
## Graph detail By distance (D-172, mockup «Детали графа по расстоянию»): a card goes from level n to n + 1
## farther than LEVEL_OUT[n] from the head, in the graph's space, and back nearer than LEVEL_BACK[n]: the
## distances at which its row labels (18 px), its title (21) and its level 2 title (42) are 0.3° high, and 0.85 of them.
const LEVEL_OUT: Array[float] = [2.40, 2.80, 5.60]
const LEVEL_BACK: Array[float] = [2.05, 2.40, 4.75]
## A Riser node's (docs/graph_3d_riser.md, items 4 and 9, from its readability): level 1 past 1.2 m without
## flags and values, level 2 past 1.6 m without its name, level 3 its silhouette in the distant mesh.
const RISER_LEVEL_OUT: Array[float] = [1.20, 1.60, 5.60]
const RISER_LEVEL_BACK: Array[float] = [1.05, 1.40, 4.75]
## How many cards change their level in a frame: each is merged again.
const LEVEL_CHANGES := 6
## The children of a card a level 1 keeps: its face, its rim, its header band, icon and title.
const LEVEL_KEEPS: Array[StringName] = [&"Head", &"Circle", &"Icon", &"Fallback", &"Verb", &"Member", &"Title"]
## A level 2 title's font size, and how wide it may be of the card.
const PLATE_TITLE := 42
const PLATE_SHARE := 236.0 / 260.0
## A wire's ribbon at level 3, how much of it is seen, and how many of a tube's samples one of its pieces spans.
const RIBBON := 0.008
const RIBBON_SEEN := 0.6
const RIBBON_SAMPLES := 8
## How far the head moves before the distant mesh turns with the cards: at 5.6 m, about a degree.
const DISTANT_STEP := 0.1
## The far card's title under a ray: its font size and how far over the card, at a meter; it keeps its size in view farther.
const LEVEL_TIP_SIZE := 21
const LEVEL_TIP_GAP := 0.03
## For the tests: every card checked before each frame, and those found changed with no merge counted.
static var check_merges := false
static var stale_merges := 0
var _arrows_native: XREGraphArrows
var _arrow_pieces: Array = []
var _arrow_specs := PackedInt32Array()
var _arrow_sizes := PackedFloat32Array()
var _arrow_colors := PackedColorArray()
## Arc lengths along a wire's points, reused for every wire; a sign's ports' angles on its rim.
var _arc := PackedFloat32Array()
var _rim_angles := PackedFloat32Array()
var _port_display := XREFeatureSettings.FLAT
var _plus_shown := true
var _trash_shown := true
var _value_mode := XREFeatureSettings.WINDOW
var _target_mode := XREFeatureSettings.WINDOW
var _wait_mode := XREFeatureSettings.FLAG
var _variable_mode := XREFeatureSettings.WINDOW
## The socket the last ray hit: its index in the card's sockets, or -1.
var _hit_socket := -1
var _hit_finished := false
## Whether the last ray hit a variable's box.
var _hit_box := false
## The row of boxes under the file's graph, kept while a body is shown ([method _shelf]).
var _shelf_at := Vector2.ZERO
var _shelf_known := false
## Sockets under each hand's ray: the card and the socket index, or -1.
var _socket_right := Vector2i(-1, -1)
var _socket_left := Vector2i(-1, -1)
var _boxes: XREBlueprintBoxes
## Links (D-081): wires from Variable sockets to their boxes, rebuilt with the
## cards; wires of blocks to the scene, which [XREBlueprints] adds and removes.
## Not the links of D-074, which may hide them ([member Wire.link]).
var _variable_links: Array[Wire] = []
var _scene_links: Array[Wire] = []
static var _token_materials: Dictionary[Color, Material] = {}
## Ports under each hand's ray: the card and the index in [member Card.ports], or -1.
var _port_right := Vector2i(-1, -1)
var _port_left := Vector2i(-1, -1)
## Port type a wire being drawn may connect to, or -1, and whether it ends on inputs.
var _compatible_type := -1
var _compatible_input := false
var _head_position := Vector3.ZERO
var _view_transform := Transform3D.IDENTITY
static var _wire_shader: Shader


## The wires' shader, once a wire material is made, else null: what [XRECardMerge] recognises.
static func wire_shader() -> Shader:
	return _wire_shader
## Focus on what a ray is on (D-072): the settings [constant XREFeatureSettings.FOCUS]
## and [constant XREFeatureSettings.DEFOCUS], the cards in focus (-1 for none),
## the boxes of variables in focus (empty for none), whether anything is, and
## the frame of a card in focus.
var _focus_mode := XREFeatureSettings.OFF
var _defocus_mode := XREFeatureSettings.OFF
## Whether a card or node a ray is on has an outline of its own, whatever the modes above are (D-194).
var _hover_outline := false
## The bit of a card's look.y that says a ray is on it with [member _hover_outline] on; bit 0 is see-through.
const OUTLINED := 2
var _focus_cards := Vector3i(-1, -1, -1)
var _focus_box := ""
var _focus_other_box := ""
var _focus_any := false
var _focus_frame: Material
## Links (D-074): the settings [constant XREFeatureSettings.LINK_PREVIEW] and
## [constant XREFeatureSettings.LINK_WIRES]; the inputs whose wire from a
## variable's box is a link, [code](card, port) → {"variable", "getter", "type"}[/code];
## the linkable wire the last [method intersect_link_wire] hit, as a ref of [XREBlueprintLinks], and where.
var _link_preview := XREFeatureSettings.OFF
var _link_wires := XREFeatureSettings.OFF
var _linked_inputs: Dictionary[Vector2i, Dictionary] = {}
var _wire_ref: Dictionary = {}
var _wire_point := Vector3.ZERO
static var _ring_mesh: TorusMesh
static var _ring_fill: CylinderMesh
## Wires bend ([constant XREFeatureSettings.WIRE_BENDS], D-081).
var _bends_shown := false
var _knot_mesh: SphereMesh
## What each hand's ray is on: a wire's edge and its knot, -1 for the wire
## itself; -1, -1 for none. A white knot marks where taking the wire adds a bend.
var _bend_right := Vector2i(-1, -1)
var _bend_left := Vector2i(-1, -1)
var _ghost_right: MeshInstance3D
var _ghost_left: MeshInstance3D
## The wire the last ray hit: its edge, its knot (-1 for the tube), the point
## on it, and how many bends come before that point: where a new bend goes.
var _hit_wire := -1
var _hit_bend := -1
var _hit_wire_point := Vector3.ZERO
var _hit_piece := -1

## One ray's answer of [method intersect_ray] (D-169): the ray, the frame and the state it was asked in,
## and all it noted, for the frame's next ask of the same ray. Made once; filled in place.
class RayAnswer:
	var frame := -1
	var version := -1
	var boxes_version := -1
	var origin := Vector3.ZERO
	var direction := Vector3.ZERO
	var maximum := 0.0
	var place := Transform3D()
	var result := -1.0
	var hit_id := -1
	var hit_port := -1
	var hit_input := false
	var hit_plus := false
	var hit_delete := false
	var hit_swap := false
	var hit_copy := false
	var hit_open := false
	var hit_pure := false
	var button_distance := -1.0
	var hit_pin_plus := false
	var hit_pin_mark := -1
	var hit_hidden_chip := false
	var hit_rack := false
	var hit_rack_plus := false
	var rack_card := -1
	var hit_pin_row := -1
	var pin_row_card := -1
	var pin_distance := -1.0
	var hit_edge := -1
	var hit_height := 0.0
	var hit_socket := -1
	var hit_finished := false
	var hit_box := false
	var hit_wire := -1
	var hit_bend := -1
	var hit_wire_point := Vector3.ZERO
	var hit_piece := -1
	var box_hit := Vector4i(-1, 0, -1, -1)

## Ray picking (D-169): whether a ray asked again in the same frame, with nothing changed, gets the answer kept.
var _ray_cache := false
## The rays kept, two a hand, and the next to fill.
var _ray_answers: Array[RayAnswer] = [RayAnswer.new(), RayAnswer.new(), RayAnswer.new(), RayAnswer.new()]
var _ray_next := 0
## Grows with every change of what [method intersect_ray] reads: a kept ray asked at another value is asked again.
var _pick_version := 0
## For the tests: each kept answer is checked against the ray asked again, and the ones that differ are counted.
static var check_ray_cache := false
static var ray_cache_misses := 0
## Kept answers given, for the lab and the tests.
var ray_cache_hits := 0

## Wire picking (D-169): the wires the rays pass near found natively by [XREGraphWirePicker], else in GDScript as before.
var _native_wires := false
var _wire_picker: XREGraphWirePicker


func _init() -> void:
	_selected_material = material(Color.WHITE, true)
	_frame_material = material(Color("65839b"), true)
	_focus_frame = material(XREBlueprintFocus.FRAME, true)
	_flash_frame = material(FLASH_FRAME, true)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled;
uniform vec4 face_tint : source_color = vec4(0.09, 0.27, 0.47, 1.0);
varying float front;
// Only the front (+Z) face has the full tint: a cuboid's sides and back read as its depth.
void vertex() { front = step(0.5, NORMAL.z); }
void fragment() { ALBEDO = face_tint.rgb * mix(0.55, 1.0, front); ALPHA = 1.0; }
"""
	_card_shader = shader
	for tint: Color in CARD_PALETTE: _body_materials.append(_face(shader, tint))
	for tint: Color in XREBlueprintIcons.HEADS: _head_materials.append(_face(shader, tint))
	for tint: Color in [XREBlueprintIcons.BODY, XREBlueprintIcons.PURE_BODY, XREBlueprintIcons.OPERATOR_BODY]: _archetype_faces.append(_face(shader, tint))
	_archetype_trash = material(TRASH_COLOR, true)
	_port_mesh = CylinderMesh.new()
	_port_mesh.top_radius = PORT_RADIUS
	_port_mesh.bottom_radius = PORT_RADIUS
	_port_mesh.height = PORT_DEPTH * 2.0
	_port_mesh.radial_segments = 24
	_sphere_mesh = SphereMesh.new()
	_sphere_mesh.radius = PORT_RADIUS
	_sphere_mesh.height = PORT_RADIUS * 2.0
	_sphere_mesh.radial_segments = 24
	_sphere_mesh.rings = 12
	_trash_mesh = _make_trash_mesh()
	_trash_material = material(Color("ffabb4"), true)
	_copy_mesh = _make_copy_mesh()
	_copy_material = material(COPY_COLOR, true)
	_open_mesh = _make_open_mesh()
	_open_material = material(OPEN_COLOR, true)
	_pin_mark_mesh = _make_pin_mark_mesh()
	_eye_mesh = _make_eye_mesh()
	_pin_mark_material = material(PIN_MARK_COLOR, true)
	_pin_plus_material = material(Color.WHITE, true)
	_preview = create_scene_wire(Color("ffda82"))
	_preview.visible = false
	_boxes = XREBlueprintBoxes.new(_trash_mesh, _trash_material, material(TRASH_COLOR, true))
	_boxes.collection_port = collection_visual
	add_child(_boxes)
	_knot_mesh = SphereMesh.new()
	_knot_mesh.radius = KNOT_RADIUS
	_knot_mesh.height = KNOT_RADIUS * 2.0
	_knot_mesh.radial_segments = 12
	_knot_mesh.rings = 6
	var ghost_material := wire_material(Color.WHITE)
	_ghost_right = XRERig.create_vr_mesh(_knot_mesh, ghost_material)
	_ghost_left = XRERig.create_vr_mesh(_knot_mesh, ghost_material)
	for ghost: MeshInstance3D in [_ghost_right, _ghost_left]:
		ghost.visible = false
		add_child(ghost)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.0085
	cone.height = 0.018
	cone.radial_segments = 10
	cone.rings = 1
	_arrows_filled = _arrow_layer(cone)
	_arrows_open = _arrow_layer(_open_arrow_mesh())
	_arc.resize(XREGraphWire.SAMPLES)
	_arrow_poses.resize(ARROW_LIMIT)
	_arrow_tints.resize(ARROW_LIMIT)
	_arrows_native = XREGraphArrows.new()
	_arrows_native.configure(ARROW_LIMIT, ARROW_STEP, ARROW_SPEED, ARROW_MARGIN, ARROW_END, ARROW_END_SCALE)


## A multimesh of up to [constant ARROW_LIMIT] arrowheads of [param mesh] on the
## VR layer, each in its wire's colour (D-115), over the wires as they are drawn.
func _arrow_layer(mesh: Mesh) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = ARROW_LIMIT
	multimesh.visible_instance_count = 0
	var layer := MultiMeshInstance3D.new()
	layer.name = "Arrows"
	layer.multimesh = multimesh
	layer.layers = XRERig.VR_LAYER
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var face := StandardMaterial3D.new()
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.vertex_color_use_as_albedo = true
	# The instances' colours are the wires' own, in sRGB as the wires' tints are.
	face.vertex_color_is_srgb = true
	face.cull_mode = BaseMaterial3D.CULL_DISABLED
	# In the transparent pass like the wires, above the scene dimmer.
	face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	face.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	face.render_priority = Material.RENDER_PRIORITY_MAX
	layer.material_override = face
	layer.visible = false
	add_child(layer)
	return layer


## An open arrowhead, two strokes meeting at its tip as ">" with no base (D-115):
## the tip on +Y, flat in the XY plane, 1.6 cm long and wide, its strokes 3.2 mm.
static func _open_arrow_mesh() -> ArrayMesh:
	var half := 0.008
	var stroke := 0.0032
	var points := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(0, half)
		var end := Vector2(side * half, -half)
		var along := (end - tip).normalized()
		var across := Vector2(-along.y, along.x) * stroke * 0.5
		# Run a little past the tip, so that the strokes close the joint.
		var start := tip - along * stroke * 0.5
		var corners: Array[Vector2] = [start + across, start - across, end + across, end - across]
		for index: int in [0, 1, 2, 2, 1, 3]: points.append(Vector3(corners[index].x, corners[index].y, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result


static func _face(shader: Shader, tint: Color) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	result.render_priority = Material.RENDER_PRIORITY_MAX - 1
	result.set_shader_parameter(&"face_tint", tint)
	return result


## Switches what cards show of their blocks to [param style], a value of
## [constant XREFeatureSettings.NODE_STYLE] (D-099). Takes effect on the next
## [method rebuild]; false if it is unknown or already the current one.
func set_style(style: StringName) -> bool:
	_pick_version += 1
	if style == _style or not style in XREFeatureSettings.get_values(XREFeatureSettings.NODE_STYLE): return false
	_style = style
	return true


## What cards show of their blocks: a value of [constant XREFeatureSettings.NODE_STYLE].
func get_style() -> StringName:
	return _style


## Switches which blocks archetypes draw as signs to [param shrink], a value of
## [constant XREFeatureSettings.NODE_SHRINK] (D-100). Takes effect on the next
## [method rebuild]; false if it is unknown or already the current one.
func set_shrink(shrink: StringName) -> bool:
	_pick_version += 1
	if shrink == _shrink or not shrink in XREFeatureSettings.get_values(XREFeatureSettings.NODE_SHRINK): return false
	_shrink = shrink
	return true


## Which blocks archetypes draw as signs: a value of [constant XREFeatureSettings.NODE_SHRINK].
func get_shrink() -> StringName:
	return _shrink


## Switches how a vector's or a colour's variable gives its components to
## [param composite], a value of [constant XREFeatureSettings.COMPOSITE_VALUES]
## (D-105). Takes effect on the next [method rebuild]; false if unchanged or unknown.
func set_composite(composite: StringName) -> bool:
	_pick_version += 1
	if composite == _composite or not composite in XREFeatureSettings.get_values(XREFeatureSettings.COMPOSITE_VALUES): return false
	_composite = composite
	return true


## How a vector's or a colour's variable gives its components ([method set_composite]).
func get_composite() -> StringName:
	return _composite


## Whether ports are shaped by their types ([constant XREFeatureSettings.PORT_SHAPES],
## D-104). Takes effect on the next [method rebuild]; true if it changed.
func set_port_shapes(shaped: bool) -> bool:
	_pick_version += 1
	if shaped == _port_shapes: return false
	_port_shapes = shaped
	return true


## Whether ports are shaped by their types ([method set_port_shapes]).
func get_port_shapes() -> bool:
	return _port_shapes


## A port's mesh of [param type] in [param color]: shaped by the type with
## Port shapes on (D-104), flat on the face; else a disc, or a sphere if
## [param spherical] — the sphere's centre is then [constant SPHERE_LIFT] radii
## out of the face, which the caller sets.
func _port_visual(type: int, color: Color, spherical: bool) -> MeshInstance3D:
	if XREBlueprintCollections.is_collection(type): return collection_visual(type)
	# An archetype's execution is an arrow whatever Port shapes says (D-106), as the mockup's.
	if _port_shapes or (type == XREBlueprintGraph.EXEC and _style == XREFeatureSettings.ARCHETYPES): return XRERig.create_vr_mesh(XREBlueprintShapes.port_mesh(type, PORT_RADIUS, PORT_DEPTH * 2.0), shared_material(color, true))
	if spherical: return XRERig.create_vr_mesh(_sphere_mesh, wire_material(color))
	var disc := XRERig.create_vr_mesh(_port_mesh, shared_material(color, true))
	disc.rotation.x = PI * 0.5
	return disc


## Switches how collections show to [param port] (Collection port), [param
## literal] (Collection literal) and [param double] (Collection wire, D-143).
## Takes effect on the next [method rebuild]; false if nothing changed.
func set_collection_modes(port: StringName, literal: StringName, double: bool) -> bool:
	_pick_version += 1
	if [port, literal, double] == [_collection_port, _collection_literal, _collection_wire]: return false
	_collection_port = port
	_collection_literal = literal
	_collection_wire = double
	return true


## The collection modes: [Collection port, Collection literal, Collection wire].
func get_collection_modes() -> Array:
	return [_collection_port, _collection_literal, _collection_wire]


## A port of collection [param category] as Collection port says (D-143): Grid,
## a dark square of three by three cells in its element's colour — a
## dictionary's keys' column and its values' —; Stack, the element's port
## three times, the two behind it dimmer, up and right, deeper — a
## dictionary's key's port and its value's side by side. Built on rebuilds.
func collection_visual(category: int) -> MeshInstance3D:
	var element := XREBlueprintCollections.element_of(category)
	var key := XREBlueprintCollections.key_of(category)
	var dictionary := XREBlueprintCollections.is_dictionary(category)
	if _collection_port == XREFeatureSettings.GRID:
		if not _grids.has(category): _grids[category] = _grid_mesh(type_color(key) if dictionary else type_color(element), type_color(element), dictionary)
		var grid := MeshInstance3D.new()
		grid.mesh = _grids[category]
		grid.layers = XRERig.VR_LAYER
		grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grid.material_override = _grid_material()
		return grid
	var front := _stack_disc(element if not dictionary else key, type_color(key) if dictionary else type_color(element), 1.0)
	if dictionary:
		front.position.x = -PORT_RADIUS * 0.55
		var value := _stack_disc(element, type_color(element), 1.0)
		value.position = Vector3(PORT_RADIUS * 1.1, 0, 0.0004)
		front.add_child(value)
		return front
	for step: int in [1, 2]:
		var back := _stack_disc(element, type_color(element).darkened(0.3 * step), 1.0)
		back.position = Vector3(PORT_RADIUS * 0.3 * step, PORT_RADIUS * 0.3 * step, -PORT_DEPTH * 1.5 * step)
		front.add_child(back)
	return front


## One port of a stack (D-143): the element's shape with Port shapes on, else a disc.
func _stack_disc(element: int, color: Color, size: float) -> MeshInstance3D:
	var disc: MeshInstance3D
	if _port_shapes: disc = XRERig.create_vr_mesh(XREBlueprintShapes.port_mesh(element, PORT_RADIUS * size, PORT_DEPTH * 2.0), shared_material(color, true))
	else:
		disc = XRERig.create_vr_mesh(_port_mesh, shared_material(color, true))
		disc.rotation.x = PI * 0.5
	return disc


## The grid of a collection's port (D-143), its cells' colours in its vertices:
## nine cells on nothing, [constant GRID_LIFT] out of the face so that a wire
## ending in the port, lit or not, runs under them — a dictionary's two
## columns, [param left] its keys' and [param right] its values'.
static func _grid_mesh(left: Color, right: Color, dictionary: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := PORT_RADIUS
	for row: int in 3:
		for column: int in 3:
			if dictionary and column == 1: continue
			var x := -1.015 * r + column * 0.708 * r
			var width := 0.585 * r
			if dictionary:
				x = -1.015 * r if column == 0 else 0.185 * r
				width = 0.83 * r
			_grid_quad(surface, Rect2(x, -1.015 * r + row * 0.708 * r, width, 0.585 * r), GRID_LIFT, left if dictionary and column == 0 else right)
	return surface.commit()


static func _grid_quad(surface: SurfaceTool, rect: Rect2, z: float, color: Color) -> void:
	var corners := [Vector3(rect.position.x, rect.position.y, z), Vector3(rect.end.x, rect.position.y, z), Vector3(rect.end.x, rect.end.y, z), Vector3(rect.position.x, rect.end.y, z)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		surface.set_color(color)
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(corners[index])


## The unlit material of the grids, in their vertices' colours over the scene dimmer.
func _grid_material() -> StandardMaterial3D:
	var result := material(Color.WHITE, true)
	result.vertex_color_use_as_albedo = true
	# The cells' colours are the types' own, in sRGB as the other ports' are.
	result.vertex_color_is_srgb = true
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result


## Switches what archetypes' headers say by default to [param heading], a value of
## [constant XREFeatureSettings.NODE_HEADING] (D-101). Takes effect on the next
## [method rebuild]; false if it is unknown or already the current one.
func set_heading(heading: StringName) -> bool:
	_pick_version += 1
	if heading == _heading or not heading in XREFeatureSettings.get_values(XREFeatureSettings.NODE_HEADING): return false
	_heading = heading
	return true


## What archetypes' headers say by default: a value of [constant XREFeatureSettings.NODE_HEADING].
func get_heading() -> StringName:
	return _heading


## What [param block]'s header says (D-101): its own [code]vr_heading[/code],
## else the setting's; the operation for a block without a member and on
## Classic cards.
func heading_of(block: Dictionary) -> StringName:
	if _style != XREFeatureSettings.ARCHETYPES or not can_head(block): return XREFeatureSettings.OPERATION
	var own := str(block.get("vr_heading", ""))
	return StringName(own) if own in [XREFeatureSettings.OPERATION, XREFeatureSettings.MEMBER] else _heading


## Whether [param block] has a member its header may say (D-101, D-106, D-108):
## any event — On Ready too, its member is ready —, a block with a member —
## a property, an animation —, a variable's Set. A call without a member, as
## Rotate X, has only its operation: its object is no member of it.
static func can_head(block: Dictionary) -> bool:
	# Break and Make say their type or class as Get says its property (D-139).
	if block.get("kind") in ["break", "make"]: return not (block.get("struct", {}) as Dictionary).is_empty()
	return block.get("kind") in ["set_variable", "signal"] or not XREBlueprintTokens.member_key(block).is_empty()


## The member [param block]'s header says in Member (D-101): its signal,
## property or animation, its variable, or what to pick.
static func member_of(block: Dictionary) -> String:
	var params: Dictionary = block.get("params", {})
	if block.get("kind") in ["break", "make"]: return XREBlueprintStructs.name_of(block.get("struct", {}))
	if block.get("kind") == "set_variable":
		var variable := str(params.get("variable", ""))
		return variable if not variable.is_empty() else "choose a box"
	var key := XREBlueprintTokens.member_key(block)
	var member := str(params.get(key, ""))
	return member if not member.is_empty() else XREBlueprintTokens.member_placeholder(block)


## The operation [param block]'s header says (D-101): Set for both Sets, On
## Signal for every event — On Ready is one too (D-107) —, else its title.
static func operation_of(block: Dictionary) -> String:
	if block.get("kind") == "signal": return "On Signal"
	if block.get("kind") in ["break", "make"]: return "Break" if block["kind"] == "break" else "Make"
	return "Set" if block.get("kind") in ["set_property", "set_variable"] else XREBlueprintGraph.title(block)


## The verb before the member in a Member header (D-107): On for an event, Set,
## Get, else the operation — "On Ready", "Set Light Energy", "Get Position".
static func verb_of(block: Dictionary) -> String:
	match str(block.get("kind", "")):
		"signal": return "On"
		"set_property", "set_variable": return "Set"
		"get_property", "get_variable": return "Get"
	return operation_of(block)


## Whether the last ray hit the switch of a card's heading (D-101).
func get_hit_swap() -> bool:
	return _hit_swap


## Where archetypes take the editor's icon of an engine class (D-099):
## [param class_icon] takes a class name and gives a [Texture2D] or null.
func set_class_icons(class_icon: Callable) -> void:
	_pick_version += 1
	_class_icon = class_icon


## Switches how nodes are drawn (D-115): which turn to the head — a value of
## [constant XREFeatureSettings.NODE_FACING] —, whether they are [param solid],
## whether a node that doesn't turn shows its face from behind
## ([param labelled_back]), where their ports are — a value of
## [constant XREFeatureSettings.PIN_PLACE] —, and whether cards that turn
## mirror themselves past 90° ([param mirror]). Takes effect on the next
## [method rebuild]; false if nothing changed or a value is unknown.
func set_node_modes(facing: StringName, solid: bool, labelled_back: bool, pins: StringName, mirror: bool) -> bool:
	_pick_version += 1
	if not facing in XREFeatureSettings.get_values(XREFeatureSettings.NODE_FACING) or not pins in XREFeatureSettings.get_values(XREFeatureSettings.PIN_PLACE): return false
	if [facing, solid, labelled_back, pins, mirror] == [_facing, _solid, _labelled_back, _pins, _card_mirror]: return false
	_facing = facing
	_solid = solid
	_labelled_back = labelled_back
	_pins = pins
	_card_mirror = mirror
	return true


## The node modes, as [method set_node_modes] takes them.
func get_node_modes() -> Array:
	return [_facing, _solid, _labelled_back, _pins, _card_mirror]


## Whether [param card] turns to the head (Node facing, D-115): every card, or only a shorthand's.
func _faces(card: Card) -> bool:
	if card.riser != null: return false
	return _facing == XREFeatureSettings.ON or (_facing == XREFeatureSettings.SHORTHANDS and card.compact)


## Whether card [param id] stands at its own yaw, which a grab turns (D-115):
## it doesn't face the head.
func turns_on_grab(id: int) -> bool:
	var card := _find_card(id)
	return card != null and card.riser == null and not _faces(card)


## Graph space ([constant XREFeatureSettings.GRAPH_SPACE], docs/graph_3d_riser.md): Cards, or Riser — solid
## nodes on execution pipes, each with a place of its own, merged whole whatever Graph drawing and Graph
## text ask. Takes effect on the next [method rebuild]; true if it changed.
func set_space(space: StringName) -> bool:
	if space == _space: return false
	_pick_version += 1
	_space = space
	_riser_laid.clear()
	_apply_merge_mode(XREFeatureSettings.CARD_MERGED if riser() else _asked_merge)
	_apply_text_merging(_asked_text or riser())
	if _preview != null: _preview.radius = RISER_WIRE_RADIUS if riser() else WIRE_RADIUS
	return true


## Riser's variants (docs/graph_3d_riser.md, items 8 and 11): Belt ports, Pipe route, Riser layout, Node names,
## Pure shape, Riser ports, Port value and Parts behind, as values of their settings. Take effect on the next
## [method rebuild]; true if they changed.
func set_riser_modes(belts: StringName, route: StringName, layout: StringName, names: StringName, pure: StringName,
		ports: StringName = XREFeatureSettings.BELTS, port_value: StringName = XREFeatureSettings.PARTS_AND_TAGS, behind: StringName = XREFeatureSettings.FLUSH) -> bool:
	if [belts, route, layout, names, pure, ports, port_value, behind] == get_riser_modes(): return false
	var options := _riser_options
	_pick_version += 1
	_belt_mode = belts
	_riser_layout = layout
	options.route = route
	options.names = names
	options.pure = pure
	options.connectors = ports == XREFeatureSettings.CONNECTORS
	options.tags_only = port_value == XREFeatureSettings.TAGS_ONLY
	options.long_necks = behind == XREFeatureSettings.LONG_NECKS
	_riser_laid.clear()
	return true


## Riser's variants as [method set_riser_modes] takes them.
func get_riser_modes() -> Array[StringName]:
	var options := _riser_options
	return [_belt_mode, options.route, _riser_layout, options.names, options.pure,
			XREFeatureSettings.CONNECTORS if options.connectors else XREFeatureSettings.BELTS,
			XREFeatureSettings.TAGS_ONLY if options.tags_only else XREFeatureSettings.PARTS_AND_TAGS,
			XREFeatureSettings.LONG_NECKS if options.long_necks else XREFeatureSettings.FLUSH]


## Riser's names and node sizes (D-188, D-189): Node height, Name overflow, Name facing, Name tip and Node
## sides, as values of their settings. Take effect on the next [method rebuild]; true if they changed.
func set_riser_looks(height: StringName, overflow: StringName, facing: StringName, tip: StringName, sides: StringName = XREFeatureSettings.STRETCHES) -> bool:
	if [height, overflow, facing, tip, sides] == get_riser_looks(): return false
	_pick_version += 1
	_riser_options.stretches = height == XREFeatureSettings.STRETCHES
	_riser_options.widens = sides == XREFeatureSettings.STRETCHES
	_riser_options.overflow = overflow
	_riser_options.facing = facing
	_name_tip = tip
	_riser_laid.clear()
	return true


## Riser's names and node sizes as [method set_riser_looks] takes them.
func get_riser_looks() -> Array[StringName]:
	return [XREFeatureSettings.STRETCHES if _riser_options.stretches else XREFeatureSettings.FIXED,
			_riser_options.overflow, _riser_options.facing, _name_tip,
			XREFeatureSettings.STRETCHES if _riser_options.widens else XREFeatureSettings.FIXED]


## The graph space shown.
func get_space() -> StringName:
	return _space


## Whether the graph is shown in Graph space Riser.
func riser() -> bool:
	return _space == XREFeatureSettings.RISER


## Where [param block]'s Riser node stands in the canvas's space: its own place in the space, else where
## the last layout put it (Riser layout Columns); the cards' places are never read.
func riser_position(block: Dictionary) -> Vector3:
	var place := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE)
	if place.get("position") is Vector3: return place["position"]
	return _riser_laid.get(int(block.get("id", -1)), Vector3.ZERO)


## The yaw of [param block]'s Riser node: its own, else the layout's (Spiral turns nodes to its middle).
func riser_yaw(block: Dictionary) -> float:
	var place := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE)
	if place.has("yaw"): return wrapf(float(place["yaw"]), -PI, PI)
	return _riser_yaws.get(int(block.get("id", -1)), 0.0)


## The turn of [param block]'s Riser node after its yaw (Node turn Free): its own, else none.
static func riser_tilt(block: Dictionary) -> Basis:
	var tilt: Variant = XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("tilt")
	return Basis((tilt as Quaternion).normalized()) if tilt is Quaternion else Basis.IDENTITY


## Gives [param block], new at [param point] in the canvas's space, its place there in Graph space Riser,
## turned to the head in steps of 15° as a new card is (D-115): a square with legs has a face; nothing in
## Cards. For the code that adds a block where the hand is.
func place_new(block: Dictionary, point: Vector3) -> void:
	if not riser(): return
	XREBlueprintGraph.set_space_value(block, XREBlueprintGraph.RISER_SPACE, "position", point)
	if _faces_user:
		var yaw := snappedf(_yaw_to(to_local(_head_position), point), YAW_STEP)
		if not is_zero_approx(yaw): XREBlueprintGraph.set_space_value(block, XREBlueprintGraph.RISER_SPACE, "yaw", yaw)


## Copies of [param blocks] for a paste or a duplicate: in Riser they stand round [param first]'s copy, which
## stands at [param point] (the canvas's space), as the blocks stand round [param first]; out of Riser, or
## where a block has no Riser place known, the copy has none and the layout places it. The blocks themselves,
## a clipboard's, stay as they are.
func place_copies(blocks: Array[Dictionary], first: Dictionary, point: Vector3) -> Array[Dictionary]:
	var copies: Array[Dictionary] = []
	var start := _copied_place(first)
	for block: Dictionary in blocks:
		var copy := block.duplicate(true)
		var at := _copied_place(block)
		if riser() and start.is_finite() and at.is_finite():
			XREBlueprintGraph.set_space_value(copy, XREBlueprintGraph.RISER_SPACE, "position", point + at - start)
		else: XREBlueprintGraph.space_place(copy, XREBlueprintGraph.RISER_SPACE).erase("position")
		copies.append(copy)
	return copies


## Where [param block]'s Riser node stands, kept or laid out; INF when it has no Riser place.
func _copied_place(block: Dictionary) -> Vector3:
	if XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("position") is Vector3 or _riser_laid.has(int(block.get("id", -1))):
		return riser_position(block)
	return Vector3.INF


## Lays out the Riser nodes of [param graph] that have no place of their own (Riser layout Columns), the
## tops of the columns 1.70 m above the floor when the canvas is in the tree (proposal of the requirements).
func _lay_riser(graph: XREBlueprintGraph) -> void:
	var heights: Dictionary[int, float] = {}
	var known: Dictionary[int, Vector3] = {}
	var cards: Dictionary[int, Vector3] = {}
	for block: Dictionary in graph.nodes:
		if is_inline(block): continue
		var id: int = block["id"]
		heights[id] = XREBlueprintRiser.height_of(block, graph.ports(block, true), graph.ports(block, false), _riser_options.pure, _riser_options.connectors)
		cards[id] = position_from_block(block)
		var place := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE)
		if place.get("position") is Vector3: known[id] = place["position"]
	var layout := XRERiserLayout.new()
	if is_inside_tree():
		layout.top = RISER_TOP - global_position.y
		layout.low = layout.top - RISER_SPAN
	# Cards and Spiral need the pipe to go any way: with Ends a node's pipe comes in on top, so Columns.
	layout.mode = _riser_layout if _riser_options.route == XREFeatureSettings.TO_NEIGHBOUR else XREFeatureSettings.COLUMNS
	layout.cards = cards
	# The workspace stands a metre in front of the head, 12 cm under the eyes (show_graph): the head here.
	layout.head = to_local(_head_position) if _faces_user and is_inside_tree() else Vector3(0, 0.12, 1.0)
	_riser_laid = layout.lay(graph, heights, known)
	_riser_yaws = layout.yaws


## The wires of each Riser node, by its block's id: its belts are laid from them alone.
var _riser_wires: Dictionary[int, Array] = {}
## The node whose free pins a wire being drawn turned to the hand ([method reach_pins]), -1 for none.
var _reaching := -1
## Where the scene object of each Target wire is, by its block and port: a Riser pin turns to it.
var _scene_ends: Dictionary[Vector2i, Vector3] = {}
## While [method rebuild] lays the belts: a node they move is merged by the rebuild's last loop, not twice.
var _building := false
## The pass of [method _lay_held] (see [member Card.lay_pass]); the list of one id it is given for one node.
var _lay_pass := 0
var _one_id: Array[int] = [0]
## No wires of a node in [member _riser_wires]: one empty list, not one made at each look.
const NO_WIRES: Array = []
## Buffers of [method _lay_belt] and [method _lay_end], grown to the most pins a node has had: the belts and ends
## of a held node are laid each frame without allocating (invariant 4).
var _in_wanted := PackedFloat32Array()
var _in_pinned := PackedByteArray()
var _in_pins: Array[XREBlueprintRiser.Pin] = []
var _out_wanted := PackedFloat32Array()
var _out_pinned := PackedByteArray()
var _out_pins: Array[XREBlueprintRiser.Pin] = []
var _belt_angles := PackedFloat32Array()
var _end_wanted := PackedVector2Array()
var _end_exec := PackedByteArray()
var _end_pinned := PackedByteArray()
var _end_spots := PackedVector2Array()
var _end_places := PackedVector2Array()
var _end_pins: Array[XREBlueprintRiser.Pin] = []


## Tag drawing (stage 7 of docs/graph_3d_riser.md): Per graph draws the tags of every settled Riser node as the
## graph's own meshes ([XRERiserTagMerge]); Per node, each node's with it, as before. How many nodes draw their own
## tags now because they moved twice in a few frames ([member Card.tags_moving]).
var _tags_per_graph := false
var _tag_merge: XRERiserTagMerge
var _tags_moving := 0
## For the tests and probes: how many times the frame's check took a node's tags in again where it stood after a
## move, and how many times one began to draw its own while it moves.
var tags_retaken := 0
var tags_evicted := 0


## Tag drawing as a value of [constant XREFeatureSettings.TAG_DRAWING]: Per node or Per graph. Returns whether
## it changed.
func set_tag_drawing(mode: StringName) -> bool:
	var per_graph := mode == XREFeatureSettings.PER_GRAPH
	if per_graph == _tags_per_graph: return false
	_pick_version += 1
	_tags_per_graph = per_graph
	if per_graph and _tag_merge == null: _tag_merge = XRERiserTagMerge.new(self)
	_tags_moving = 0
	for card: Card in _cards:
		card.tags_moving = false
		if card.merge != null: _merge_card(card)
	_flush_tags()
	return true


## Tag drawing Per graph, last in the frame's merges: a node taken in that moved since (an undo, a turn of the
## hand, inspect) is taken in again where it stands, or, moved again within [constant LOOSE_FRAMES] frames, draws
## its own tags till it stands that long; then the graph's tags merge again if any changed. Allocates nothing
## while nothing moves.
func _flush_tags() -> void:
	if _tag_merge == null: return
	if _tags_per_graph and riser():
		var frame := Engine.get_process_frames()
		for card: Card in _cards:
			var now := card.node.transform
			if card.tags_moving:
				if not now.is_equal_approx(card.tags_place):
					card.tags_place = now
					card.tags_stirred = frame
				elif frame - card.tags_stirred > LOOSE_FRAMES:
					card.tags_moving = false
					_tags_moving -= 1
					if card.merge != null: _merge_card(card)
				continue
			if not _tag_merge.holds(card.id) or now.is_equal_approx(_tag_merge.place_of(card.id)): continue
			if frame - card.tags_stirred <= LOOSE_FRAMES:
				card.tags_moving = true
				_tags_moving += 1
				tags_evicted += 1
				card.tags_place = now
				card.tags_stirred = frame
				_merge_card(card)
				continue
			card.tags_stirred = frame
			tags_retaken += 1
			_tag_merge.join(card.id, card.merge, now)
	if _tag_merge.dirty: _tag_merge.merge()


## Grows the layout's buffers to hold [param pins] pins; they never shrink.
func _grow_lay_buffers(pins: int) -> void:
	if _belt_angles.size() >= pins: return
	_in_wanted.resize(pins)
	_out_wanted.resize(pins)
	_belt_angles.resize(pins)
	_in_pinned.resize(pins)
	_out_pinned.resize(pins)
	_end_exec.resize(pins)
	_end_pinned.resize(pins)
	_end_wanted.resize(pins)
	_end_spots.resize(pins)
	_end_places.resize(pins)
	_in_pins.resize(pins)
	_out_pins.resize(pins)
	_end_pins.resize(pins)


## Lays the belts of the Riser nodes as the draw.io rule does ([XRERiserBelts]), and the connectors on their
## ends (Riser ports Connectors, [XRERiserEnds]): of every node, or of [param only]'s and its neighbours' (a
## node moved). An execution port goes on its end when its neighbour is more above or below it (the way time
## runs there) than beside it, or has none; else on its collar.
func _lay_belts(only: Card = null) -> void:
	if not riser(): return
	if only == null:
		_riser_wires.clear()
		for wire: Wire in _wires:
			for card: Card in [wire.from, wire.to]:
				if card == null: continue
				if not _riser_wires.has(card.id): _riser_wires[card.id] = []
				(_riser_wires[card.id] as Array).append(wire)
		for wire: Wire in _variable_links:
			if not _riser_wires.has(wire.from.id): _riser_wires[wire.from.id] = []
			(_riser_wires[wire.from.id] as Array).append(wire)
		for card: Card in _cards: _lay_belt(card)
		return
	_lay_belt(only)
	for wire: Wire in _riser_wires.get(only.id, NO_WIRES):
		if wire.from != null and wire.from != only: _lay_belt(wire.from)
		if wire.to != null and wire.to != only: _lay_belt(wire.to)


func _lay_belt(card: Card) -> void:
	if card.riser == null: return
	var parts := card.riser
	var inverse := card.node.transform.affine_inverse()
	var wires: Array = _riser_wires.get(card.id, NO_WIRES)
	var moved := false
	_grow_lay_buffers(parts.pins.size())
	var inputs := 0
	var outputs := 0
	for pin: XREBlueprintRiser.Pin in parts.pins:
		# An end's connectors are laid together, below.
		if pin.mode == XREBlueprintRiser.Mode.CONNECTOR: continue
		var pull := Vector3.ZERO
		for wire: Wire in wires:
			var far := _pin_wire_end(card, pin, wire)
			if far == Vector3.INF: continue
			var local := inverse * far
			if not local.is_zero_approx(): pull += local.normalized()
		# A Target wire's scene object is a neighbour too.
		if pin.input and _scene_ends.has(Vector2i(card.id, pin.index)):
			var object := inverse * _scene_ends[Vector2i(card.id, pin.index)]
			if not object.is_zero_approx(): pull += object.normalized()
		if pin.may_end:
			# To neighbour: on its end when its neighbour is more that way than beside it, or has none.
			var aside := Vector2(pull.x, pull.z).length()
			var along := pull.y if pin.input else -pull.y
			var mode := XREBlueprintRiser.Mode.END if pull.is_zero_approx() or along > aside else XREBlueprintRiser.Mode.BELT
			if mode != pin.mode:
				pin.mode = mode
				moved = true
		if pin.mode != XREBlueprintRiser.Mode.BELT:
			moved = XREBlueprintRiser.pose(card, parts, pin) or moved
			continue
		var angle := XRERiserBelts.angle_of(pull) if not pin.pinned else pin.angle
		if pin.input:
			_in_wanted[inputs] = angle
			_in_pinned[inputs] = 1 if pin.pinned else 0
			_in_pins[inputs] = pin
			inputs += 1
		else:
			_out_wanted[outputs] = angle
			_out_pinned[outputs] = 1 if pin.pinned else 0
			_out_pins[outputs] = pin
			outputs += 1
	var fixed := _belt_mode == XREFeatureSettings.FIXED
	for side: int in 2:
		var count := inputs if side == 0 else outputs
		var pins := _in_pins if side == 0 else _out_pins
		if side == 0: XRERiserBelts.lay_into(_belt_angles, _in_wanted, _in_pinned, count, fixed, parts.half)
		else: XRERiserBelts.lay_into(_belt_angles, _out_wanted, _out_pinned, count, fixed, parts.half)
		for index: int in count:
			var pin := pins[index]
			# Within a degree it stays as it is: no merge again for a hair.
			if absf(angle_difference(pin.angle, _belt_angles[index])) > BELT_STEP: pin.angle = _belt_angles[index]
			moved = XREBlueprintRiser.pose(card, parts, pin) or moved
	if parts.connectors:
		moved = _lay_end(card, inverse, wires, true) or moved
		moved = _lay_end(card, inverse, wires, false) or moved
	if moved:
		_pick_version += 1
		if not _building: _merge_card(card)


## Where [param wire] of [param card]'s [param pin] ends away from it (the canvas's space): the other node, or
## the variable's box it comes from; INF for a wire that is not the pin's, or ends nowhere known.
func _pin_wire_end(card: Card, pin: XREBlueprintRiser.Pin, wire: Wire) -> Vector3:
	# The Variable's pin has its link to the box alone.
	if pin.index < 0:
		if wire.from == card and wire.socket >= 0 and card.sockets[wire.socket] == pin.socket and _boxes.has_box(wire.variable): return _boxes.box_point(wire.variable)
	elif pin.input and wire.to == card and wire.to_port == pin.index:
		if wire.from != null: return wire.from.node.position
		if _boxes.has_box(wire.variable): return _boxes.box_point(wire.variable)
	elif not pin.input and wire.from == card and wire.from_port == pin.index and wire.to != null:
		return wire.to.node.position
	return Vector3.INF


## Lays the connectors of one end of [param card], [param input] its top one, as [XRERiserEnds] places them: a
## free one towards the middle of the far ends of its wires, a Target's scene object among them
## ([param inverse] takes the canvas's space to the node's). True if anything changed.
func _lay_end(card: Card, inverse: Transform3D, wires: Array, input: bool) -> bool:
	var parts := card.riser
	var fixed := _belt_mode == XREFeatureSettings.FIXED
	_grow_lay_buffers(parts.pins.size())
	var count := 0
	# The execution first, as the mockup lists an end: of two pulled to one place it goes inward.
	for pass_index: int in 2:
		var execution := pass_index == 0
		for pin: XREBlueprintRiser.Pin in parts.pins:
			if pin.exec != execution or pin.input != input or pin.mode != XREBlueprintRiser.Mode.CONNECTOR: continue
			var sum := Vector3.ZERO
			var ends := 0
			for wire: Wire in wires:
				var far := _pin_wire_end(card, pin, wire)
				if far == Vector3.INF: continue
				sum += inverse * far
				ends += 1
			if pin.input and _scene_ends.has(Vector2i(card.id, pin.index)):
				sum += inverse * _scene_ends[Vector2i(card.id, pin.index)]
				ends += 1
			# Belt ports Fixed: nothing is pinned.
			if fixed: pin.pinned = false
			_end_pins[count] = pin
			_end_wanted[count] = Vector2(sum.x, sum.z) / ends if ends > 0 else XRERiserEnds.FREE
			_end_exec[count] = 1 if pin.exec else 0
			_end_pinned[count] = 1 if pin.pinned else 0
			_end_spots[count] = pin.spot
			count += 1
	if count == 0: return false
	XRERiserEnds.lay_into(_end_places, _end_wanted, _end_exec, _end_pinned, _end_spots, count, parts.end_limit, fixed)
	var changed := false
	for index: int in count:
		var pin := _end_pins[index]
		# Against where it stands: a pin an undo gave another place is one that stands off it.
		var stands := Vector2(pin.root.position.x, pin.root.position.z)
		var off := stands.distance_to(_end_places[index]) > (0.00001 if pin.pinned else END_STEP)
		pin.spot = _end_places[index] if off else stands
		changed = changed or off or pin.ring.visible != pin.pinned
	if not changed: return false
	XRERiserConnectors.lay(card, parts, input)
	return true


## Gives [param card]'s pins the places [param block] keeps pinned now (an undo may have changed them): a
## belt's angle, or a connector's place on its end.
func _refresh_pins(card: Card, block: Dictionary) -> void:
	var connectors := card.riser.connectors
	var kept := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("ends" if connectors else "pins", {}) as Dictionary
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		pin.pinned = kept.has(pin.key)
		if not pin.pinned: continue
		if connectors:
			pin.spot = kept[pin.key]
			pin.kept_spot = pin.spot
		else: pin.angle = deg_to_rad(float(kept[pin.key]))


## Commits the Riser places of the nodes of [param ids] as one step of the graph's history, as
## [method commit_move] a card's: in the block's [constant XREBlueprintGraph.VR_SPACES], never its card's
## place. The first move keeps the layout: every node still where the layout put it gets that place too,
## so that the next layout moves none of them (a proposal; the author has not decided it).
func _commit_riser(document: XREBlueprintDocument, ids: Array[int], snap: bool = true) -> bool:
	# Let go by a column, a node stands on its axis (item 6).
	if snap and ids.size() == 1:
		var moved := _find_card(ids[0])
		var nearest: Card = null
		var least := COLUMN_SNAP
		# A column is of nodes with execution; the nearest axis wins.
		for card: Card in _cards:
			if card == moved or card.riser == null or card.riser.pure: continue
			var gap := Vector2(card.node.position.x - moved.node.position.x, card.node.position.z - moved.node.position.z).length()
			if gap < least:
				least = gap
				nearest = card
		if nearest != null: moved.node.position = Vector3(nearest.node.position.x, moved.node.position.y, nearest.node.position.z)
	var state := document.graph.snapshot()
	var label := "Move Blocks"
	for block: Dictionary in state["nodes"]:
		var card := _find_card(int(block["id"]))
		if card == null or card.riser == null: continue
		var placed := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("position") is Vector3
		if not ids.has(card.id) and placed: continue
		XREBlueprintGraph.set_space_value(block, XREBlueprintGraph.RISER_SPACE, "position", card.node.position)
		var place := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE)
		if not is_zero_approx(card.yaw): place["yaw"] = card.yaw
		else: place.erase("yaw")
		if not card.tilt.is_equal_approx(Basis.IDENTITY): place["tilt"] = card.tilt.get_rotation_quaternion()
		else: place.erase("tilt")
		# Node height and Node sides Stretch (D-188, D-189): a node stretched in this hold keeps its height, its
		# width and its depth; with Fixed none changes.
		if card.riser.stretches and absf(card.riser.stretch - card.riser.kept_stretch) > 0.0005:
			label = "Stretch Block"
			if card.riser.stretch > 0.0005: place["stretch"] = snappedf(card.riser.stretch, 0.0001)
			else: place.erase("stretch")
		if card.riser.widens and card.riser.widen.distance_to(card.riser.kept_widen) > 0.0005:
			label = "Stretch Block"
			if card.riser.widen.length() > 0.0005: place["widen"] = card.riser.widen.snappedf(0.0001)
			else: place.erase("widen")
	return document.perform(document.commit.bind(label, state), &"vr_graph")


## The pin of port [param port] of card [param id], an input's with [param input]; null for none.
func _pin_of(id: int, port: int, input: bool) -> XREBlueprintRiser.Pin:
	var card := _find_card(id)
	if card == null or card.riser == null: return null
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.input == input and pin.index == port: return pin
	return null


## Whether the pin of that port may be pinned: a belt's, or a connector on an end (D-186), with Belt ports
## Draw.io (item 3).
func can_pin(id: int, port: int, input: bool) -> bool:
	var pin := _pin_of(id, port, input)
	return pin != null and pin.mode in [XREBlueprintRiser.Mode.BELT, XREBlueprintRiser.Mode.CONNECTOR] and _belt_mode == XREFeatureSettings.DRAW_IO


## Whether the pin of that port is a connector on an end of its node (Riser ports Connectors): pinned at a
## place there, not at an angle.
func is_connector(id: int, port: int, input: bool) -> bool:
	var pin := _pin_of(id, port, input)
	return pin != null and pin.mode == XREBlueprintRiser.Mode.CONNECTOR


## Where the connector of that port stands on its end: (x, z) in the node's axes from the end's middle;
## [constant XRERiserEnds.FREE] for none.
func pin_spot(id: int, port: int, input: bool) -> Vector2:
	var pin := _pin_of(id, port, input)
	return pin.spot if pin != null and pin.mode == XREBlueprintRiser.Mode.CONNECTOR else XRERiserEnds.FREE


## How a connector of [param input]'s end of node [param id] follows the ray from [param origin] along
## [param direction] (global) that takes it: negative, where the ray meets the end's level, for a steep one;
## else with the hand, the point of the ray this far along it, the nearest to the end's middle now.
func end_reach(id: int, input: bool, origin: Vector3, direction: Vector3) -> float:
	var card := _find_card(id)
	if card == null or card.riser == null: return -1.0
	var frame := global_transform * card.node.transform
	var middle := frame * Vector3(0, card.riser.top if input else card.riser.bottom, 0)
	var along := direction.normalized()
	var rise := along.dot(frame.basis.y.normalized())
	if absf(rise) >= END_STEEP and (middle - origin).dot(frame.basis.y.normalized()) / rise > 0.0: return -1.0
	return maxf(0.0, (middle - origin).dot(along))


## Where the ray from [param origin] along [param direction] (global) points over the end of [param input]'s
## side of node [param id], as [method end_reach] chose with [param reach]: (x, z) in the node's axes from the
## end's middle, not held to the end; [constant XRERiserEnds.FREE] with no such point.
func end_point(id: int, input: bool, origin: Vector3, direction: Vector3, reach: float) -> Vector2:
	var card := _find_card(id)
	if card == null or card.riser == null: return XRERiserEnds.FREE
	var to_card := (global_transform * card.node.transform).affine_inverse()
	var point := to_card * (origin + direction.normalized() * maxf(reach, 0.0))
	if reach < 0.0:
		var along := to_card.basis * direction
		if is_zero_approx(along.y): return XRERiserEnds.FREE
		var level := card.riser.top if input else card.riser.bottom
		var t := (level - point.y) / along.y
		if t <= 0.0: return XRERiserEnds.FREE
		point += along * t
	return Vector2(point.x, point.z)


## Takes the connector of that port to [param spot] on its end, held to the end and pinned there for now: a
## drag's preview, as [method preview_pin] a belt's pin.
func preview_spot(id: int, port: int, input: bool, spot: Vector2) -> void:
	var pin := _pin_of(id, port, input)
	if pin == null or pin.mode != XREBlueprintRiser.Mode.CONNECTOR: return
	_pick_version += 1
	var card := _find_card(id)
	pin.pinned = true
	pin.spot = spot.clamp(-card.riser.end_limit, card.riser.end_limit)
	pin.kept_spot = pin.spot
	_loosen(card)
	# The end laid, the others make room; its tags' meshes move with it, so a held node merges nothing.
	_lay_belt(card)
	update_wires()


## Commits the connector of that port pinned at [param spot] on its end — or no longer pinned with
## [constant XRERiserEnds.FREE] — to the block's Riser place, as one step of the graph's history.
func commit_spot(document: XREBlueprintDocument, id: int, port: int, input: bool, spot: Vector2) -> bool:
	var pin := _pin_of(id, port, input)
	if pin == null or pin.mode != XREBlueprintRiser.Mode.CONNECTOR: return false
	_pick_version += 1
	var free := spot == XRERiserEnds.FREE
	var limit := _find_card(id).riser.end_limit
	var state := document.graph.snapshot()
	for block: Dictionary in state["nodes"]:
		if block["id"] != id: continue
		var ends := (XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("ends", {}) as Dictionary).duplicate()
		if free: ends.erase(pin.key)
		else: ends[pin.key] = spot.clamp(-limit, limit).snappedf(0.0001)
		XREBlueprintGraph.set_space_value(block, XREBlueprintGraph.RISER_SPACE, "ends", ends)
	return document.perform(document.commit.bind("Free Port" if free else "Pin Port", state), &"vr_graph")


## The yaw of card [param id] about the vertical, its own (D-115; a Riser node's).
func get_block_yaw(id: int) -> float:
	var card := _find_card(id)
	return card.yaw if card != null else 0.0


## Its angle on its belt, in its node's axes; whether it is pinned.
func pin_angle(id: int, port: int, input: bool) -> float:
	var pin := _pin_of(id, port, input)
	return pin.angle if pin != null else NAN


func is_pinned(id: int, port: int, input: bool) -> bool:
	var pin := _pin_of(id, port, input)
	return pin != null and pin.pinned


## Where along its belt the ray from [param origin] along [param direction] (global) points: the angle,
## in the node's axes, of where it meets the belt's level, or of its nearest point to the node's axis.
func belt_angle(id: int, input: bool, origin: Vector3, direction: Vector3) -> float:
	var card := _find_card(id)
	if card == null or card.riser == null: return NAN
	var to_card := (global_transform * card.node.transform).affine_inverse()
	var from := to_card * origin
	var along := to_card.basis * direction
	var level := card.riser.upper if input else card.riser.lower
	var point := from
	if absf(along.y) > 0.001:
		var t := (level - from.y) / along.y
		if t > 0.0: point = from + along * t
	else:
		point = from + along * maxf(0.0, -from.dot(along) / along.length_squared())
	return XRERiserBelts.angle_of(point)


## Takes the pin of that port to [param angle] on its belt, pinned there for now: a slide's preview, as
## [method preview_move] a card's.
func preview_pin(id: int, port: int, input: bool, angle: float) -> void:
	var pin := _pin_of(id, port, input)
	if pin == null: return
	_pick_version += 1
	pin.pinned = true
	pin.angle = angle
	var card := _find_card(id)
	_loosen(card)
	var moved := XREBlueprintRiser.pose(card, card.riser, pin)
	_lay_belt(card)
	# The belt laid after the pin finds it where it is: the pin's own move merges here.
	if moved: _merge_card(card)
	update_wires()


## Commits the pin of that port pinned at [param angle] (radians, the node's axes) — or no longer pinned
## with NAN — to the block's Riser place, as one step of the graph's history (item 3).
func commit_pin(document: XREBlueprintDocument, id: int, port: int, input: bool, angle: float) -> bool:
	var pin := _pin_of(id, port, input)
	if pin == null: return false
	_pick_version += 1
	var state := document.graph.snapshot()
	for block: Dictionary in state["nodes"]:
		if block["id"] != id: continue
		var pins := (XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE).get("pins", {}) as Dictionary).duplicate()
		if is_nan(angle): pins.erase(pin.key)
		else: pins[pin.key] = snappedf(rad_to_deg(angle), 0.1)
		XREBlueprintGraph.set_space_value(block, XREBlueprintGraph.RISER_SPACE, "pins", pins)
	return document.perform(document.commit.bind("Pin Port" if not is_nan(angle) else "Free Port", state), &"vr_graph")


## Node turn (docs/graph_3d_inspect.md): turns the held node [param id] by [param turn] from its own
## orientation, about the point [param local_contact] of it the hand holds at [param contact] (global).
func turn_held(id: int, turn: Basis, contact: Vector3, local_contact: Vector3) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null: return
	_pick_version += 1
	card.node.basis = turn * Basis(Vector3.UP, card.yaw) * card.tilt
	card.node.global_position = contact - card.node.global_basis * local_contact
	_face_riser(card)
	update_wires()


## Node grab As object: the held node [param id] turned by [param turn] — the hand's turn since it took
## it — from its own orientation, about the point [param local_contact] of it the hand holds at
## [param contact] (global); [method commit_move] keeps the orientation.
func preview_carry(id: int, turn: Basis, contact: Vector3, local_contact: Vector3) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null: return
	_pick_version += 1
	card.held_frame = Engine.get_process_frames()
	card.yaw = card.block_yaw
	card.tilt = card.block_tilt
	_orient(card)
	var yaw := Basis(Vector3.UP, card.yaw)
	card.node.global_basis = turn * card.node.global_basis
	card.tilt = (yaw.inverse() * card.node.basis.orthonormalized()).orthonormalized()
	card.node.global_position = contact - card.node.global_basis * local_contact
	_lay_held_one(id)
	_face_riser(card)
	_update_held_wires()


## Node height Stretch (D-188): whether node [param id] can be made taller.
func can_stretch(id: int) -> bool:
	var card := _find_card(id)
	return card != null and card.riser != null and card.riser.stretches


## How much taller than standard node [param id] stands now, and the most it can.
func get_stretch(id: int) -> float:
	var card := _find_card(id)
	return card.riser.stretch if card != null and card.riser != null else 0.0


func stretch_limit(id: int) -> float:
	var card := _find_card(id)
	return maxf(0.0, XREBlueprintRiser.TALLEST - card.riser.standard) if card != null and card.riser != null else 0.0


## Where node [param id]'s middle is and which way its axis points, in the world.
func get_node_pose(id: int) -> Transform3D:
	var card := _find_card(id)
	return card.node.global_transform if card != null else Transform3D.IDENTITY


## Node sides Stretch (D-189): whether node [param id] can be made wider and deeper.
func can_widen(id: int) -> bool:
	var card := _find_card(id)
	return card != null and card.riser != null and card.riser.widens


## How much wider (x) and deeper (y) than standard node [param id] stands now, and the most it can each way.
func get_widen(id: int) -> Vector2:
	var card := _find_card(id)
	return card.riser.widen if card != null and card.riser != null else Vector2.ZERO


func widen_limit(id: int) -> float:
	var card := _find_card(id)
	return maxf(0.0, XREBlueprintRiser.WIDEST - card.riser.standard_width) if card != null and card.riser != null else 0.0


## A second hand stretches the held node [param id] (D-188): it stands [param stretch] taller than standard
## with its middle at [param middle] (global), turned as it is, its body, collars and faces moved rather than
## made again; [method commit_move] keeps it.
func preview_stretch(id: int, stretch: float, middle: Vector3) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null: return
	_preview_size(card, stretch if card.riser.stretches else card.riser.stretch, card.riser.widen, middle)


## As [method preview_stretch], the node [param widen] wider (x) and deeper (y) than standard (D-189).
func preview_widen(id: int, widen: Vector2, middle: Vector3) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null or not card.riser.widens: return
	_preview_size(card, card.riser.stretch, widen.clamp(Vector2.ZERO, Vector2.ONE * widen_limit(id)), middle)


func _preview_size(card: Card, stretch: float, widen: Vector2, middle: Vector3) -> void:
	if not (card.riser.stretches or card.riser.widens): return
	var id := card.id
	_pick_version += 1
	card.held_frame = Engine.get_process_frames()
	var starts := _stretching != id
	_stretching = id
	var sized := not (is_equal_approx(stretch, card.riser.stretch) and widen.is_equal_approx(card.riser.widen))
	if sized: XREBlueprintRiser.stretch_to(card, card.riser, stretch, widen)
	card.node.global_position = middle
	if starts and _loose.has(id): _loose[id] = false
	_lay_held_one(id)
	if starts: _merge_card(card)
	if sized: XREBlueprintFocus.lay_cover(card.node)
	_update_held_wires()


## The second hand let the stretched node go: it is drawn as any held node again.
func end_stretch() -> void:
	var card := _find_card(_stretching) if _stretching >= 0 else null
	_stretching = -1
	if card == null: return
	if _loose.has(card.id): _loose[card.id] = false
	_merge_card(card)


## Stands [param card]'s plus and trash upright over it as it is turned now, lays its connectors' tags for
## its lean, and turns its faces as its orientation asks (Name facing After 45°, D-188), merging it again if
## anything moved.
func _face_riser(card: Card) -> void:
	if card.riser == null: return
	var moved := false
	if card.riser.connectors:
		var up := XRERiserConnectors.world_up(card)
		if up.angle_to(card.riser.leaned) > RELEAN:
			card.riser.leaned = up
			for side: int in 2: moved = XRERiserConnectors.lay(card, card.riser, side == 1) or moved
	moved = XREBlueprintRiser.lay_buttons(card, card.riser) or moved
	var world := card.node.global_basis if card.node.is_inside_tree() else card.node.basis
	if card.riser.looks == null or not card.riser.looks.lay((world.inverse() * Vector3.UP).normalized()):
		if moved: _merge_if_changed(card)
		return
	_riser_ways[card.id] = card.riser.looks.get_ways()
	if _loose.has(card.id): _loose[card.id] = false
	if card.merge != null: _merge_card(card)


## Node inspect: shows the Riser node [param id] the part [param amount] (0 to 1) of the way from its place
## to [param center] (global), turned that part of [param turn] from its own orientation, its pins as they
## are; with 0 it stands at its place again. Nothing is kept.
func preview_inspect(id: int, center: Vector3, turn: Basis, amount: float) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null: return
	_pick_version += 1
	card.node.position = card.base
	_orient(card)
	if amount > 0.0:
		var home := card.node.global_transform
		var part := Basis(Quaternion.IDENTITY.slerp(turn.get_rotation_quaternion(), amount))
		card.node.global_transform = Transform3D(part * home.basis, home.origin.lerp(center, amount))
	_face_riser(card)
	update_wires()


## Node turn Stays: the held node keeps [param turn]'s turn about the vertical to the nearest 90°, for
## its commit; the rest of the turn goes. With [param free] (Node turn Free) it keeps the whole turn,
## about every axis, after its yaw.
func keep_turn(id: int, turn: Basis, free: bool = false) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null: return
	if free:
		var yaw := Basis(Vector3.UP, card.yaw)
		card.tilt = (yaw.inverse() * turn.orthonormalized() * yaw * card.tilt).orthonormalized()
	else:
		var forward := turn * Vector3.BACK
		var yaw := atan2(forward.x, forward.z) if Vector2(forward.x, forward.z).length() > 0.01 else 0.0
		card.yaw = wrapf(card.yaw + snappedf(yaw, PI * 0.5), -PI, PI)
	_orient(card)
	_lay_belts(card)
	_face_riser(card)


## Turn grid: turns node [param id], as it stands, about its middle to the nearest turn of a grid of
## [param step] radians about its column, for its commit.
func snap_turn(id: int, step: float) -> void:
	var card := _find_card(id)
	if card == null or card.riser == null or step <= 0.0: return
	_pick_version += 1
	card.tilt = XREBlueprintRiser.grid_turn(card.tilt, step)
	_orient(card)
	_lay_belts(card)
	_face_riser(card)
	update_wires()


## The nodes of the column of graph edge [param edge], an execution pipe (item 6): the nodes standing on its
## two ends' axis, wired by execution, and their sources; empty when it is no Riser pipe.
func column_of_edge(edge: int) -> Array[int]:
	var ids: Array[int] = []
	var wire := _find_wire(edge)
	if not riser() or wire == null or wire.from == null or wire.to == null or wire.from.output_types[wire.from_port] != XREBlueprintGraph.EXEC: return ids
	var axis := wire.from.node.position
	var queue: Array[Card] = [wire.from]
	while not queue.is_empty():
		var card: Card = queue.pop_back()
		if ids.has(card.id): continue
		ids.append(card.id)
		for other: Wire in _riser_wires.get(card.id, []):
			for next: Card in [other.from, other.to]:
				if next == null or ids.has(next.id): continue
				var execution := other.from != null and other.from.output_types[other.from_port] == XREBlueprintGraph.EXEC
				var on_axis := Vector2(next.node.position.x - axis.x, next.node.position.z - axis.z).length() < COLUMN_SNAP
				# Along the pipe on the axis; a source of one of them wherever it stands.
				if execution and on_axis or not execution and next == other.from: queue.append(next)
	return ids


## Turns the nodes [param ids], which stood at [param starts] with [param yaws], by [param angle] about the
## vertical through [param axis] (the canvas's space): a column's turn's preview, as [method preview_group].
func preview_column(ids: Array[int], starts: Array[Vector3], yaws: Array[float], axis: Vector3, angle: float) -> void:
	_pick_version += 1
	var turn := Basis(Vector3.UP, angle)
	for index: int in ids.size():
		var card := _find_card(ids[index])
		if card == null: continue
		var offset := starts[index] - axis
		offset.y = 0.0
		card.node.position = Vector3(axis.x, starts[index].y, axis.z) + turn * offset
		card.yaw = wrapf(yaws[index] + angle, -PI, PI)
		_orient(card)
	_lay_held(ids)
	_update_held_wires()


## Riser nodes held (a drag, a group, a column), with their neighbours, drawn unmerged till a few frames after
## the last preview: their pins move every frame, and merging them again each time cost 2–3.5 ms a frame on the
## PC (D-182). Merged again by [method _merge_changed], once.
var _loose: Dictionary[int, bool] = {}
## The frame of the last preview that loosened nodes.
var _loose_frame := 0
## Frames after the last preview before the loose nodes are merged again.
const LOOSE_FRAMES := 3


## Lays the belts of the held nodes of [param ids] and their neighbours, loosened first: each of them once, a
## pass of its own ([member Card.lay_pass]) that [method _update_held_wires] lays the wires of.
func _lay_held(ids: Array[int]) -> void:
	_lay_pass += 1
	for id: int in ids:
		var card := _find_card(id)
		if card == null: continue
		if card.riser == null:
			card.lay_pass = _lay_pass
			continue
		_loosen(card)
		_lay_once(card)
		for wire: Wire in _riser_wires.get(card.id, NO_WIRES):
			if wire.from != null: _lay_once(wire.from)
			if wire.to != null: _lay_once(wire.to)


## [method _lay_held] of node [param id] alone, without a list to make.
func _lay_held_one(id: int) -> void:
	_one_id[0] = id
	_lay_held(_one_id)


## Lays [param card]'s belt unless this pass laid it already.
func _lay_once(card: Card) -> void:
	if card.lay_pass == _lay_pass: return
	card.lay_pass = _lay_pass
	_lay_belt(card)


## After [method _lay_held]: lays again the wires of the nodes its pass laid (the held ones and their
## neighbours, whose pins it moved), their variables' links, and the arrowheads; the other wires did not move.
func _update_held_wires() -> void:
	_pick_version += 1
	for wire: Wire in _wires:
		if wire.from != null and wire.from.lay_pass == _lay_pass or wire.to != null and wire.to.lay_pass == _lay_pass: _update_wire(wire)
	for link: Wire in _variable_links:
		if link.from != null and link.from.lay_pass == _lay_pass: _update_variable_link(link)
	_lay_arrows()


## Draws [param card] and its neighbours unmerged while it is held.
func _loosen(card: Card) -> void:
	_loose_frame = Engine.get_process_frames()
	if not _loose.has(card.id):
		_loose[card.id] = false
		_merge_card(card)
	for wire: Wire in _riser_wires.get(card.id, NO_WIRES):
		if wire.from != null: _loosen_one(wire.from)
		if wire.to != null: _loosen_one(wire.to)


func _loosen_one(other: Card) -> void:
	if _loose.has(other.id): return
	_loose[other.id] = false
	_merge_card(other)


## Merges the loose nodes again, the hold over.
func _settle() -> void:
	var ids := _loose.keys()
	_loose.clear()
	for id: int in ids:
		var card := _find_card(id)
		if card != null: _merge_card(card)


## Commits the places and yaws the nodes of [param ids] have now, as one step of the graph's history.
func commit_column(document: XREBlueprintDocument, ids: Array[int]) -> bool:
	_pick_version += 1
	return _commit_riser(document, ids, false)


## While a wire is drawn, the free pins of [param id]'s belt on the side the wire goes into turn to
## [param point] (the hand's, the canvas's space), so a port behind the node is reached without turning it
## (item 6); -1 gives the last node's pins back to their wires.
func reach_pins(id: int, point: Vector3, inputs: bool) -> void:
	if not riser(): return
	if _reaching >= 0 and _reaching != id:
		var last := _find_card(_reaching)
		_reaching = -1
		if last != null: _lay_belt(last)
	var card := _find_card(id)
	if card == null or card.riser == null: return
	_reaching = id
	var angle := XRERiserBelts.angle_of(card.node.transform.affine_inverse() * point)
	if is_inf(angle): return
	var moved := false
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.input != inputs or pin.index < 0 or pin.pinned or pin.mode != XREBlueprintRiser.Mode.BELT: continue
		var wired := false
		for wire: Wire in _riser_wires.get(card.id, []):
			if (wire.to == card and wire.to_port == pin.index) if inputs else (wire.from == card and wire.from_port == pin.index): wired = true
		if wired: continue
		if absf(angle_difference(pin.angle, angle)) <= BELT_STEP: continue
		pin.angle = angle
		moved = XREBlueprintRiser.pose(card, card.riser, pin) or moved
	if moved:
		_pick_version += 1
		_merge_card(card)


## Makes [param card], new in [method rebuild], [param block]'s Riser node at its place in the space,
## with a plus and a trash over it as a card has.
func _add_riser_node(card: Card, graph: XREBlueprintGraph, block: Dictionary) -> void:
	var place := XREBlueprintGraph.space_place(block, XREBlueprintGraph.RISER_SPACE)
	card.base = riser_position(block)
	card.block_yaw = riser_yaw(block)
	card.yaw = card.block_yaw
	card.block_tilt = riser_tilt(block)
	card.tilt = card.block_tilt
	card.node.position = card.base
	add_child(card.node)
	var inputs := graph.ports(block, true)
	var outputs := graph.ports(block, false)
	_riser_options.heading = _heading
	_riser_options.shapes = _port_shapes
	_riser_options.values = _value_mode != XREFeatureSettings.WINDOW
	_riser_options.plugs = _value_mode == XREFeatureSettings.PLUGS
	_riser_options.adapters = XREBlueprintTokens.adapter(_target_mode)
	_riser_options.variables = _variable_mode == XREFeatureSettings.BOXES
	_riser_options.class_icon = _class_icon
	card.riser = XREBlueprintRiser.build(card, graph, block, inputs, outputs, _riser_options)
	card.node.set_meta(XREBlueprintFocus.SOLID, true)
	card.normal = card.mesh.material_override
	card.fixed = block.get("kind") in ["entry", "return"]
	card.plus = Node3D.new()
	card.node.add_child(card.plus)
	if _plus_shown:
		var face := Node3D.new()
		face.position = card.plus_point
		card.plus.add_child(face)
		card.plus_faces.append(face)
		for size: Vector3 in [Vector3(0.018, 0.004, 0.002), Vector3(0.004, 0.018, 0.002)]:
			face.add_child(XRERig.create_vr_mesh(shared_box(size), shared_material(Color.WHITE, true)))
	card.trash = Node3D.new()
	card.trash.position = card.trash_point
	card.node.add_child(card.trash)
	if not card.fixed and _trash_shown:
		var trash := XRERig.create_vr_mesh(_trash_mesh, _archetype_trash if _style == XREFeatureSettings.ARCHETYPES else _trash_material)
		if _style == XREFeatureSettings.ARCHETYPES: trash.scale = Vector3.ONE * TRASH_SCALE
		card.trash.add_child(trash)
	# Over the node, in its column's gap: they show while the ray is on it ([method _look_card]).
	card.trash.visible = false
	card.plus.visible = false
	card.plus.set_meta(XREBlueprintRiser.PIN_META, true)
	card.trash.set_meta(XREBlueprintRiser.PIN_META, true)
	card.labels.assign(card.node.find_children("", "Label3D", true, false))
	_orient(card)
	# A node made again keeps which way its faces were turned, so that the 5° margin holds across it.
	if card.riser.looks != null and _riser_ways.has(card.id): card.riser.looks.set_ways(_riser_ways[card.id])
	_face_riser(card)
	_cards.append(card)


## Switches where signs' ports are to their rims ([param rim], D-115). Takes
## effect on the next [method rebuild]; true if it changed.
func set_rim_ports(rim: bool) -> bool:
	_pick_version += 1
	if rim == _rim_ports: return false
	_rim_ports = rim
	return true


## Switches how the graph turns to the head — a value of
## [constant XREFeatureSettings.GRAPH_TURN] — and whether by its parts (D-115).
## Takes effect on the next [method rebuild]; false if nothing changed or the mode is unknown.
func set_turn_modes(turn: StringName, by_parts: bool) -> bool:
	_pick_version += 1
	if not turn in XREFeatureSettings.get_values(XREFeatureSettings.GRAPH_TURN) or [turn, by_parts] == [_turn_mode, _by_parts]: return false
	_turn_mode = turn
	_by_parts = by_parts
	for part: Part in _parts: part.target = 0.0
	return true


## The turn modes, as [method set_turn_modes] takes them.
func get_turn_modes() -> Array:
	return [_turn_mode, _by_parts]


## Switches the arrowheads of execution and data wires to values of
## [constant XREFeatureSettings.EXEC_ARROWS], open ones if [param open] (D-115).
## Takes effect at once; false if nothing changed or a mode is unknown.
func set_arrow_modes(execution: StringName, data: StringName, open: bool) -> bool:
	var modes := XREFeatureSettings.get_values(XREFeatureSettings.EXEC_ARROWS)
	if not execution in modes or not data in modes or [execution, data, open] == [_exec_arrows, _data_arrows, _open_arrows]: return false
	_exec_arrows = execution
	_data_arrows = data
	_open_arrows = open
	_lay_arrows()
	return true


## Whether nothing may turn now: something in the graph is held or drawn (D-115).
func set_turn_frozen(frozen: bool) -> void:
	_turn_frozen = frozen


## Whether nothing may turn now, as [method set_turn_frozen] last said.
func is_turn_frozen() -> bool:
	return _turn_frozen


## Switches how ports are drawn to [param display], a value of
## [constant XREFeatureSettings.PORT_DISPLAY]. Takes effect on the next
## [method rebuild]; false if it is unknown or already the current one.
func set_port_display(display: StringName) -> bool:
	_pick_version += 1
	if display == _port_display or not display in XREFeatureSettings.get_values(XREFeatureSettings.PORT_DISPLAY): return false
	_port_display = display
	return true


## Whether cards have their plus ([constant XREFeatureSettings.CARD_PLUS], D-058);
## true if that changed, for a rebuild.
func set_plus_shown(shown: bool) -> bool:
	_pick_version += 1
	if shown == _plus_shown: return false
	_plus_shown = shown
	return true


## Whether cards, Riser nodes and variable boxes have their trash ([constant XREFeatureSettings.DELETE_ICONS]);
## true if that changed, for a rebuild.
func set_trash_shown(shown: bool) -> bool:
	_pick_version += 1
	if shown == _trash_shown: return false
	_trash_shown = shown
	_boxes.trash_shown = shown
	return true


## Whether a Riser box has no connectors, its wires aimed from its middle ([constant XREFeatureSettings.BOX_WIRES]);
## true if that changed, for a rebuild.
func set_box_wires(floating: bool) -> bool:
	_pick_version += 1
	if floating == _boxes.floating: return false
	_boxes.floating = floating
	return true


## Whether cards have the copy button ([constant XREFeatureSettings.BLOCK_COPY],
## D-093); true if that changed, for a rebuild.
func set_copy_shown(shown: bool) -> bool:
	_pick_version += 1
	if shown == _copy_shown: return false
	_copy_shown = shown
	return true


## Whether wires bend ([constant XREFeatureSettings.WIRE_BENDS], D-081): drawn
## through their bends, which the ray takes. Off, wires are drawn as before
## and the graph keeps their bends. True if that changed, for a rebuild.
func set_bends_shown(shown: bool) -> bool:
	_pick_version += 1
	if shown == _bends_shown: return false
	_bends_shown = shown
	return true


## Whether wires bend ([method set_bends_shown]).
func get_bends_shown() -> bool:
	return _bends_shown


## How ports are drawn: a value of [constant XREFeatureSettings.PORT_DISPLAY].
func get_port_display() -> StringName:
	return _port_display


## Switches how parameters show on the cards (D-052): the values of
## [constant XREFeatureSettings.VALUE_INPUT], [constant XREFeatureSettings.TARGET_INPUT],
## [constant XREFeatureSettings.ANIMATION_WAIT] and
## [constant XREFeatureSettings.VARIABLE_INPUT]. Takes effect on the next
## [method rebuild]; false if nothing changed.
func set_parameter_modes(values: StringName, targets: StringName, wait: StringName, variables: StringName) -> bool:
	_pick_version += 1
	if [values, targets, wait, variables] == [_value_mode, _target_mode, _wait_mode, _variable_mode]: return false
	_value_mode = values
	_target_mode = targets
	_wait_mode = wait
	_variable_mode = variables
	return true


## The current parameter settings, as [method set_parameter_modes] takes them.
func get_parameter_modes() -> Array[StringName]:
	return [_value_mode, _target_mode, _wait_mode, _variable_mode]


## Initializes the view's center once on open, keeping it fixed during edits.
func center_graph(graph: XREBlueprintGraph) -> void:
	_pick_version += 1
	# Another graph's parts keep nothing of the last one's turn or mirror.
	_riser_ways.clear()
	_parts = []
	_offset = Vector2.ZERO
	_depth = 0.0
	if graph.vr_placed: _offset = graph.vr_center
	elif not graph.nodes.is_empty():
		var low: Vector2 = graph.nodes[0]["position"]
		var high := low
		for block: Dictionary in graph.nodes:
			var point: Vector2 = block["position"]
			low = low.min(point)
			high = high.max(point)
		_offset = (low + high) * 0.5
	if graph.function_signature.is_empty(): _root_offset = _offset


## Puts [param graph]'s Entry at [param point], in the canvas's space, as deep
## too: a function's body opened from a call stands in the call's place, one
## opened from the Functions window over it (D-148)
## (docs/blueprint_functions.md). Not kept in the graph.
func center_at(graph: XREBlueprintGraph, point: Vector3) -> void:
	_pick_version += 1
	center_graph(graph)
	for block: Dictionary in graph.nodes:
		if block["kind"] != "entry": continue
		var at: Vector2 = block["position"]
		_offset = Vector2(at.x - point.x / PIXEL_SIZE, at.y + point.y / PIXEL_SIZE)
		_depth = float(block.get("vr_depth", 0.0)) - point.z
		return


## XY origin to persist together with the workspace pose, avoiding reopen recentering.
func get_graph_center() -> Vector2:
	return _offset


## Where the view stands on its graph: the graph XY and the depth at the
## canvas's origin, to come back to ([method set_view]).
func get_view() -> Vector3:
	return Vector3(_offset.x, _offset.y, _depth)


## Shows the graph from [param view], as [method get_view] gave it.
func set_view(view: Vector3) -> void:
	_pick_version += 1
	_offset = Vector2(view.x, view.y)
	_depth = view.z


## Rebuilds only after document changes; never called by the frame loop.
func rebuild(graph: XREBlueprintGraph) -> void:
	_pick_version += 1
	_structure = graph.structure_key()
	for card: Card in _cards:
		remove_child(card.node)
		card.node.queue_free()
	for wire: Wire in _wires: _free_wire(wire)
	for link: Wire in _variable_links: _free_wire(link)
	_cards.clear()
	_loose.clear()
	_stretching = -1
	if _tag_merge != null: _tag_merge.clear()
	_tags_moving = 0
	_level_queue.clear()
	# The title over a far card (D-172) was the old card's: it goes until a ray is on a new one (D-173).
	_tip_right = -1
	_tip_left = -1
	if _tip != null: _tip.visible = false
	if _plate != null: _plate.visible = false
	_plate_of = -1
	_wires.clear()
	_variable_links.clear()
	_bend_right = Vector2i(-1, -1)
	_bend_left = Vector2i(-1, -1)
	_ghost_right.visible = false
	_ghost_left.visible = false
	_hover_right = -1
	_hover_left = -1
	_delete_right = -1
	_delete_left = -1
	_copy_right = -1
	_copy_left = -1
	_open_right = -1
	_open_left = -1
	_pure_right = -1
	_pure_left = -1
	_function = graph.function_signature
	_swap_right = -1
	_swap_left = -1
	_port_right = Vector2i(-1, -1)
	_port_left = Vector2i(-1, -1)
	_socket_right = Vector2i(-1, -1)
	_socket_left = Vector2i(-1, -1)
	_edge_right = -1
	_edge_left = -1
	# The ports an inline Get Variable's link is in (D-074): the card that has the port shows it.
	_linked_inputs.clear()
	for edge: Dictionary in graph.edges:
		var source := graph.find_node(edge["from"])
		if not is_inline(source) or not XREBlueprintLinks.is_link(source, XREBlueprintLinks.VARIABLE): continue
		var variable := str((source["params"] as Dictionary).get("variable", ""))
		_linked_inputs[Vector2i(edge["to"], edge["to_port"])] = {"variable": variable, "getter": source["id"],
				"type": XREBlueprintGraph.port_type(XREBlueprintGraph.variable_type(graph.find_variable(variable)))}
	if riser(): _lay_riser(graph)
	for block: Dictionary in graph.nodes:
		# An inline Get Variable is no card: its wire comes from the variable's box (D-061).
		if is_inline(block): continue
		var card := Card.new()
		card.id = block["id"]
		card.node = Node3D.new()
		card.node.name = "Block%d" % card.id
		if riser():
			_add_riser_node(card, graph, block)
			continue
		card.base = position_from_block(block)
		card.block_yaw = yaw_of(block)
		card.yaw = card.block_yaw
		card.node.position = card.base
		add_child(card.node)
		var inputs := graph.ports(block, true)
		var outputs := graph.ports(block, false)
		var layout := _layout(graph, block, inputs, outputs)
		var archetype := _style == XREFeatureSettings.ARCHETYPES
		card.shape = _sign_shape(block, inputs, outputs) if archetype else XREBlueprintShapes.Shape.NONE
		card.compact = XREBlueprintGraph.is_operator(block) or card.shape != XREBlueprintShapes.Shape.NONE
		var chip := ""
		if archetype and not card.compact and _is_bead(block, inputs, layout):
			card.bead = true
			card.compact = true
			card.shape = XREBlueprintShapes.Shape.CIRCLE
			_bead_layout(block, inputs, layout)
			var sides := maxi((layout[0] as Array).size(), (layout[1] as Array).size())
			var radius := BEAD_LARGE if sides >= 3 else BEAD_RADIUS
			card.width = radius * 2.0
			card.height = radius * 2.0
			card.outline = XREBlueprintShapes.circle(radius)
			card.shape_inputs = XREBlueprintShapes.arc((layout[0] as Array).size(), radius, -1.0)
			card.shape_outputs = XREBlueprintShapes.arc((layout[1] as Array).size(), radius, 1.0)
			var values := 0
			for spec: Array in inputs:
				if not int(spec[1]) in [XREBlueprintGraph.EXEC, XREBlueprintGraph.OBJECT]: values += 1
			card.named_tokens = values >= 2
		elif archetype and not card.compact and block["kind"] == "get_variable" and _variable_mode != XREFeatureSettings.BOXES:
			# A Get Variable without boxes is a tag (D-106): its name and its output.
			card.tag = true
			card.compact = true
			card.shape = XREBlueprintShapes.Shape.PILL
			var named := str((block["params"] as Dictionary).get("variable", ""))
			card.width = text_width(named if not named.is_empty() else "variable", 21) + 0.06
			card.height = TAG_HEIGHT
			card.outline = XREBlueprintShapes.stadium(Vector2(card.width, card.height))
		elif archetype and not card.compact:
			card.headed = true
			chip = _head_layout(block, inputs, outputs, layout)
		if card.bead or card.tag: pass
		elif card.shape != XREBlueprintShapes.Shape.NONE:
			var size := XREBlueprintShapes.size_of(card.shape, inputs.size())
			card.width = size.x
			card.height = size.y
			card.outline = XREBlueprintShapes.outline(card.shape, inputs.size())
			card.shape_inputs = XREBlueprintShapes.inputs(card.shape, inputs.size())
		elif card.compact:
			card.height = OPERATOR_PAD + maxi((layout[0] as Array).size(), 1) * ROW_HEIGHT
			card.width = _operator_width(graph, block, inputs)
			card.first_row = ((layout[0] as Array).size() - 1) * ROW_HEIGHT * 0.5
		elif card.headed:
			var rows := maxi((layout[0] as Array).size(), (layout[1] as Array).size()) - 1
			card.height = HEAD_HEIGHT + HEAD_GAP * 2.0 + maxi(rows, 0) * ROW_HEIGHT + (0.02 if rows <= 0 else 0.0)
		else:
			card.height = 0.08 + maxi((layout[0] as Array).size(), (layout[1] as Array).size()) * ROW_HEIGHT
			card.first_row = card.height * 0.5 - 0.064
		var cuboid := _solid
		var body_size := Vector3(card.width, card.height, CUBOID_DEPTH if cuboid else CARD_THICKNESS)
		card.face = (CUBOID_DEPTH - CARD_THICKNESS) * 0.5 if cuboid else 0.0
		card.bounds = AABB(-body_size * 0.5, body_size)
		var group := XREBlueprintIcons.group_of(block, inputs, outputs)
		card.normal = _body_materials[card_group(block)]
		card.frame_material = _frame_material
		if archetype:
			var pure := group == XREBlueprintIcons.Group.PURE
			card.normal = _archetype_faces[2 if card.compact else 1 if pure else 0]
			if card.tag and not outputs.is_empty(): card.normal = _tag_face(int((outputs[0] as Array)[1]))
			# A bead is its group's colour, rimmed white as the execution is (D-103).
			if card.bead and not pure:
				card.normal = _head_materials[group]
				card.frame_material = _type_frame(XREBlueprintGraph.EXEC)
			# A pure function is framed in its result's color, as its wire is.
			if pure and _pure_type(block, outputs) >= 0: card.frame_material = _type_frame(_pure_type(block, outputs))
		# An archetype's card is rounded (D-109), picked by its outline as a sign is.
		if card.headed: card.outline = XREBlueprintShapes.rounded_rect(Vector2(card.width, card.height), _corners(block))
		var body: Mesh
		if card.shape != XREBlueprintShapes.Shape.NONE or card.headed: body = XREBlueprintShapes.body(card.outline, body_size.z)
		elif cuboid:
			var box := BoxMesh.new()
			box.size = body_size
			body = box
		else:
			var panel := QuadMesh.new()
			panel.size = Vector2(card.width, card.height)
			body = panel
		card.mesh = XRERig.create_vr_mesh(body, card.normal)
		card.node.add_child(card.mesh)
		if card.bead: _add_bead(card, block, group, outputs)
		elif card.tag: _add_tag(card, block, outputs)
		elif card.shape != XREBlueprintShapes.Shape.NONE: _add_rims(card, block, outputs)
		elif card.headed: _add_rim(card, group != XREBlueprintIcons.Group.PURE)
		else: _add_frame(card, body_size, cuboid)
		if archetype and not card.compact: _add_head(card, block, group, outputs, ((layout[0] as Array)[0] as Dictionary).has("port"))
		elif not card.compact:
			var title := label("%s · %d" % [graph.title_of(block), card.id], 21)
			title.position = Vector3(0, card.height * 0.5 - 0.022, card.face + CARD_THICKNESS * 0.5 + 0.0005)
			card.node.add_child(title)
			# Clear of the plus at the title's right.
			_add_function_marks(card, block, card.height * 0.5 - 0.022, card.face + CARD_THICKNESS * 0.5, 0.045)
		card.plus_point = Vector3(card.width * 0.5 - 0.023, card.height * 0.5 - 0.022, card.face + CARD_THICKNESS * 0.5 + 0.002)
		# Above an operator's small card: inside, they would cover its ports.
		if card.compact: card.plus_point = Vector3(card.width * 0.5 - 0.012, card.height * 0.5 + 0.016, card.face + CARD_THICKNESS * 0.5 + 0.002)
		# An archetype's icon is where the trash was: the trash stands over the card's right corner, as
		# over an operator; an operator's plus goes to its left.
		var trash_point := Vector3(-card.plus_point.x, card.plus_point.y, card.plus_point.z)
		if archetype:
			trash_point = card.plus_point if card.compact else Vector3(card.plus_point.x, card.height * 0.5 + TRASH_RISE, card.plus_point.z)
			if card.compact: card.plus_point.x = -card.plus_point.x
			# Then is on the header's right edge: the plus goes left of it.
			elif ((layout[1] as Array)[0] as Dictionary).has("port"): card.plus_point.x = card.width * 0.5 - 0.05
		card.plus = Node3D.new()
		card.node.add_child(card.plus)
		for point: Vector3 in ([card.plus_point] if _plus_shown else []):
			var face := Node3D.new()
			face.position = point
			card.plus.add_child(face)
			card.plus_faces.append(face)
			for size: Vector3 in [Vector3(0.018, 0.004, 0.002), Vector3(0.004, 0.018, 0.002)]:
				var visual := XRERig.create_vr_mesh(shared_box(size), shared_material(Color.WHITE, true))
				face.add_child(visual)
		card.trash_point = trash_point
		card.trash = Node3D.new()
		card.trash.position = card.trash_point
		card.node.add_child(card.trash)
		card.fixed = block.get("kind") in ["entry", "return"]
		if not card.fixed and _trash_shown:
			var trash := XRERig.create_vr_mesh(_trash_mesh, _archetype_trash if archetype else _trash_material)
			card.trash.add_child(trash)
			# An archetype's trash, larger, shows while its card is in focus ([method _look_card]).
			if archetype: trash.scale = Vector3.ONE * TRASH_SCALE
		if archetype: card.trash.visible = false
		if _copy_shown and not card.fixed:
			# Over the top edge, at the trash's side: on the card it would cover the title.
			# An operator's trash is over the edge already: the copy goes beside it.
			card.copy_point = Vector3(card.trash_point.x + 0.025, card.trash_point.y, card.trash_point.z) if card.compact \
					else Vector3(card.trash_point.x, card.height * 0.5 + 0.016, card.trash_point.z)
			# An archetype's trash stands over the edge itself: the copy goes left of it, and of
			# its heading's switch, and shows with them under the ray (D-113).
			if archetype: card.copy_point = card.trash_point - Vector3(SWAP_SHIFT * (2.0 if can_head(block) and not card.bead else 1.0), 0, 0)
			card.copy = Node3D.new()
			card.copy.position = card.copy_point
			card.node.add_child(card.copy)
			card.copy.add_child(XRERig.create_vr_mesh(_copy_mesh, _copy_material))
			if archetype: card.copy.visible = false
		# A call of the graph's own function opens its body by a button left of
		# the copy, in their row and shown with them; without the copy, in its
		# place (docs/blueprint_functions.md).
		if XREBlueprintUserFunctions.is_call(block):
			var slot := Vector3(card.trash_point.x + 0.025, card.trash_point.y, card.trash_point.z) if card.compact 					else Vector3(card.trash_point.x, card.height * 0.5 + 0.016, card.trash_point.z)
			if archetype: slot = card.trash_point - Vector3(SWAP_SHIFT, 0, 0)
			card.open_point = card.copy_point - Vector3(SWAP_SHIFT, 0, 0) if card.copy != null else slot
			card.open = Node3D.new()
			card.open.name = "Open"
			card.open.position = card.open_point
			card.node.add_child(card.open)
			card.open.add_child(XRERig.create_vr_mesh(_open_mesh, _open_material))
			if archetype: card.open.visible = false
		_add_rows(card, graph, block, inputs, outputs, layout)
		_ring_untyped(card, block)
		_add_pin_buttons(card, block, archetype, inputs, outputs, graph)
		_add_rack(card, block, graph)
		if not chip.is_empty() and _value_mode != XREFeatureSettings.WINDOW: _add_chip(card, block, chip, group)
		if archetype and can_head(block) and not card.bead: _add_swap(card, block)
		if card.bead or card.tag: pass
		elif card.shape != XREBlueprintShapes.Shape.NONE: _add_sign_symbol(card, block, inputs, outputs)
		elif card.compact: _add_symbol(card, block)
		card.labels.assign(card.node.find_children("", "Label3D", true, false))
		var verb := card.node.get_node_or_null(^"Verb") as Label3D
		var member := card.node.get_node_or_null(^"Member") as Label3D
		if verb != null and member != null:
			card.heading = [verb, member]
			card.heading_ends = verb.position.x - text_width(verb.text, 21) * 0.5 + member.position.x + text_width(member.text, 21) * 0.5
		if card.shape != XREBlueprintShapes.Shape.NONE:
			for port: MeshInstance3D in card.ports: card.rim_built.append(port.position)
			for socket: Socket in card.sockets: socket.home = socket.center
		_orient(card)
		_cards.append(card)
	var inline: Array[Wire] = []
	for edge_index: int in graph.edges.size():
		var edge: Dictionary = graph.edges[edge_index]
		var wire := Wire.new()
		wire.edge = edge_index
		wire.from = _find_card(edge["from"])
		wire.to = _find_card(edge["to"])
		wire.from_port = edge["from_port"]
		wire.to_port = edge["to_port"]
		if wire.to == null: continue
		if wire.from == null:
			var source := graph.find_node(edge["from"])
			if is_inline(source) and source["kind"] != "get_variable":
				# From a box's component through its hidden Break (D-105): no link, the variable of the Break's getter.
				wire.variable = split_variable(graph, source)
				wire.component = edge["from_port"]
				inline.append(wire)
			elif is_inline(source):
				wire.variable = str((source["params"] as Dictionary).get("variable", ""))
				wire.getter = source["id"]
				if _linked_inputs.has(Vector2i(wire.to.id, wire.to_port)): wire.link = _link_socket(wire.to, wire.to_port, -1)
				inline.append(wire)
			continue
		_add_wire(wire, type_color(wire.from.output_types[wire.from_port]), edge, wire.from.output_types[wire.from_port])
		_wires.append(wire)
	_build_boxes(graph)
	for wire: Wire in inline:
		if not _boxes.has_box(wire.variable): continue
		# In its variable's color, as a wire from an output is in its source's: the
		# port it goes into may take any value, as an operator's does (D-065).
		var category := XREBlueprintGraph.variable_category(graph.find_variable(wire.variable))
		var color := type_color(category)
		# A component is a number (D-105).
		if wire.component >= 0:
			color = type_color(XREBlueprintGraph.NUMBER)
			category = XREBlueprintGraph.NUMBER
		_add_wire(wire, color, graph.edges[wire.edge], category)
		# Drawn at all, the wire a link hides is faint (D-074).
		if wire.link != null: set_wire_seen(wire, &"link", LINK_SEEN)
		_wires.append(wire)
	# Riser: the pins turn to their wires before the wires are laid; the cards are merged once, at the end.
	_building = true
	_lay_belts()
	_building = false
	_build_parts()
	# New cards show the head what the settings say at once, not when it next moves (D-115).
	_face_cards()
	update_wires()
	select_blocks(_selected)
	_paint_focus()
	_show_link_wires()
	# Detail by distance (D-172, D-173): the new cards take the last head's levels at once, not when it next moves,
	# and the distant mesh drops the old cards' plates. A card that changes level is merged by its change.
	if _detail and _faces_user:
		_update_levels()
		_levels_now = true
	if _detail or _distant != null: _distant_dirty = true
	_apply_levels()
	for card: Card in _cards:
		if card.level == 0: _merge_card(card)
	_flush_tags()


## The port type a pure [param block]'s frame and icon take, -1 for none: its
## first output's, a Break's what it takes apart (D-140), as Make's is what it
## gives.
static func _pure_type(block: Dictionary, outputs: Array) -> int:
	if block.get("kind") == "break":
		var struct: Dictionary = block.get("struct", {})
		return XREBlueprintGraph.port_type(int(struct["type"])) if not struct.is_empty() else XREBlueprintGraph.VALUE
	return int((outputs[0] as Array)[1]) if not outputs.is_empty() else -1


## An archetype's header (D-099) on [param card] of [param block], of
## [param group]: a band in the group's color with the icon on its circle,
## then the title; a pure function has no band, its icon in its result's
## color. A call without an icon shows ƒ, circled with execution.
func _add_head(card: Card, block: Dictionary, group: int, outputs: Array, in_port: bool = false) -> void:
	var front := card.face + CARD_THICKNESS * 0.5
	var row := card.height * 0.5 - HEAD_HEIGHT * 0.5
	var pure := group == XREBlueprintIcons.Group.PURE
	var tint := type_color(_pure_type(block, outputs)) if pure and _pure_type(block, outputs) >= 0 else Color.WHITE
	if not pure:
		# Its top corners as the card's (D-109).
		var corners := _corners(block)
		# Thin and just over the face (D-110): 0.5 mm deep it reached past the
		# labels and icons on it, and the depth test hid them out of focus.
		var band := XREBlueprintShapes.body(XREBlueprintShapes.rounded_rect(Vector2(card.width, HEAD_HEIGHT), Vector4(corners.x, corners.y, 0, 0)), 0.0001)
		var head := XRERig.create_vr_mesh(band, _head_materials[group])
		head.name = "Head"
		head.position = Vector3(0, row, front + 0.0002)
		card.node.add_child(head)
	var icon: Variant = XREBlueprintIcons.icon_of(block, _class_icon)
	var fallback: bool = icon == null and block.get("kind") == "call"
	var size := PURE_ICON_SIZE if pure else ICON_SIZE
	# Clear of In on the header's left edge (D-101).
	var start := -card.width * 0.5 + (0.034 if in_port else 0.012)
	var center := Vector3(start + size * 0.5, row, front)
	# Every icon of a block with execution stands on the header's dark circle: a glyph, an image, ƒ.
	if not pure: _add_icon(card, "Circle", XREBlueprintIcons.circle(ICON_PIXELS), Color.WHITE, size, center + Vector3(0, 0, 0.0005))
	if icon is Texture2D:
		_add_icon(card, "Icon", icon, Color.WHITE, size * IMAGE_SHARE, center + Vector3(0, 0, 0.0007))
	elif icon is StringName:
		var glyph: StringName = icon
		_add_icon(card, "Icon", XREBlueprintIcons.texture(glyph, ICON_PIXELS, not pure), Color.WHITE if glyph in XREBlueprintIcons.COLORED or not pure else tint, size, center + Vector3(0, 0, 0.0007))
	if fallback:
		var sign := label("ƒ", PURE_FALLBACK_SIZE if pure else FALLBACK_SIZE)
		sign.name = "Fallback"
		sign.modulate = tint
		sign.position = center + Vector3(0, 0, 0.0008)
		card.node.add_child(sign)
	var left := start + (size + 0.008 if icon != null or fallback or not pure else 0.0)
	if heading_of(block) == XREFeatureSettings.MEMBER:
		# One line (D-107): the verb, then the member in its colour, as words —
		# "On Ready", "Set Light Energy"; the member's trigger opens its petals.
		var verb := label(verb_of(block), 21)
		verb.name = "Verb"
		verb.position = Vector3(left + text_width(verb.text, 21) * 0.5, row, front + 0.0005)
		card.node.add_child(verb)
		# A Break's or a Make's type or class stays as written: Vector3, not Vector 3.
		var member := member_of(block) if member_of(block).contains(" ") or block.get("kind") in ["break", "make"] else member_of(block).capitalize()
		var after := left + text_width(verb.text + " ", 21)
		var member_label := label(member, 21)
		member_label.name = "Member"
		member_label.modulate = MEMBER_COLOR
		member_label.position = Vector3(after + text_width(member, 21) * 0.5, row, front + 0.0005)
		card.node.add_child(member_label)
		var key := XREBlueprintTokens.member_key(block)
		if not key.is_empty():
			var socket := Socket.new()
			socket.kind = MEMBER
			socket.key = key
			socket.type = XREBlueprintGraph.OBJECT
			socket.center = member_label.position
			socket.size = Vector3(text_width(member, 21) + 0.006, 0.022, 0.004)
			socket.visual = member_label
			socket.base_scale = member_label.scale
			socket.value = member
			card.sockets.append(socket)
		return
	# An Entry says its function's name.
	var text := operation_of(block) if block.get("kind") != "entry" or _function.is_empty() else str(_function.get("name", "Entry"))
	var title := label(text, 21)
	title.name = "Title"
	title.position = Vector3(left + text_width(text, 21) * 0.5, row, front + 0.0005)
	card.node.add_child(title)
	_add_function_marks(card, block, row, front)


## On the header's right, clear of Then — on a classic card's title row,
## [param margin] from its edge —: the hourglass of a call whose body waits,
## the pure switch of a body's Entry, the word pure and its pill
## (docs/blueprint_functions.md).
func _add_function_marks(card: Card, block: Dictionary, row: float, front: float, margin: float = -1.0) -> void:
	var executes := not bool(_function.get("pure", false)) if block.get("kind") == "entry" else not XREBlueprintGraph.is_pure(block)
	var right := card.width * 0.5 - (margin if margin >= 0.0 else 0.034 if executes else 0.012)
	if XREBlueprintUserFunctions.is_call(block) and bool((block["function"] as Dictionary).get("awaits", false)):
		_add_icon(card, "Waits", XREBlueprintIcons.texture(&"waits", ICON_PIXELS, false), WAIT_COLOR, ICON_SIZE * 0.7, Vector3(right - ICON_SIZE * 0.35, row, front + 0.0007))
	if block.get("kind") != "entry" or _function.is_empty(): return
	card.pure_on = bool(_function.get("pure", false))
	card.pure_point = Vector3(right - PURE_SIZE.x * 0.5, row, front + 0.0006)
	card.pure_switch = Node3D.new()
	card.pure_switch.name = "Pure"
	card.pure_switch.position = card.pure_point
	card.node.add_child(card.pure_switch)
	var pill := XRERig.create_vr_mesh(XREBlueprintShapes.body(XREBlueprintShapes.stadium(PURE_SIZE), 0.0006), shared_material(PURE_ON if card.pure_on else PURE_OFF, true))
	pill.name = "Pill"
	card.pure_switch.add_child(pill)
	var knob := XRERig.create_vr_mesh(XREBlueprintShapes.body(XREBlueprintShapes.circle(PURE_SIZE.y * 0.36), 0.0006), shared_material(Color("e9edf5"), true))
	knob.name = "Knob"
	knob.position = Vector3((1.0 if card.pure_on else -1.0) * (PURE_SIZE.x - PURE_SIZE.y) * 0.5, 0, 0.0008)
	card.pure_switch.add_child(knob)
	var word := label("pure", 16)
	word.modulate = Color(1, 1, 1, 0.62)
	word.position = Vector3(-PURE_SIZE.x * 0.5 - 0.004 - text_width("pure", 16) * 0.5, 0, 0.0008)
	card.pure_switch.add_child(word)


## A pin of a body's Entry or Return without a type yet is a grey ring, as the
## mockup's: its port grey with a dark middle (docs/blueprint_functions.md).
func _ring_untyped(card: Card, block: Dictionary) -> void:
	var kind := str(block.get("kind", ""))
	if not kind in ["entry", "return"] or _function.is_empty(): return
	var pins: Array = _function.get("inputs" if kind == "entry" else "outputs", [])
	var offset := 0 if bool(_function.get("pure", false)) else 1
	for index: int in pins.size():
		if XREBlueprintUserFunctions.is_typed(pins[index]): continue
		var port := index + offset + (card.inputs.size() if kind == "entry" else 0)
		if port >= card.ports.size() or card.ports[port] == null: continue
		var mesh := card.ports[port]
		# A real hole in the port itself, so that it grows, hides and moves with the port.
		mesh.mesh = XREBlueprintShapes.ring(XREBlueprintShapes.circle(PORT_RADIUS), 0.0, PORT_RADIUS * 0.4, PORT_DEPTH * 2.0)
		mesh.material_override = shared_material(PIN_MARK_COLOR, true)


## The box of an Entry's pure switch, its word and pill, around [member Card.pure_point].
func _pure_box(card: Card) -> AABB:
	var width := PURE_SIZE.x + text_width("pure", 16) + 0.008
	var center := card.pure_point - Vector3((text_width("pure", 16) + 0.004) * 0.5, 0, 0)
	var size := Vector3(width, 0.024, 0.012) * card.pure_switch.scale.x
	return AABB(center - size * 0.5, size)


## Puts an archetype's rows in their places (D-101): its execution In first,
## in the header, or nothing there; its target next, on the row under the
## header; on the right the first execution output in the header (not
## Branch's True), nothing beside the target. An event's policy leaves the
## rows for a chip in the header: its key is returned, empty for none.
func _head_layout(block: Dictionary, inputs: Array, outputs: Array, layout: Array) -> String:
	var left: Array[Dictionary] = layout[0]
	var right: Array[Dictionary] = layout[1]
	var chip := ""
	for entry: Dictionary in left.duplicate():
		if entry.get("square", "") == "policy":
			left.erase(entry)
			chip = "policy"
	var first: Dictionary = {"blank": true}
	var target: Dictionary = {}
	for entry: Dictionary in left:
		if not entry.has("port"):
			if entry.has("source") or entry.has("variable"): target = entry
			continue
		var spec: Array = inputs[int(entry["port"])]
		if first.has("blank") and int(spec[1]) == XREBlueprintGraph.EXEC: first = entry
		elif spec.size() > 2 and spec[2] == "target": target = entry
	left.erase(first)
	left.erase(target)
	if not target.is_empty(): left.push_front(target)
	first["head"] = true
	left.push_front(first)
	var then: Dictionary = {"blank": true}
	# Branch, Sequence and Switch keep every output a row of its own (D-106, D-138).
	if not block.get("kind") in ["branch", "sequence", "switch"]:
		for entry: Dictionary in right:
			if entry.has("port") and int((outputs[int(entry["port"])] as Array)[1]) == XREBlueprintGraph.EXEC:
				then = entry
				break
	right.erase(then)
	if not target.is_empty(): right.push_front({"blank": true})
	then["head"] = true
	right.push_front(then)
	return chip


## An event's policy as a chip in [param card]'s header (D-106): a narrow
## pill darker than the header of [param group], its policy's icon and word,
## left of Then. Its socket is the policy's: the trigger opens the fan of
## parallel, ignore and restart, as the token did (D-062).
func _add_chip(card: Card, block: Dictionary, key: String, group: int) -> void:
	var value := str((block["params"] as Dictionary).get(key, ""))
	var text := label(value, CHIP_TEXT)
	var size := Vector2(0.012 + CHIP_ICON + 0.004 + text_width(value, CHIP_TEXT) + 0.01, CHIP_HEIGHT)
	var center := Vector3(card.width * 0.5 - 0.03 - size.x * 0.5, card.height * 0.5 - HEAD_HEIGHT * 0.5, card.face + CARD_THICKNESS * 0.5 + 0.0008)
	var chip := Node3D.new()
	chip.name = "Chip"
	chip.position = center
	card.node.add_child(chip)
	var outline := XREBlueprintShapes.stadium(size)
	var shade := XREBlueprintIcons.HEADS[group] * CHIP_SHADE
	chip.add_child(XRERig.create_vr_mesh(XREBlueprintShapes.body(outline, 0.001), XREBlueprintBoxes.under_material(Color(shade, 1.0))))
	chip.add_child(XRERig.create_vr_mesh(XREBlueprintShapes.ring(outline, 0.0, 0.0012, 0.0006), XREBlueprintBoxes.under_material(CHIP_BORDER)))
	var icon := {"parallel": &"parallel", "ignore": &"ignore", "restart": &"loop"}.get(value, &"") as StringName
	var left := -size.x * 0.5 + 0.008
	_add_icon_to(chip, XREBlueprintIcons.texture(icon, ICON_PIXELS, true), Color.WHITE, CHIP_ICON, Vector3(left + CHIP_ICON * 0.5, 0, 0.001))
	text.position = Vector3(left + CHIP_ICON + 0.004 + text_width(value, CHIP_TEXT) * 0.5, 0, 0.0012)
	chip.add_child(text)
	var socket := Socket.new()
	socket.kind = SQUARE
	socket.key = key
	socket.type = XREBlueprintTokens.color_type(value, key)
	socket.center = center
	socket.size = Vector3(size.x, size.y, 0.01)
	socket.visual = chip
	socket.text = text
	socket.value = value
	card.sockets.append(socket)


## A square of [param texture] under [param parent], [param size] across at [param point], tinted [param tint].
func _add_icon_to(parent: Node3D, texture: Texture2D, tint: Color, size: float, point: Vector3) -> void:
	if texture == null: return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var visual := XRERig.create_vr_mesh(quad, shared_material(tint, true, texture))
	visual.position = point
	parent.add_child(visual)


## Branch's True and False tabs on [param card]'s right edge at [param point]
## (D-106): a strip of the tab's colour, faint, and its tick or cross.
## Its left end is round, as the mockup's (D-107), and the mark stands just
## before the output's name [param text].
func _add_tab(card: Card, point: Vector3, index: int, text: String) -> void:
	var color := TAB_COLORS[index]
	var mark := card.width * 0.5 - 0.022 - text_width(text, 18) - 0.011
	# Both tabs as wide as False's needs (D-111): from just before its cross to the edge.
	var width := 0.022 + maxf(text_width("True", 18), text_width("False", 18)) + 0.011 + TAB_LEAD
	var outline := XREBlueprintShapes.rounded_rect(Vector2(width, TAB_HEIGHT), Vector4(TAB_HEIGHT * 0.5, 0, 0, TAB_HEIGHT * 0.5))
	var tab := XRERig.create_vr_mesh(XREBlueprintShapes.body(outline, 0.0005), XREBlueprintBoxes.under_material(XREBlueprintIcons.BODY.lerp(color, TAB_TINT)))
	tab.name = "TabTrue" if index == 0 else "TabFalse"
	tab.position = Vector3(card.width * 0.5 - width * 0.5, point.y, card.face + CARD_THICKNESS * 0.5 + 0.0004)
	card.node.add_child(tab)
	_add_icon_to(card.node, XREBlueprintIcons.texture(&"true" if index == 0 else &"false", ICON_PIXELS, false), color, 0.014, Vector3(mark, point.y, card.face + CARD_THICKNESS * 0.5 + 0.0008))


## The switch of [param card]'s heading (D-101): ⇄ left of its trash, shown
## with it, in the member's colour while the card says its member.
func _add_swap(card: Card, block: Dictionary) -> void:
	card.swap_point = card.trash_point - Vector3(SWAP_SHIFT, 0, 0)
	card.swap = Node3D.new()
	card.swap.position = card.swap_point
	card.node.add_child(card.swap)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * SWAP_SIZE
	card.swap.add_child(XRERig.create_vr_mesh(quad, shared_material(MEMBER_COLOR if heading_of(block) == XREFeatureSettings.MEMBER else Color.WHITE, true,
			XREBlueprintIcons.texture(&"swap", ICON_PIXELS, false))))
	card.swap.visible = false

## A square of [param texture] on [param card], [param size] across at
## [param point], tinted [param tint]: a part of an archetype's icon (D-099).
func _add_icon(card: Card, part: String, texture: Texture2D, tint: Color, size: float, point: Vector3) -> void:
	if texture == null: return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var visual := XRERig.create_vr_mesh(quad, shared_material(tint, true, texture))
	visual.name = part
	visual.position = point
	card.node.add_child(visual)


## An archetype's frame in the color of port type [param type], made once (D-099).
func _type_frame(type: int) -> Material:
	if not _type_frames.has(type): _type_frames[type] = material(type_color(type), true)
	return _type_frames[type]


## Whether [param block] is a bead as an archetype (D-103): Delay, Get Time
## and Random from + System on; from All with icons, every block with an icon
## of its own — not ƒ — and at most three rows a side ([param layout]), not an event.
func _is_bead(block: Dictionary, inputs: Array, layout: Array) -> bool:
	var level := SHRINK_LEVELS.find(_shrink)
	if level < 2: return false
	var function: Dictionary = block.get("function", {})
	var key := "%s.%s" % [function.get("class", ""), function.get("name", "")]
	var system := key in ["XREBlueprintLibrary.delay", "XREBlueprintLibrary.get_time"] or str(function.get("category", "")).ends_with("· random")
	if system: return true
	if level < 3 or block.get("kind") == "signal" or XREBlueprintIcons.icon_of(block, _class_icon) == null: return false
	return (layout[0] as Array).size() <= 3 and (layout[1] as Array).size() <= 3


## Puts a bead's left rows in its arc's order (D-103): its execution In at the
## top, its target next, the rest under them.
func _bead_layout(block: Dictionary, inputs: Array, layout: Array) -> void:
	var left: Array[Dictionary] = layout[0]
	var first: Dictionary = {}
	var target: Dictionary = {}
	for entry: Dictionary in left:
		if entry.has("source") or entry.has("variable"): target = entry
		if not entry.has("port"): continue
		var spec: Array = inputs[int(entry["port"])]
		if first.is_empty() and int(spec[1]) == XREBlueprintGraph.EXEC: first = entry
		elif spec.size() > 2 and spec[2] == "target": target = entry
	for entry: Dictionary in [target, first]:
		if entry.is_empty(): continue
		left.erase(entry)
		left.push_front(entry)


## A tag's face of port type [param type]'s colour, made once (D-106).
func _tag_face(type: int) -> ShaderMaterial:
	if not _tag_faces.has(type): _tag_faces[type] = _face(_card_shader, XREBlueprintIcons.BODY.lerp(type_color(type), TAG_TINT))
	return _tag_faces[type]


## A Get Variable's tag (D-106): its rim in its type's colour, a dot of its
## type's shape and its name, as the mockup's.
func _add_tag(card: Card, block: Dictionary, outputs: Array) -> void:
	var front := card.bounds.end.z + 0.0004
	card.frame = XRERig.create_vr_mesh(XREBlueprintShapes.ring(card.outline, 0.0, RIM, front), card.frame_material)
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)
	var type := int((outputs[0] as Array)[1]) if not outputs.is_empty() else XREBlueprintGraph.VALUE
	var dot := XRERig.create_vr_mesh(XREBlueprintShapes.port_mesh(type if _port_shapes else XREBlueprintGraph.NUMBER, PORT_RADIUS, PORT_DEPTH * 2.0), shared_material(type_color(type), true))
	dot.scale = Vector3.ONE * 0.55
	dot.position = Vector3(-card.width * 0.5 + 0.017, 0, front + 0.0004)
	card.node.add_child(dot)
	var named := str((block["params"] as Dictionary).get("variable", ""))
	var text := label(named if not named.is_empty() else "variable", 21)
	text.name = "Title"
	text.modulate = type_color(type).lerp(Color.WHITE, 0.5)
	text.position = Vector3(-card.width * 0.5 + 0.03 + text_width(text.text, 21) * 0.5, 0, front + 0.0006)
	card.node.add_child(text)


## A bead's rim, its icon inside — white on a function, its result's colour
## on a pure function — and its name under it for the ray (D-103).
func _add_bead(card: Card, block: Dictionary, group: int, outputs: Array) -> void:
	var front := card.bounds.end.z + 0.0004
	card.frame = XRERig.create_vr_mesh(XREBlueprintShapes.ring(card.outline, 0.0, RIM, front), card.frame_material)
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)
	var pure := group == XREBlueprintIcons.Group.PURE
	var tint := type_color(_pure_type(block, outputs)) if pure and _pure_type(block, outputs) >= 0 else Color.WHITE
	var radius := card.width * 0.5
	var icon: Variant = XREBlueprintIcons.icon_of(block, _class_icon)
	var center := Vector3(0, 0, front + 0.0004)
	var function: Dictionary = block.get("function", {})
	var face := &"dial" if str(function.get("name", "")) == "get_time" else &"dice" if str(function.get("category", "")).ends_with("· random") else &""
	if not face.is_empty(): _add_icon(card, "Icon", XREBlueprintIcons.texture(face, ICON_PIXELS * 2, false), Color.WHITE, radius * BEAD_FACE, center)
	elif icon is Texture2D: _add_icon(card, "Icon", icon, Color.WHITE, radius * BEAD_IMAGE, center)
	elif icon is StringName:
		var glyph: StringName = icon
		_add_icon(card, "Icon", XREBlueprintIcons.texture(glyph, ICON_PIXELS, false), Color.WHITE if glyph in XREBlueprintIcons.COLORED else tint, radius * BEAD_ICON, center)
	card.tip = label(operation_of(block), TIP_SIZE)
	card.tip.name = "Tip"
	card.tip.position = Vector3(0, -radius - BEAD_TIP, front + 0.0006)
	card.tip.visible = false
	card.node.add_child(card.tip)



## The shape of [param block]'s sign as an archetype (D-100), or none: an
## operator by its group — arithmetic a circle, from four inputs a column
## (D-136) —, Append a card, a math function by its inputs from
## [constant XREFeatureSettings.NODE_SHRINK] + Math on.
func _sign_shape(block: Dictionary, inputs: Array, outputs: Array) -> XREBlueprintShapes.Shape:
	if XREBlueprintGraph.is_operator(block):
		match XREBlueprintOperators.group_of(XREBlueprintGraph.operator_of(block)):
			XREBlueprintOperators.MATH: return XREBlueprintShapes.Shape.CIRCLE if inputs.size() <= 3 else XREBlueprintShapes.Shape.COLUMN
			XREBlueprintOperators.LOGIC: return XREBlueprintShapes.Shape.PILL
			XREBlueprintOperators.TEXT: return XREBlueprintShapes.Shape.NONE
		return XREBlueprintShapes.Shape.DIAMOND
	# + Math and every level after it (D-100, D-103).
	if SHRINK_LEVELS.find(_shrink) >= 1 and not XREBlueprintShapes.word_of(block, inputs, outputs).is_empty():
		return XREBlueprintShapes.Shape.CIRCLE if inputs.size() <= 2 else XREBlueprintShapes.Shape.OVAL
	return XREBlueprintShapes.Shape.NONE


## The corners of [param block]'s archetype card (D-109): top left, top right,
## bottom right, bottom left; an event's top left larger.
static func _corners(block: Dictionary) -> Vector4:
	return Vector4(HAT if block.get("kind") == "signal" else CORNER, CORNER, CORNER, CORNER)


## A rounded archetype card's frame along its outline (D-109), as the frame a
## selection and the focus paint, over its header; with [param headed] a
## line of it between the header and the body too (D-110).
func _add_rim(card: Card, headed: bool) -> void:
	var front := card.bounds.end.z + 0.0004
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(XREBlueprintShapes.ring(card.outline, 0.0, 0.0012, front), 0, Transform3D.IDENTITY)
	if headed:
		var line := XREBlueprintShapes.rounded_rect(Vector2(card.width - 0.0024, 0.0012), Vector4.ZERO)
		surface.append_from(XREBlueprintShapes.body(line, 0.0001), 0, Transform3D(Basis.IDENTITY, Vector3(0, card.height * 0.5 - HEAD_HEIGHT, front)))
	card.frame = XRERig.create_vr_mesh(surface.commit(), card.frame_material)
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)


## A sign's rim in its result's color, as the frame a selection and the focus
## paint, and a math function's second rim inside it, fainter (D-100).
func _add_rims(card: Card, block: Dictionary, outputs: Array) -> void:
	var front := card.bounds.end.z + 0.0004
	card.frame = XRERig.create_vr_mesh(XREBlueprintShapes.ring(card.outline, 0.0, RIM, front), card.frame_material)
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)
	if XREBlueprintGraph.is_operator(block) or outputs.is_empty(): return
	var color := type_color(int((outputs[0] as Array)[1]))
	var rim := XRERig.create_vr_mesh(XREBlueprintShapes.ring(card.outline, INNER_INSET, INNER_RIM, front), shared_material(Color(color, INNER_SEEN), true))
	rim.name = "Rim"
	card.node.add_child(rim)


## A sign's symbol or name in the middle, in its result's color (D-100); an
## oval's a little right, clear of its three inputs' tokens.
func _add_sign_symbol(card: Card, block: Dictionary, inputs: Array, outputs: Array) -> void:
	var text := XREBlueprintGraph.symbol(block) if XREBlueprintGraph.is_operator(block) else XREBlueprintShapes.word_of(block, inputs, outputs)
	var size := SYMBOL_SIZE if text.length() == 1 else SIGN_WORD_SIZE if text.length() <= 3 else SIGN_LONG_SIZE
	var symbol := label(text, size)
	symbol.modulate = type_color(card.output_types[0]) if not card.output_types.is_empty() else Color.WHITE
	symbol.position = Vector3(0.006 if card.shape == XREBlueprintShapes.Shape.OVAL else 0.0, 0, card.bounds.end.z + 0.0008)
	symbol.name = "Symbol"
	card.node.add_child(symbol)


## The variable whose components the hidden Break [param breaker] gives (D-105):
## that of the inline Get Variable wired into it, empty for none.
static func split_variable(graph: XREBlueprintGraph, breaker: Dictionary) -> String:
	for edge: Dictionary in graph.edges:
		if edge["to"] != breaker["id"]: continue
		var getter := graph.find_node(edge["from"])
		if getter.get("kind") == "get_variable": return str((getter["params"] as Dictionary).get("variable", ""))
	return ""


## Whether the drawer of components of [param variable]'s box is shut (D-108):
## shut unless its editor-only vr_collapsed is false (D-114), open while a
## hidden Break wires its components. A collection's elements show until its
## vr_collapsed is true (D-143): folded, they are their count.
static func drawer_shut(graph: XREBlueprintGraph, variable: Dictionary) -> bool:
	if XREBlueprintCollections.is_collection(XREBlueprintGraph.variable_category(variable)): return variable.get("vr_collapsed") == true
	if not bool(variable.get("vr_collapsed", true)): return false
	var name := str(variable.get("name", ""))
	for block: Dictionary in graph.nodes:
		if is_split_break(block) and split_variable(graph, block) == name: return false
	return true


## How wide an operator's card is (D-065): its ports and the widest token on
## them on the left, room for its symbol, its result's port on the right.
func _operator_width(graph: XREBlueprintGraph, block: Dictionary, inputs: Array) -> float:
	var tokens := XREBlueprintTokens.port_keys(graph, block) if _value_mode == XREFeatureSettings.PUCKS else ([] as Array[String])
	var widest := 0.0
	for spec: Array in inputs:
		var key: String = spec[2] if spec.size() > 2 else ""
		var value: Variant = (block["params"] as Dictionary).get(key)
		if key in tokens and value != null: widest = maxf(widest, XREBlueprintTokens.width(XREBlueprintTokens.shown(value, key, XREBlueprintTokens.expression_of(block, key))))
	return _operator_start(widest) + _symbol_width(block) + SYMBOL_ROOM


## Where the room for an operator's symbol begins, from its card's left edge, past tokens [param widest] wide.
static func _operator_start(widest: float) -> float:
	return SYMBOL_ROOM + (widest + 0.012 if widest > 0.0 else 0.0)


static func _symbol_size(block: Dictionary) -> int:
	return SYMBOL_SIZE if XREBlueprintGraph.symbol(block).length() == 1 else WORD_SIZE


static func _symbol_width(block: Dictionary) -> float:
	return maxf(text_width(XREBlueprintGraph.symbol(block), _symbol_size(block)), 0.02)


## The symbol in the middle of an operator's card, between its tokens and its result.
func _add_symbol(card: Card, block: Dictionary) -> void:
	var widest := 0.0
	for socket: Socket in card.sockets:
		if _value_mode == XREFeatureSettings.PUCKS and socket.kind == TOKEN and socket.visual.get_child_count() > 0: widest = maxf(widest, socket.size.x)
	var start := -card.width * 0.5 + _operator_start(widest)
	var symbol := label(XREBlueprintGraph.symbol(block), _symbol_size(block))
	symbol.position = Vector3((start + card.width * 0.5 - SYMBOL_ROOM) * 0.5, 0, card.face + CARD_THICKNESS * 0.5 + 0.0005)
	symbol.name = "Symbol"
	card.node.add_child(symbol)


## Gives [param wire] its tube in [param color] and the bends that
## [param entry] — its edge, or a link's block — keeps under [member Wire.stored].
func _add_wire(wire: Wire, color: Color, entry: Dictionary, category: int = -1) -> void:
	wire.color = color
	wire.mesh = create_scene_wire(color)
	# Collection wire On (D-143): a collection's wire is two strands, a dark or its values' core in its colour.
	if _collection_wire and XREBlueprintCollections.is_collection(category):
		var core := type_color(category) if XREBlueprintCollections.is_dictionary(category) else Color("0d1017")
		var outer := type_color(XREBlueprintCollections.key_of(category)) if XREBlueprintCollections.is_dictionary(category) else color
		wire.mesh.material_override = strand_material(outer, core)
	wire.normal = wire.mesh.material_override
	# An execution wire is white: thicker alone, it hardly shows under the ray, so it takes the focus's gold (D-132).
	wire.lit = wire_material(XREBlueprintFocus.FRAME if color.s < 0.1 else color, LIT_WIRE_GROW)
	wire.pieces.append(wire.mesh)
	# Riser: an execution wire is the white pipe (docs/graph_3d_riser.md, item 5); its bends are its own, in
	# the canvas's meters (D-192).
	if riser(): wire.mesh.radius = XREBlueprintRiser.PIPE_RADIUS if category == XREBlueprintGraph.EXEC else RISER_WIRE_RADIUS
	wire.bends = _bends_of(entry, wire.stored)
	_fit_pieces(wire)


func _free_wire(wire: Wire) -> void:
	for piece: XREGraphWire in wire.pieces:
		remove_child(piece)
		piece.queue_free()
	for knot: MeshInstance3D in wire.knots:
		remove_child(knot)
		knot.queue_free()


## The key of a link (D-081): of block [param id]'s wire to the scene, or with
## [param variable] of its wire from its Variable socket to the variable's box.
static func link_key(id: int, variable: bool = false) -> int:
	return LINK_KEYS + id * 2 + (1 if variable else 0)


## Adds the wire of block [param id] to its object in the scene (D-081): from
## its Target port, its adapter or its Source, as [XREBlueprints] lays it with
## [method update_scene_wire] and the others. It bends as an edge does, with
## the bends [param block] keeps; [method remove_scene_link] takes it away.
func add_scene_link(block: Dictionary, color: Color) -> Wire:
	_pick_version += 1
	var link := Wire.new()
	link.owner = block["id"]
	link.edge = link_key(link.owner)
	link.stored = XREBlueprintGraph.SCENE_BENDS
	_add_wire(link, color, block)
	_scene_links.append(link)
	return link


func remove_scene_link(link: Wire) -> void:
	_pick_version += 1
	_free_wire(link)
	_scene_links.erase(link)


## Shows or hides [param wire], every tube and knot of it.
func set_wire_shown(wire: Wire, shown: bool) -> void:
	_pick_version += 1
	if wire.mesh.visible == shown: return
	for piece: XREGraphWire in wire.pieces: piece.visible = shown
	for knot: MeshInstance3D in wire.knots: knot.visible = shown


## Draws [param wire] with [param shown]: its normal or its lit material, or another.
func light_wire(wire: Wire, shown: Material) -> void:
	_pick_version += 1
	if wire.mesh.material_override == shown: return
	for piece: XREGraphWire in wire.pieces: piece.material_override = shown
	for knot: MeshInstance3D in wire.knots: knot.material_override = shown


## Makes every tube and knot of [param wire] see-through for [param layer], as
## [method XREBlueprintFade.set_seen] does: a link's (D-074), the focus's (D-072).
func set_wire_seen(wire: Wire, layer: StringName, seen: float) -> void:
	_pick_version += 1
	for piece: XREGraphWire in wire.pieces: XREBlueprintFade.set_layer(piece, layer, seen)
	for knot: MeshInstance3D in wire.knots: XREBlueprintFade.set_layer(knot, layer, seen)


## Puts a scene link [param wire] in focus [param state] as its card is
## ([method focus_state]), its arrowheads darker or lit as its tubes (D-115).
func set_link_focus(wire: Wire, state: int) -> void:
	_pick_version += 1
	if wire.focus == state: return
	wire.focus = state
	_lay_arrows()


## Draws every tube and knot of [param wire] over the rest of the graph, or as before (D-075).
func raise_wire(wire: Wire, enabled: bool) -> void:
	_pick_version += 1
	for piece: XREGraphWire in wire.pieces: XREBlueprintFocus.raise(piece, enabled)
	for knot: MeshInstance3D in wire.knots: XREBlueprintFocus.raise(knot, enabled)


## Gives [param part], a tube or a knot new on [param wire], the look of its
## first tube: its material, whether it is shown, how see-through it is and
## whether it is drawn over everything (D-072, D-074, D-075).
func _match_look(wire: Wire, part: GeometryInstance3D) -> void:
	part.material_override = wire.mesh.material_override
	part.visible = wire.mesh.visible
	var layers: Dictionary = wire.mesh.get_meta(&"seen") if wire.mesh.has_meta(&"seen") else {}
	for layer: StringName in layers: XREBlueprintFade.set_layer(part, layer, float(layers[layer]))
	XREBlueprintFocus.raise(part, wire.mesh.has_meta(&"untop"))


## The bends of [param entry] — an edge, or a link's block — under [param key]
## in the canvas's space (D-081): stored as a block's place is, graph X and Y with VR depth.
func _bends_of(entry: Dictionary, key: String = "vr_bends") -> Array[Vector3]:
	var bends: Array[Vector3] = []
	if riser():
		# Riser's are the canvas's own meters, in the place the wire keeps in that space (D-192).
		var kept: Variant = XREBlueprintGraph.space_place(entry, XREBlueprintGraph.RISER_SPACE).get(XREBlueprintGraph.riser_bends_key(key))
		if kept is PackedVector3Array: bends.assign(kept as PackedVector3Array)
		return bends
	var stored: Variant = entry.get(key)
	if stored is PackedVector3Array:
		for point: Vector3 in stored as PackedVector3Array:
			var at := Vector2(point.x, point.y) - _offset
			bends.append(Vector3(at.x * PIXEL_SIZE, -at.y * PIXEL_SIZE, point.z - _depth))
	return bends


## Gives [param wire] a tube after each bend and a knot at each while bends are
## shown, none while they are off. Only on document changes and when a drag
## adds or takes off a bend, never every frame.
func _fit_pieces(wire: Wire) -> void:
	# A Riser pipe's elbows are its route's, whatever Wire bends says.
	var count := wire.bends.size() if _bends_shown or _routed(wire) else 0
	while wire.knots.size() > count:
		var knot := wire.knots.pop_back() as MeshInstance3D
		remove_child(knot)
		knot.queue_free()
		var piece := wire.pieces.pop_back() as XREGraphWire
		remove_child(piece)
		piece.queue_free()
	while wire.knots.size() < count:
		var piece := create_scene_wire(Color.WHITE)
		piece.radius = wire.mesh.radius
		_match_look(wire, piece)
		wire.pieces.append(piece)
		var knot := XRERig.create_vr_mesh(_knot_mesh, wire.mesh.material_override)
		add_child(knot)
		_match_look(wire, knot)
		wire.knots.append(knot)
	# Knots may stand for other bends now: the rays light theirs again.
	_clear_bend_hover()


## Whether [param block] is an inline Get Variable (D-061): a wire from a
## variable's box straight into a port stands for it while variables are boxes.
## A Break marked inline is one too with Composite values on Split (D-105): its
## wires come from its variable's box's components.
func is_inline(block: Dictionary) -> bool:
	if block.is_empty() or not bool(block.get("vr_inline", false)) or _variable_mode != XREFeatureSettings.BOXES: return false
	if block.get("kind") == "get_variable": return true
	return is_split_break(block) and _composite == XREFeatureSettings.SPLIT


## Whether [param block] is a Break of a box's components (D-105): a call of
## the library's break_vector2, break_vector3 or break_color marked inline.
static func is_split_break(block: Dictionary) -> bool:
	if block.get("kind") != "call" or not bool(block.get("vr_inline", false)): return false
	var function: Dictionary = block.get("function", {})
	return str(function.get("class", "")) == "XREBlueprintLibrary" and str(function.get("name", "")).begins_with("break_")


## The face of [param block]'s card in [constant CARD_PALETTE]: a native
## block's own; a call's by its library category or by its target's class —
## audio players amber, animation players berry — and @GlobalScope's as values.
static func card_group(block: Dictionary) -> int:
	# A new variable's row in the menu has no block (D-078): no kind.
	if block.get("kind") != "call": return CARD_GROUPS.get(str(block.get("kind", "")), 3)
	var function: Dictionary = block["function"]
	if function["scope"] == "global": return 3
	if CATEGORY_GROUPS.has(str(function.get("category", ""))): return CATEGORY_GROUPS[str(function["category"])]
	for target: Variant in function.get("targets", []):
		var cls := str(target)
		if not ClassDB.class_exists(cls): continue
		if ClassDB.is_parent_class(cls, "AnimationMixer"): return 5
		if cls.begins_with("AudioStreamPlayer"): return 4
	return 1


## A stand-in of card [param id] for its copy on the way to its place (D-114):
## the card's node duplicated at the card's scale, without its buttons and
## name tip, centred at its origin; null for no card.
func stand_in(id: int) -> Node3D:
	var card := _find_card(id)
	if card == null: return null
	var copy := card.node.duplicate() as Node3D
	var buttons: Array[Node3D] = [card.plus, card.trash, card.copy, card.open, card.swap, card.tip, card.pin_plus, card.hidden_chip]
	buttons.append_array(card.pin_marks)
	for button: Node3D in buttons:
		if button != null: (copy.get_child(button.get_index()) as Node3D).visible = false
	copy.transform = Transform3D(Basis.from_scale(card.node.global_basis.get_scale()), Vector3.ZERO)
	return copy


## Graph coordinates of a workspace point: the inverse of [method position_from_block] without depth.
func block_position(point: Vector3) -> Vector2:
	return Vector2(point.x, -point.y) / PIXEL_SIZE + _offset


## The VR depth a block at workspace point [param point] keeps: the depth part of
## the inverse of [method position_from_block].
func block_depth(point: Vector3) -> float:
	return point.z + _depth


## Desktop XY and editor-only depth describe the same card; compilation ignores depth.
func position_from_block(block: Dictionary) -> Vector3:
	var point: Vector2 = block["position"] - _offset
	return Vector3(point.x * PIXEL_SIZE, -point.y * PIXEL_SIZE, float(block.get("vr_depth", 0.0)) - _depth)


## Where the box of each of [param graph]'s variables stands, in the canvas's
## space (D-078): where it was put, as a card's place is kept — graph XY in
## [code]vr_position[/code], depth in [code]vr_depth[/code]. A box never put
## anywhere keeps its place in the shelf's row below the cards (D-052). They are
## the file's graph's: while a body is shown, they stay where they were.
func _box_places(graph: XREBlueprintGraph) -> Dictionary[String, Vector3]:
	if riser(): return _riser_box_places(graph)
	var shelf := _shelf(graph)
	var left := shelf.x
	var low := shelf.y
	var row := Vector3(left + XREBlueprintBoxes.BOX_SIZE.x * 0.5, low - XREBlueprintBoxes.BELOW - XREBlueprintBoxes.BOX_SIZE.y * 0.5, 0.0)
	var places: Dictionary[String, Vector3] = {}
	for index: int in graph.variables.size():
		var variable: Dictionary = graph.variables[index]
		var placed: Variant = variable.get("vr_position")
		if placed is Vector2:
			var point: Vector2 = (placed as Vector2) - _box_offset()
			places[str(variable["name"])] = Vector3(point.x * PIXEL_SIZE, -point.y * PIXEL_SIZE, float(variable.get("vr_depth", 0.0)))
		else: places[str(variable["name"])] = row + Vector3.RIGHT * XREBlueprintBoxes.SPACING * index
	return places


## Graph space Riser: where each variable's box stands — its own place in the space, else by the column of the
## first node that reads or sets it: [constant RISER_BOX_ASIDE] from the column's axis, on the side with fewer
## of its sources, a little over that node, higher than a box already there (D-187; the author, 2026-12-04).
## Boxes of variables nothing uses stand in a row under the columns.
func _riser_box_places(graph: XREBlueprintGraph) -> Dictionary[String, Vector3]:
	var users: Dictionary[String, int] = {}
	for edge: Dictionary in graph.edges:
		var source := graph.find_node(edge["from"])
		if is_inline(source) and source["kind"] == "get_variable":
			var name := str((source["params"] as Dictionary).get("variable", ""))
			if not users.has(name): users[name] = int(edge["to"])
	for block: Dictionary in graph.nodes:
		if block.get("kind") != "set_variable": continue
		var name := str((block["params"] as Dictionary).get("variable", ""))
		if not users.has(name): users[name] = int(block["id"])
	var places: Dictionary[String, Vector3] = {}
	var loose: Array[String] = []
	for variable: Dictionary in graph.variables:
		var name := str(variable["name"])
		var own := XREBlueprintGraph.space_place(variable, XREBlueprintGraph.RISER_SPACE)
		if own.get("position") is Vector3: places[name] = own["position"]
		else: loose.append(name)
	var row := 0.0
	for name: String in loose:
		var user := _find_card(users.get(name, -1))
		if user == null or user.riser == null:
			places[name] = Vector3(row, -0.6, 0.0)
			row += XREBlueprintBoxes.SPACING
			continue
		var column := _column_node(graph, user)
		var axis := column.node.position
		var place := Vector3(axis.x + _box_side(graph, column) * RISER_BOX_ASIDE, user.node.position.y + 0.03, axis.z)
		# Over any box already there.
		var taken := places.values()
		taken.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
		for other: Vector3 in taken:
			if Vector2(other.x - place.x, other.z - place.z).length() < XREBlueprintBoxes.SOLID_SIZE.x and absf(other.y - place.y) < RISER_BOX_STEP: place.y = other.y + RISER_BOX_STEP
		places[name] = place
	return places


## The first node with execution [param card]'s data goes to, through the pure nodes between: the one whose
## column it stands by. [param card] itself if it has execution or its data reaches none.
func _column_node(graph: XREBlueprintGraph, card: Card) -> Card:
	var seen: Array[int] = [card.id]
	var pending: Array[Card] = [card]
	while not pending.is_empty():
		var at: Card = pending.pop_front()
		if not at.riser.pure: return at
		for edge: Dictionary in graph.edges:
			if int(edge["from"]) != at.id or seen.has(int(edge["to"])): continue
			seen.append(int(edge["to"]))
			var next := _find_card(int(edge["to"]))
			if next != null and next.riser != null: pending.append(next)
	return card


## The side of [param column]'s axis a variable's box goes to: -1 left, 1 right; the one with fewer of the
## sources that feed the column, left when they are even.
func _box_side(graph: XREBlueprintGraph, column: Card) -> float:
	var balance := 0
	for card: Card in _cards:
		if card.riser == null or not card.riser.pure: continue
		var node := _column_node(graph, card)
		if node == card or Vector2(node.node.position.x - column.node.position.x, node.node.position.z - column.node.position.z).length() > COLUMN_SNAP: continue
		var aside := card.node.position.x - column.node.position.x
		if absf(aside) > COLUMN_SNAP: balance += 1 if aside > 0.0 else -1
	return 1.0 if balance < 0 else -1.0


## The graph XY at the canvas's origin the boxes of the variables stand by: the
## file's graph's, whichever graph is shown.
func _box_offset() -> Vector2:
	return _offset if _function.is_empty() else _root_offset


## Graph coordinates a box at workspace point [param point] keeps in [code]vr_position[/code].
func box_position(point: Vector3) -> Vector2:
	return Vector2(point.x, -point.y) / PIXEL_SIZE + _box_offset()


## The left edge and the bottom of the cards the row of boxes stands
## under: of the file's graph, kept while a function's body is shown, so that the
## row stays where it was (docs/blueprint_functions.md).
func _shelf(graph: XREBlueprintGraph) -> Vector2:
	if not graph.function_signature.is_empty() and _shelf_known: return _shelf_at
	var left := INF
	var low := INF
	for card: Card in _cards:
		left = minf(left, card.node.position.x - card.width * 0.5)
		low = minf(low, card.node.position.y - card.height * 0.5)
	if is_inf(left):
		left = -0.2
		low = 0.0
	if graph.function_signature.is_empty():
		_shelf_at = Vector2(left, low)
		_shelf_known = true
	return Vector2(left, low)


## Moves the existing cards and boxes to the graph's placement, and bends its
## wires as it does (D-081), when only placement changed.
## False means the blocks differ and [method rebuild] is needed.
func sync_placement(graph: XREBlueprintGraph) -> bool:
	_pick_version += 1
	if graph.structure_key() != _structure: return false
	var blocks: Array[Dictionary] = []
	for block: Dictionary in graph.nodes:
		if not is_inline(block): blocks.append(block)
	if blocks.size() != _cards.size(): return false
	for index: int in _cards.size():
		if _cards[index].id != blocks[index]["id"]: return false
	if riser(): _lay_riser(graph)
	var stretched: Array[Card] = []
	for index: int in _cards.size():
		var card := _cards[index]
		if card.riser != null:
			card.base = riser_position(blocks[index])
			card.block_yaw = riser_yaw(blocks[index])
			card.yaw = card.block_yaw
			card.block_tilt = riser_tilt(blocks[index])
			card.tilt = card.block_tilt
			_refresh_pins(card, blocks[index])
			# A node's size, kept or taken back (D-188, D-189), without making it again.
			if card.riser.stretches: card.riser.kept_stretch = minf(XREBlueprintRiser.stretch_of(blocks[index]), XREBlueprintRiser.TALLEST - card.riser.standard)
			if card.riser.widens: card.riser.kept_widen = XREBlueprintRiser.widen_of(blocks[index], card.riser.standard_width)
			if _keeps_size(card): continue
			XREBlueprintRiser.stretch_to(card, card.riser, card.riser.kept_stretch, card.riser.kept_widen)
			stretched.append(card)
			continue
		card.base = position_from_block(blocks[index])
		card.block_yaw = yaw_of(blocks[index])
		card.yaw = card.block_yaw
	# A turned card may join or leave a part (D-115).
	_build_parts()
	_face_cards()
	if _boxes.visible: _boxes.place(_box_places(graph))
	for wire: Wire in _wires: _reload_bends(graph, wire)
	for link: Wire in _variable_links: _reload_bends(graph, link)
	for link: Wire in _scene_links: _reload_bends(graph, link)
	_lay_belts()
	for card: Card in _cards: _face_riser(card)
	for card: Card in stretched:
		if _loose.has(card.id): _loose[card.id] = false
		_merge_card(card)
		XREBlueprintFocus.lay_cover(card.node)
	update_wires()
	return true


## Whether [param card]'s Riser node stands as tall, as wide and as deep as its block keeps it; true of one
## that doesn't stretch.
static func _keeps_size(card: Card) -> bool:
	var parts := card.riser
	if not (parts.stretches or parts.widens): return true
	return is_equal_approx(parts.stretch, parts.kept_stretch) and parts.widen.is_equal_approx(parts.kept_widen)


## Gives [param wire] the bends [param graph] keeps for it, on its edge or its link's block.
func _reload_bends(graph: XREBlueprintGraph, wire: Wire) -> void:
	if _routed(wire): return
	var entry: Dictionary = graph.find_node(wire.owner) if wire.owner >= 0 else (graph.edges[wire.edge] if wire.edge < graph.edges.size() else {})
	wire.bends = _bends_of(entry, wire.stored)
	_fit_pieces(wire)


## Commits one spatial move to the shared graph history after previewing its geometry.
func commit_move(document: XREBlueprintDocument, id: int) -> bool:
	_pick_version += 1
	var card := _find_card(id)
	if card == null: return false
	if card.riser != null: return _commit_riser(document, [id] as Array[int])
	card.held_face = INF
	var state := document.graph.snapshot()
	# Its place in the graph, its part's turn undone; its yaw as its own (D-115).
	var point := _unshown(card, card.node.position)
	for block: Dictionary in state["nodes"]:
		if block["id"] == id:
			block["position"] = Vector2(point.x, -point.y) / PIXEL_SIZE + _offset
			block["vr_depth"] = block_depth(point)
			if is_zero_approx(card.yaw): block.erase("vr_rotation")
			else: block["vr_rotation"] = Vector3(0, card.yaw, 0)
	return document.perform(document.commit.bind("Move Blocks", state), &"vr_graph")


## Commits the places of the cards of [param ids], moved together (D-122), as
## one step of the graph's history, as [method commit_move] one card's.
func commit_moves(document: XREBlueprintDocument, ids: Array[int]) -> bool:
	_pick_version += 1
	if riser(): return _commit_riser(document, ids)
	var state := document.graph.snapshot()
	for block: Dictionary in state["nodes"]:
		var card := _find_card(int(block["id"])) if ids.has(block["id"]) else null
		if card == null: continue
		block["position"] = Vector2(card.node.position.x, -card.node.position.y) / PIXEL_SIZE + _offset
		block["vr_depth"] = block_depth(card.node.position)
		block.erase("vr_rotation")
	return document.perform(document.commit.bind("Move Blocks", state), &"vr_graph")


## Moves the cards of [param ids] from [param starts] by [param shift], in
## the canvas's space, along with a card being held (D-122): live geometry
## only, as [method preview_move], the wires bent once for all of them.
func preview_group(ids: Array[int], starts: Array[Vector3], shift: Vector3) -> void:
	_pick_version += 1
	for index: int in ids.size():
		var card := _find_card(ids[index])
		if card == null: continue
		card.held_frame = Engine.get_process_frames()
		card.node.position = starts[index] + shift
		_orient(card)
	_lay_held(ids)
	if riser(): _update_held_wires()
	else: update_wires()


## Live geometry only; a preview never modifies the resource or undo history.
func preview_move(id: int, point: Vector3) -> void:
	_pick_version += 1
	var card := _find_card(id)
	if card == null: return
	card.held_frame = Engine.get_process_frames()
	card.node.position = point
	_orient(card)
	if card.riser != null:
		_lay_held_one(id)
		_update_held_wires()
	else: update_wires()


## Previews position and orientation without touching the graph resource; a
## turn of a held card's yaw goes back to its block's (D-115).
func preview_transform(id: int, pose: Transform3D) -> void:
	_pick_version += 1
	var card := _find_card(id)
	if card == null: return
	card.held_frame = Engine.get_process_frames()
	card.yaw = card.block_yaw
	card.tilt = card.block_tilt
	card.held_face = INF
	card.node.transform = pose
	_orient(card)
	if card.riser != null:
		if _stretching == id: end_stretch()
		var resized := not _keeps_size(card)
		if resized:
			XREBlueprintRiser.stretch_to(card, card.riser, card.riser.kept_stretch, card.riser.kept_widen)
			if _loose.has(id): _loose[id] = false
		_lay_held_one(id)
		_face_riser(card)
		# Only as it takes a size back: this runs every frame of a hold.
		if resized: XREBlueprintFocus.lay_cover(card.node)
		_update_held_wires()
		return
	update_wires()


## Commits the place of the box of [param variable] (D-078), previewed by
## [method preview_box_move], to the graph's history, as [method commit_move] a card's.
func commit_box_move(document: XREBlueprintDocument, variable: String) -> bool:
	_pick_version += 1
	if not _boxes.has_box(variable): return false
	var point := _boxes.box_point(variable)
	var state := document.graph.snapshot()
	for entry: Dictionary in state["variables"]:
		if entry["name"] != variable: continue
		# Riser: the box's own place there, not its place by the cards.
		if riser():
			XREBlueprintGraph.set_space_value(entry, XREBlueprintGraph.RISER_SPACE, "position", point)
			continue
		entry["vr_position"] = Vector2(point.x, -point.y) / PIXEL_SIZE + _box_offset()
		entry["vr_depth"] = point.z
	return document.perform(document.commit.bind("Move Variable", state), &"vr_graph")


## Node inspect: shows the box of [param variable] the part [param amount] (0 to 1) of the way from its place
## to [param center] (global), turned that part of [param turn] from its own orientation; with 0 it stands at
## its place again. Nothing is kept.
func preview_box_inspect(variable: String, center: Vector3, turn: Basis, amount: float) -> void:
	_pick_version += 1
	_boxes.inspect_box(variable, center, turn, amount)
	update_wires()


## Shows the box of [param variable] at [param point] (the canvas's space) without editing the graph (D-078).
func preview_box_move(variable: String, point: Vector3) -> void:
	_pick_version += 1
	_boxes.move_box(variable, point)
	update_wires()


## Keeps a captured point of the box of [param variable] on the rod (D-078):
## [param contact] (global) is where [param local_contact], a point of the
## box, goes, in the graph's orientation; the box turns to the head about its center (D-090).
func preview_box_grab(variable: String, contact: Vector3, local_contact: Vector3) -> void:
	_pick_version += 1
	preview_box_move(variable, to_local(contact) - local_contact)


## Makes the cards, wires and boxes that cover an input in use, seen from
## [param eye], see-through, and gives the others back their look (D-066):
## the inputs are the first [param count] spheres of [param targets]
## ([XREBlueprintFade]). Only a card that changes is touched.
func fade_covering(eye: Vector3, targets: PackedVector4Array, count: int) -> void:
	var arrows_change := false
	for card: Card in _cards:
		var faded := count > 0 and card.node.visible and XREBlueprintFade.covers(eye, targets, count, card.node.global_transform * card.bounds)
		if faded == card.faded: continue
		card.faded = faded
		_pick_version += 1
		XREBlueprintFade.set_faded(card.node, faded)
		_merge_card(card)
	for wire: Wire in _wires:
		# A bent wire (D-081) covers the input if one of its tubes does.
		var faded := false
		if count > 0 and wire.mesh.visible:
			for piece: XREGraphWire in wire.pieces:
				if XREBlueprintFade.covers(eye, targets, count, piece.global_transform * piece.get_aabb()):
					faded = true
					break
		if faded == wire.faded: continue
		wire.faded = faded
		set_wire_seen(wire, &"cover", XREBlueprintFade.SEEN if faded else 1.0)
		arrows_change = true
	if arrows_change: _lay_arrows()
	_boxes.fade_covering(eye, targets, count)


## Whether the card of block [param id] is see-through, covering an input (D-066).
func is_faded(id: int) -> bool:
	var card := _find_card(id)
	return card != null and card.faded


## Turns the nodes that face the head towards it without moving their centers or
## editing the graph, and the variables' boxes with them (D-090); turns the graph
## or its parts as Graph turn says, mirrors cards as Card mirror says, and turns
## round or flips the pins of the cards that don't face the head as Node back and
## Pins say (D-115), [param delta] seconds after the last call (0: at once).
## With [param again], a call of this frame with no [param delta] turned the parts
## already: this one only runs the clock and lays the arrows (D-158).
## The head is kept for a switch of the settings.
func face_user(head: Vector3, delta: float = 0.0, again: bool = false) -> void:
	_arrow_clock += delta
	var turned := not again and _turn_parts(head, delta)
	var frame := Engine.get_process_frames()
	if not turned and _faces_user and head.distance_squared_to(_head_position) < HEAD_STEP * HEAD_STEP and global_transform.is_equal_approx(_view_transform):
		# Every other frame: the arrows run at half the display rate, which the eye does not tell, for half the cost.
		# Only the frame's call that runs their clock, unless the frame's first laid them with the wires.
		if delta > 0.0 and _runs_arrows() and frame % 2 == 0 and not (again and _viewed_frame == frame): _lay_arrows()
		return
	_pick_version += 1
	_viewed_frame = frame
	_faces_user = true
	_head_position = head
	_view_transform = global_transform
	_boxes.face(head, _facing != XREFeatureSettings.OFF)
	_face_cards()
	update_wires()
	_update_levels()


## Decides what each card shows the last head and turns it so (D-115): its part
## mirrored or not, turned round, its pins on its back, its sign's ports on the rim.
func _face_cards() -> void:
	# Riser nodes turn to nothing: they stand at their own yaw (docs/graph_3d_riser.md).
	if riser():
		for card: Card in _cards: _orient(card)
		return
	for part: Part in _parts: _mirror_part(part)
	if _card_mirror and _turn_mode == XREFeatureSettings.FIXED: _sum_flows()
	var local_head := to_local(_head_position)
	for card: Card in _cards:
		if _faces_user: _decide_sides(card, local_head)
		_orient(card)
	if _rim_ports and _faces_user: _lay_rims()


## Nodes that face the head face its last position square on, tilting up or down
## to it too, their rows level (D-061, after D-034 turned them around the vertical
## only); the others stand at their yaw in their part, turned with it, and turned
## round while they show their face from behind (D-115). A mirrored card's x is scaled by -1.
func _orient(card: Card) -> void:
	# A Riser node: its yaw, then its own turn (Node turn Free).
	if card.riser != null:
		card.node.basis = Basis(Vector3.UP, card.yaw) * card.tilt
		return
	var mirror := Basis.from_scale(Vector3(-1, 1, 1)) if card.mirrored else Basis.IDENTITY
	if not _faces(card): card.node.basis = Basis(Vector3.UP, card.yaw + _part_turn(card) + (PI if card.turned_round else 0.0)) * mirror
	elif _faces_user: card.node.global_basis = XREBlueprintPetals.face(card.node.global_position, _head_position, Vector3.UP) * mirror


## The turn of [param card]'s part about its centre: 0 while the whole graph turns, which turns the canvas itself (D-115).
func _part_turn(card: Card) -> float:
	return _parts[card.part].turn if _by_parts and card.part < _parts.size() else 0.0


## Where [param point], a place in the graph, is shown for [param card]: turned with its part about the part's centre (D-115).
func _shown(card: Card, point: Vector3) -> Vector3:
	if not _by_parts or card.part >= _parts.size(): return point
	var part := _parts[card.part]
	return part.pivot + Basis(Vector3.UP, part.turn) * (point - part.pivot)


## The place in the graph [param point], shown for [param card], stands for: [method _shown] undone.
func _unshown(card: Card, point: Vector3) -> Vector3:
	if not _by_parts or card.part >= _parts.size(): return point
	var part := _parts[card.part]
	return part.pivot + Basis(Vector3.UP, -part.turn) * (point - part.pivot)


## Puts [param card] where its part's turn shows its place in the graph.
func _place(card: Card) -> void:
	card.node.position = _shown(card, card.base)


## A block's yaw in its graph about the vertical (D-115): its [code]vr_rotation.y[/code], in radians.
static func yaw_of(block: Dictionary) -> float:
	var rotation: Variant = block.get("vr_rotation")
	return wrapf((rotation as Vector3).y, -PI, PI) if rotation is Vector3 else 0.0


## Splits the cards into parts (D-115): all of them while the graph turns as a
## whole, else cards of one yaw wired together, each about the centre of its
## cards. A part with the cards of one before keeps its turn.
func _build_parts() -> void:
	var previous := _parts
	_parts = []
	if not _by_parts:
		var whole := Part.new()
		whole.cards = _cards.duplicate()
		whole.key = PackedInt32Array([-1])
		_parts.append(whole)
	else:
		var lead: Array[int] = []
		var index_of: Dictionary[int, int] = {}
		for index: int in _cards.size():
			lead.append(index)
			index_of[_cards[index].id] = index
		for wire: Wire in _wires:
			if wire.from == null or wire.to == null or not is_zero_approx(angle_difference(wire.from.block_yaw, wire.to.block_yaw)): continue
			lead[_root(lead, index_of[wire.from.id])] = _root(lead, index_of[wire.to.id])
		var by_root: Dictionary[int, Part] = {}
		for index: int in _cards.size():
			var root := _root(lead, index)
			if not by_root.has(root):
				var part := Part.new()
				part.yaw = _cards[index].block_yaw
				by_root[root] = part
				_parts.append(part)
			by_root[root].cards.append(_cards[index])
	for part: Part in _parts:
		if part.cards.is_empty(): continue
		var bounds := AABB(part.cards[0].base, Vector3.ZERO)
		var ids := PackedInt32Array()
		for card: Card in part.cards:
			bounds = bounds.expand(card.base)
			ids.append(card.id)
		ids.sort()
		if _by_parts: part.key = ids
		part.pivot = bounds.get_center()
	for index: int in _parts.size():
		var part := _parts[index]
		for card: Card in part.cards: card.part = index
		for old: Part in previous:
			if old.key != part.key: continue
			part.turn = old.turn
			part.target = old.target
			part.mirrored = old.mirrored
	if not _by_parts: _turn_whole()
	else: transform = Transform3D.IDENTITY
	for card: Card in _cards: _place(card)


static func _root(lead: Array[int], index: int) -> int:
	while lead[index] != index: index = lead[index]
	return index


## Where [param head] (global) is seen from [param part] (D-115): its angle about
## the vertical from the part's front before its turn, -PI to PI.
func _bearing(part: Part, head: Vector3) -> float:
	var offset := to_local(head) - part.pivot
	# The whole graph turns the canvas itself: undo that turn.
	if not _by_parts: offset = Basis(Vector3.UP, part.turn) * offset
	return angle_difference(part.yaw, atan2(offset.x, offset.z))


## Turns the parts towards their targets as Graph turn sets them for [param head]
## (D-115), [param delta] seconds on (0: at once); nothing while something is held.
## True if a part turned.
func _turn_parts(head: Vector3, delta: float) -> bool:
	# Graph turn acts on cards; a Riser graph has no front to turn.
	if _turn_frozen or _parts.is_empty() or riser(): return false
	var changed := false
	for part: Part in _parts:
		if _turn_mode != XREFeatureSettings.AIM: part.target = _turn_target(part, _bearing(part, head))
		var gap := angle_difference(part.turn, part.target)
		if is_zero_approx(gap): continue
		part.turn = part.target if delta <= 0.0 or absf(gap) < 0.001 else wrapf(part.turn + gap * minf(1.0, delta * TURN_RATE), -PI, PI)
		changed = true
	if not changed: return false
	if _by_parts:
		for card: Card in _cards: _place(card)
	else: _turn_whole()
	return true


## Turns the canvas with the whole graph's part about the centre of its cards (D-115).
func _turn_whole() -> void:
	var part := _parts[0]
	var turn := Basis(Vector3.UP, part.turn)
	transform = Transform3D(turn, part.pivot - turn * part.pivot)


## The turn [param part] goes to with the head at [param bearing] from its front
## (D-115): none while Fixed; round past 95°, back under 85°, while Flip; the
## nearest of four fronts once the head is past 50° from the current, while Steps.
func _turn_target(part: Part, bearing: float) -> float:
	match _turn_mode:
		XREFeatureSettings.FLIP:
			var limit := PI * 0.5 - MARGIN if absf(part.target) > PI * 0.5 else PI * 0.5 + MARGIN
			return PI if absf(bearing) > limit else 0.0
		XREFeatureSettings.STEPS:
			if absf(angle_difference(part.target, bearing)) <= PI * 0.25 + MARGIN: return part.target
			return wrapf(snappedf(bearing, PI * 0.5), -PI, PI)
	return 0.0


## Turns the part of card [param id] to the last head once (Graph turn On aim,
## D-115), as a ray comes onto it; nothing while something is held.
func aim_at(id: int) -> void:
	_pick_version += 1
	var card := _find_card(id)
	if card == null or _turn_mode != XREFeatureSettings.AIM or _turn_frozen or card.part >= _parts.size(): return
	var part := _parts[card.part]
	part.target = _bearing(part, _head_position)


## The turn of the part of card [param id] now, in radians (D-115).
func get_part_turn(id: int) -> float:
	var card := _find_card(id)
	return _parts[card.part].turn if card != null and card.part < _parts.size() else 0.0


## Whether [param part]'s cards that face the head are mirrored (Card mirror, D-115):
## past 95° from the part's front, back under 85°, while the graph doesn't turn.
func _mirror_part(part: Part) -> void:
	if not _card_mirror or _turn_mode != XREFeatureSettings.FIXED:
		part.mirrored = false
		return
	var bearing := absf(_bearing(part, _head_position))
	if bearing > PI * 0.5 + MARGIN: part.mirrored = true
	elif bearing < PI * 0.5 - MARGIN: part.mirrored = false


## Sums each card's [member Card.flow] (D-132): from the far end of each of its
## inputs' wires, from it to the far end of each of its outputs' — a wire's
## nearest bend where it bends, a variable's box for a wire from one.
func _sum_flows() -> void:
	for card: Card in _cards:
		card.flow = Vector3.ZERO
		card.wired = false
	for wire: Wire in _wires:
		if wire.to == null: continue
		var bends := wire.knots.size()
		var start: Vector3 = wire.bends[bends - 1] if bends > 0 else wire.from.node.position if wire.from != null else _boxes.box_point(wire.variable)
		wire.to.flow += _level(wire.to.node.position - start)
		wire.to.wired = true
		if wire.from != null:
			wire.from.flow += _level((wire.bends[0] if bends > 0 else wire.to.node.position) - wire.from.node.position)
			wire.from.wired = true


## [param offset] along the floor, of length 1; zero if it is upright.
static func _level(offset: Vector3) -> Vector3:
	offset.y = 0.0
	return offset.normalized() if not offset.is_zero_approx() else Vector3.ZERO


## Whether [param card], turned to [param local_head], lays out as a mirror's
## (Card mirror, D-132): its wires run to the head's left, past 95° from its
## right, until back under 85°; a card whose wires don't run across the view
## goes with its part ([method _mirror_part], D-115). A card without a wire,
## a new one, reads in order: nothing tells which way it runs (D-142).
func _flow_mirrored(card: Card, local_head: Vector3) -> bool:
	# A function's body reads as it is laid out, from the side or from behind too: its Entry and Return run along the view there.
	if not _function.is_empty(): return false
	if card.part >= _parts.size() or not _card_mirror or _turn_mode != XREFeatureSettings.FIXED or not card.wired: return false
	var right := Vector3.UP.cross(_level(local_head - card.node.position))
	var flow := Vector3(card.flow.x, 0.0, card.flow.z)
	if right.is_zero_approx() or flow.length() < MIN_FLOW: return _parts[card.part].mirrored
	var angle := right.angle_to(flow)
	if angle > PI * 0.5 + MARGIN: return true
	if angle < PI * 0.5 - MARGIN: return false
	return card.mirrored


## What [param card] shows the head at [param local_head] (the canvas's space,
## D-115): a card that faces the head is mirrored as its wires run
## ([method _flow_mirrored], D-132), a sign on the
## rim never; one that doesn't face it is turned round to show its face as a
## mirror's (Node back Labelled), or has its pins on its back (Pins Both faces),
## while the head is past 95° behind it, until it is back under 85°.
func _decide_sides(card: Card, local_head: Vector3) -> void:
	var mirrored := false
	var pins_back := false
	if _faces(card):
		mirrored = _flow_mirrored(card, local_head) and not (_rim_ports and card.shape != XREBlueprintShapes.Shape.NONE)
		card.turned_round = false
	else:
		var front := Basis(Vector3.UP, card.yaw + _part_turn(card)) * Vector3.BACK
		var offset := local_head - card.node.position
		offset.y = 0.0
		var angle := front.angle_to(offset) if not offset.is_zero_approx() else 0.0
		var was := card.turned_round or card.pins_back
		var behind := angle > PI * 0.5 + MARGIN or (was and angle > PI * 0.5 - MARGIN)
		card.turned_round = behind and _labelled_back
		mirrored = card.turned_round
		pins_back = behind and not _labelled_back and _pins == XREFeatureSettings.BOTH_FACES
	if mirrored != card.mirrored: _set_mirrored(card, mirrored)
	if pins_back != card.pins_back: _flip_pins(card)


## Lays [param card] out as a mirror's, or back (D-115): its node mirrors in
## [method _orient]; its labels mirror back to read, their left and right swapped.
func _set_mirrored(card: Card, mirrored: bool) -> void:
	card.mirrored = mirrored
	card.reach_known = false
	for text: Label3D in card.labels:
		text.scale.x = -text.scale.x
		if text.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT: text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		elif text.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Each word reads by itself; swapped back about the heading's middle, they read in order.
	for word: Label3D in card.heading: word.position.x = card.heading_ends - word.position.x
	for socket: Socket in card.sockets:
		if socket.visual is Label3D: socket.base_scale.x = -socket.base_scale.x
		if not card.heading.is_empty() and socket.visual == card.heading[1]: socket.center = socket.visual.position


## Moves [param card]'s ports to its other face (Pins Both faces, D-115).
func _flip_pins(card: Card) -> void:
	card.pins_back = not card.pins_back
	card.reach_known = false
	for port: MeshInstance3D in card.ports: port.position.z = -port.position.z
	_merge_card(card)
	for index: int in card.inputs.size():
		var point := card.inputs[index]
		card.inputs[index] = Vector3(point.x, point.y, -point.z)
	for index: int in card.outputs.size():
		var point := card.outputs[index]
		card.outputs[index] = Vector3(point.x, point.y, -point.z)


## Keeps a captured point on the rod. A card that faces the head keeps facing it;
## one that doesn't keeps its orientation, which the hand's [param twist] about
## the vertical since the grab, in radians, turns in steps of 15° (D-115).
func preview_grab(id: int, contact: Vector3, local_contact: Vector3, head: Vector3, twist: float = 0.0) -> void:
	_pick_version += 1
	var card := _find_card(id)
	if card == null: return
	card.held_frame = Engine.get_process_frames()
	if card.riser != null:
		# A Riser node keeps its orientation in the hand (docs/graph_3d_riser.md, item 6).
		_orient(card)
		card.node.global_position = contact - card.node.global_basis * local_contact
		_lay_held_one(id)
		_update_held_wires()
		return
	if not _faces(card):
		# It turns to the head about the vertical, in steps of 15° with a margin, so
		# that it doesn't flick between two while carried; the twist steps it further.
		var local_head := to_local(head)
		var exact := _yaw_to(local_head, to_local(contact)) - _part_turn(card)
		if is_inf(card.held_face) or absf(angle_difference(card.held_face, exact)) > YAW_STEP * 0.5 + MARGIN * 0.5:
			card.held_face = snappedf(exact, YAW_STEP)
		card.yaw = wrapf(card.held_face + snappedf(twist, YAW_STEP), -PI, PI)
		_decide_sides(card, local_head)
		_orient(card)
		card.node.global_position = contact - card.node.global_basis * local_contact
		update_wires()
		return
	var mirror := Basis.from_scale(Vector3(-1, 1, 1)) if card.mirrored else Basis.IDENTITY
	var across := -local_contact.x if card.mirrored else local_contact.x
	var orientation := XREBlueprintPetals.face(contact, head, Vector3.UP)
	var span := head - contact
	span.y = 0.0
	# Solve yaw around the captured point, rather than rotating around the center
	# afterwards and moving that point away from the controller's straight ray.
	if span.length() > absf(across) + 0.001:
		# Around the vertical, so that the rows stay level on a card tilted to the head.
		orientation = Basis(Vector3.UP, asin(across / span.length())) * orientation
	orientation *= mirror
	card.node.global_transform = Transform3D(orientation, contact - orientation * local_contact)
	update_wires()


## The yaw about the vertical, in the canvas's space, that turns a card at
## [param point] to [param local_head] (D-115).
static func _yaw_to(local_head: Vector3, point: Vector3) -> float:
	var toward := local_head - point
	return atan2(toward.x, toward.z) if not Vector2(toward.x, toward.z).is_zero_approx() else 0.0


## Gives [param block], new at [param point] in the canvas's space, a
## [code]vr_rotation[/code] that turns its card to the last head, in steps of
## 15°, where cards don't all face the head (D-115): as a held card turns.
func turn_to_head(block: Dictionary, point: Vector3) -> void:
	_pick_version += 1
	if _facing == XREFeatureSettings.ON or not _faces_user: return
	var yaw := wrapf(snappedf(_yaw_to(to_local(_head_position), point), YAW_STEP), -PI, PI)
	if is_zero_approx(yaw): block.erase("vr_rotation")
	else: block["vr_rotation"] = Vector3(0, yaw, 0)


## The yaw a new card at [param point] takes, as [method turn_to_head] gives it: 0 where cards all face the head.
func head_yaw(point: Vector3) -> float:
	if _facing == XREFeatureSettings.ON or not _faces_user: return 0.0
	return wrapf(snappedf(_yaw_to(to_local(_head_position), point), YAW_STEP), -PI, PI)


## Whether the graph's x runs to the viewer's left at [param point], seen from the last head.
func runs_leftward(point: Vector3) -> bool:
	if not _faces_user: return false
	return Vector3.UP.cross(_level(to_local(_head_position) - point)).x < 0.0


## Current card pose in workspace coordinates, including a grip preview.
func get_block_transform(id: int) -> Transform3D:
	var card := _find_card(id)
	return card.node.transform if card != null else Transform3D.IDENTITY


## Whether the canvas shows a card for block [param id].
func has_block(id: int) -> bool:
	return _find_card(id) != null


## Width and height of block [param id]'s card, in meters; zero without it.
func get_block_size(id: int) -> Vector2:
	var card := _find_card(id)
	return Vector2(card.width, card.height) if card != null else Vector2.ZERO


## Current preview position of a card in workspace coordinates.
func get_block_position(id: int) -> Vector3:
	var card := _find_card(id)
	return card.node.position if card != null else Vector3.ZERO


## Highlights a card without changing the scene selection; -1 highlights none.
func select_block(id: int) -> void:
	_pick_version += 1
	var ids: Array[int] = []
	if id >= 0: ids.append(id)
	select_blocks(ids)


## The blocks whose cards have their middle in [param rect], on the canvas's
## plane in its space (D-125), in the order of the cards.
func blocks_in_rect(rect: Rect2) -> Array[int]:
	var ids: Array[int] = []
	for card: Card in _cards:
		if rect.has_point(Vector2(card.node.position.x, card.node.position.y)): ids.append(card.id)
	return ids


## Highlights the cards of [param ids], several at once (D-122).
func select_blocks(ids: Array[int]) -> void:
	_pick_version += 1
	_selected = ids.duplicate()
	for card: Card in _cards: _paint_frame(card)
	# A card selected or let go of out of focus is darkened or not (D-122), and a
	# selection keeps the rest darker with nothing in focus (D-129).
	if _focus_mode != XREFeatureSettings.OFF or _defocus_mode != XREFeatureSettings.OFF: _paint_focus()


## A selected card's frame is white, one in focus is [constant XREBlueprintFocus.FRAME]
## with Focus on (D-072), darker out of focus with Defocus on Dim; one that
## keeps a variable from being deleted flashes [constant FLASH_FRAME] (D-079).
func _paint_frame(card: Card) -> void:
	var outlined := card.look.x == XREBlueprintFocus.LIT or (card.look.y & OUTLINED) != 0
	var base := _flash_frame if card.flash else _selected_material if _selected.has(card.id) else _focus_frame if outlined else card.frame_material
	# A flash isn't darkened out of focus: it is there to be seen.
	var paint := card.look.x if card.look.x == XREBlueprintFocus.TOP or (card.look.x == XREBlueprintFocus.DARK and not card.flash) else XREBlueprintFocus.PLAIN
	# A node with volume keeps its depth test over everything (D-191).
	if paint == XREBlueprintFocus.TOP and card.riser != null: paint = XREBlueprintFocus.RAISED
	card.frame.material_override = XREBlueprintFocus.variant(base, paint)
	_merge_if_changed(card)


## Switches focus (D-072) to [param focus], a value of [constant XREFeatureSettings.FOCUS],
## and [param defocus], one of [constant XREFeatureSettings.DEFOCUS]: the graph
## is painted again. False if nothing changed.
func set_focus_modes(focus: StringName, defocus: StringName) -> bool:
	_pick_version += 1
	if focus == _focus_mode and defocus == _defocus_mode: return false
	_focus_mode = focus
	_defocus_mode = defocus
	for card: Card in _cards: card.look = Vector4i(-1, 0, 0, 0)
	for wire: Wire in _wires: wire.look = -1
	for link: Wire in _variable_links: link.look = -1
	_boxes.forget_looks()
	_paint_focus()
	return true


## Switches the outline of the card or node a ray is on (D-194): it works on its own,
## with Focus and Defocus as they are. False if nothing changed.
func set_hover_outline(on: bool) -> bool:
	_pick_version += 1
	if on == _hover_outline: return false
	_hover_outline = on
	for card: Card in _cards: card.look = Vector4i(-1, 0, 0, 0)
	_paint_focus()
	return true


## Whether [method set_hover_outline] is on.
func get_hover_outline() -> bool:
	return _hover_outline


## The focus settings, as [method set_focus_modes] takes them.
func get_focus_modes() -> Array[StringName]:
	return [_focus_mode, _defocus_mode]


## Switches links (D-074) to [param preview], a value of [constant XREFeatureSettings.LINK_PREVIEW],
## which takes effect on the next [method rebuild], and [param wires], one of
## [constant XREFeatureSettings.LINK_WIRES], which does at once. True if a rebuild is needed.
func set_link_modes(preview: StringName, wires: StringName) -> bool:
	_pick_version += 1
	_link_wires = wires
	_show_link_wires()
	if preview == _link_preview: return false
	_link_preview = preview
	return true


## The link settings, as [method set_link_modes] takes them.
func get_link_modes() -> Array[StringName]:
	return [_link_preview, _link_wires]


## Whether the wire a link on card [param id] hides is drawn now, by
## [constant XREFeatureSettings.LINK_WIRES]: always, never, or while the card —
## or the box of its [param variable], if it has one — is in focus (D-072).
func link_wire_shown(id: int, variable: String = "") -> bool:
	if _link_wires == XREFeatureSettings.ON: return true
	if _link_wires != XREFeatureSettings.ON_FOCUS: return false
	return _in_focus(id) or (not variable.is_empty() and (variable == _focus_box or variable == _focus_other_box))


## Shows or hides the wires links hide, as [method link_wire_shown] says.
func _show_link_wires() -> void:
	for wire: Wire in _wires:
		if wire.link != null: set_wire_shown(wire, link_wire_shown(wire.to.id, wire.variable))
	for link: Wire in _variable_links:
		if link.link != null: set_wire_shown(link, link.flash != null or link_wire_shown(link.from.id, link.variable))


## Puts the cards of [param cards] (-1 for none) and the boxes of variables
## [param box] and [param other_box] (empty for none) in focus, with their
## ports, details and wires, and the rest of the graph out of it (D-072);
## nothing in focus gives everything back. Only what changes is painted: it
## may be called every frame.
func set_focus(cards: Vector3i, box: String = "", other_box: String = "") -> void:
	_pick_version += 1
	if cards == _focus_cards and box == _focus_box and other_box == _focus_other_box: return
	_focus_cards = cards
	_focus_box = box
	_focus_other_box = other_box
	_paint_focus()
	_show_link_wires()


## How block [param id] is in focus: [constant XREBlueprintFocus.FOCUSED],
## [constant XREBlueprintFocus.OUT], or [constant XREBlueprintFocus.NORMAL] while nothing is
## and for a selected card out of focus (D-122).
func focus_state(id: int) -> int:
	if not _focus_any: return XREBlueprintFocus.NORMAL
	return XREBlueprintFocus.FOCUSED if _in_focus(id) else XREBlueprintFocus.NORMAL if _selected.has(id) else XREBlueprintFocus.OUT


## How what is in focus [param state] is painted under the settings: lit in
## focus with Focus on, darker out of it with Defocus on Dim.
func focus_paint(state: int) -> int:
	if state == XREBlueprintFocus.FOCUSED and _focus_mode == XREFeatureSettings.ON: return XREBlueprintFocus.LIT
	if state == XREBlueprintFocus.FOCUSED and _focus_mode == XREFeatureSettings.FRONT: return XREBlueprintFocus.TOP
	if state == XREBlueprintFocus.OUT and _defocus_mode == XREFeatureSettings.DIM: return XREBlueprintFocus.DARK
	return XREBlueprintFocus.PLAIN


## How much of what is in focus [param state] is seen: less out of focus with Defocus on Transparent.
func focus_seen(state: int) -> float:
	return XREBlueprintFocus.SEEN if state == XREBlueprintFocus.OUT and _defocus_mode == XREFeatureSettings.TRANSPARENT else 1.0


## Whether something is drawn over everything in focus with Focus on Front
## (D-075): then the hands' rays are drawn over it.
func is_front_focused() -> bool:
	return _focus_mode == XREFeatureSettings.FRONT and _focus_any


## Whether a ray is on block [param id] (not a card only held or waiting for a wire).
func id_hovered(id: int) -> bool:
	return id >= 0 and (id == _focus_cards.x or id == _focus_cards.y)


func _in_focus(id: int) -> bool:
	return id >= 0 and (id == _focus_cards.x or id == _focus_cards.y or id == _focus_cards.z)


## Works out what is in focus and paints what changed (D-072). Run on a change
## of focus, of the graph or of the ports a wire may end on, never every frame.
## In focus: the cards and boxes asked for and the wires on them. Out of it:
## the rest, but the far ends of those wires — a port, a socket, a box — and
## the ports a wire being drawn may end on stay as they are, and so do the
## selected cards (D-122). With nothing asked for, selected cards put the rest
## out of focus all the same (D-129).
func _paint_focus() -> void:
	var used := _focus_mode != XREFeatureSettings.OFF or _defocus_mode != XREFeatureSettings.OFF
	var any := false
	if used:
		for card: Card in _cards: any = any or _in_focus(card.id)
		any = any or _boxes.has_box(_focus_box) or _boxes.has_box(_focus_other_box)
		# With the ray in the air, a selected card keeps the rest darker, so that it stands out (D-129).
		for card: Card in _cards:
			if any: break
			any = _selected.has(card.id)
	_focus_any = any
	for card: Card in _cards:
		# A selected card out of focus keeps its look: only the others are put back (D-122).
		card.focus = (XREBlueprintFocus.FOCUSED if _in_focus(card.id) else XREBlueprintFocus.NORMAL if _selected.has(card.id)
				else XREBlueprintFocus.OUT) if any else XREBlueprintFocus.NORMAL
		card.keep_ports = 0
		card.keep_sockets = 0
	var boxes: Dictionary[String, int] = {}
	if any:
		for variable: String in [_focus_box, _focus_other_box]:
			if _boxes.has_box(variable): boxes[variable] = XREBlueprintFocus.FOCUSED
	for wire: Wire in _wires:
		var focused: bool = any and ((wire.from != null and wire.from.focus == XREBlueprintFocus.FOCUSED) or wire.to.focus == XREBlueprintFocus.FOCUSED
				or (wire.from == null and boxes.get(wire.variable, XREBlueprintFocus.NORMAL) == XREBlueprintFocus.FOCUSED))
		wire.focus = XREBlueprintFocus.FOCUSED if focused else XREBlueprintFocus.OUT if any else XREBlueprintFocus.NORMAL
		if not focused: continue
		_keep_port(wire.to, wire.to_port, true)
		if wire.from != null: _keep_port(wire.from, wire.from_port, false)
		elif not boxes.has(wire.variable): boxes[wire.variable] = XREBlueprintFocus.KEPT
	for link: Wire in _variable_links:
		var focused: bool = any and (link.from.focus == XREBlueprintFocus.FOCUSED or boxes.get(link.variable, XREBlueprintFocus.NORMAL) == XREBlueprintFocus.FOCUSED)
		link.focus = XREBlueprintFocus.FOCUSED if focused else XREBlueprintFocus.OUT if any else XREBlueprintFocus.NORMAL
		if not focused: continue
		if link.from.focus != XREBlueprintFocus.FOCUSED: link.from.keep_sockets |= 1 << link.socket
		if not boxes.has(link.variable): boxes[link.variable] = XREBlueprintFocus.KEPT
	if any and _compatible_type >= 0:
		for card: Card in _cards:
			if card.focus != XREBlueprintFocus.OUT: continue
			for index: int in card.ports.size():
				if _compatible(card, index): card.keep_ports |= 1 << index
			# A token in a port the wire may end on stays as it is with it: a plug's cap is in the port (D-135).
			for index: int in card.sockets.size():
				var socket := card.sockets[index]
				if socket.kind == TOKEN and socket.port >= 0 and socket.port < card.inputs.size() and (card.keep_ports & (1 << socket.port)) != 0:
					card.keep_sockets |= 1 << index
	for card: Card in _cards: _look_card(card)
	for wire: Wire in _wires: _look_wire(wire)
	for link: Wire in _variable_links: _look_link(link)
	_lay_arrows()
	for index: int in _boxes.box_count():
		var state: int = boxes.get(_boxes.box_name(index), XREBlueprintFocus.OUT if any else XREBlueprintFocus.NORMAL)
		_boxes.paint_box(index, state, focus_paint(state), focus_seen(state))
	var focused: Array[String] = [_focus_box, _focus_other_box]
	_boxes.show_trashes(focused)


## Keeps port [param port] of [param card] (an input if [param input]) as it
## is out of focus: the far end of a wire in focus. Play Animation's output 0
## is its Finished socket while it waits.
func _keep_port(card: Card, port: int, input: bool) -> void:
	if card.focus == XREBlueprintFocus.FOCUSED: return
	if not input and port == 0 and card.finished >= 0 and card.waits: card.keep_sockets |= 1 << card.finished
	else: card.keep_ports |= 1 << (port if input else card.inputs.size() + port)


func _look_card(card: Card) -> void:
	# An archetype's trash shows on the card a ray is on, with Focus and Defocus off too (D-099).
	if _style == XREFeatureSettings.ARCHETYPES or card.riser != null:
		card.trash.visible = _in_focus(card.id)
		if card.riser != null:
			card.plus.visible = card.trash.visible
			# Node names Name on aim: the name in place of the icon while the ray is on it.
			XREBlueprintRiser.aim(card.riser, card.trash.visible)
		if card.swap != null: card.swap.visible = card.trash.visible
		if card.copy != null: card.copy.visible = card.trash.visible
		if card.open != null: card.open.visible = card.trash.visible
		# A variadic operator's plus shows with its trash, under it (D-137).
		if card.pin_plus != null: card.pin_plus.visible = card.trash.visible
		# A bead's name shows under the ray (D-103, D-108).
		if card.tip != null: card.tip.visible = card.trash.visible

	var paint := focus_paint(card.focus)
	var seen := focus_seen(card.focus)
	# The second figure: bit 0 see-through, bit 1 ([constant OUTLINED]) a ray is on the card with Hover outline on.
	var hovered := _hover_outline and id_hovered(card.id)
	var look := Vector4i(paint, (1 if seen < 1.0 else 0) | (OUTLINED if hovered else 0), card.keep_ports, card.keep_sockets)
	if look == card.look:
		# The buttons above may have shown or hidden.
		_merge_if_changed(card)
		return
	card.look = look
	XREBlueprintFocus.paint(card.node, paint)
	XREBlueprintFade.set_seen(card.node, &"focus", seen)
	for index: int in card.ports.size():
		if (card.keep_ports & (1 << index)) == 0: continue
		XREBlueprintFocus.paint(card.ports[index], XREBlueprintFocus.PLAIN)
		XREBlueprintFade.set_seen(card.ports[index], &"focus", 1.0)
	for index: int in card.sockets.size():
		if (card.keep_sockets & (1 << index)) == 0 or card.sockets[index].visual == null: continue
		XREBlueprintFocus.paint(card.sockets[index].visual, XREBlueprintFocus.PLAIN)
		XREBlueprintFade.set_seen(card.sockets[index].visual, &"focus", 1.0)
	_paint_frame(card)
	# With Card merged, the frame's paint has merged it already if that is all.
	if _watches(): _merge_if_changed(card)
	else: _merge_card(card)


func _look_wire(wire: Wire) -> void:
	var seen := focus_seen(wire.focus)
	var look := focus_paint(wire.focus) * 2 + (1 if seen < 1.0 else 0)
	if look == wire.look: return
	wire.look = look
	set_wire_seen(wire, &"focus", seen)
	_paint_wire(wire)


## The wire's material, on every tube and knot: thicker if a click would detach
## it or the ray is on it (D-081), then lit or darker by its focus (D-072).
func _paint_wire(wire: Wire) -> void:
	light_wire(wire, XREBlueprintFocus.variant(wire.lit if is_edge_lit(wire.edge) else wire.normal, focus_paint(wire.focus)))
	raise_wire(wire, focus_paint(wire.focus) == XREBlueprintFocus.TOP)


func _look_link(link: Wire) -> void:
	var seen := focus_seen(link.focus)
	var look := focus_paint(link.focus) * 2 + (1 if seen < 1.0 else 0)
	if look == link.look: return
	link.look = look
	set_wire_seen(link, &"focus", seen)
	_paint_link(link)


## A Variable wire's material, on every tube and knot: white while its variable
## flashes, thicker under a ray on its socket or on itself (D-081), then lit or
## darker by its focus (D-072).
func _paint_link(link: Wire) -> void:
	var base: Material = link.flash if link.flash != null else link.lit if is_socket_hovered(link.from.id, link.socket) or is_edge_lit(link.edge) else link.normal
	light_wire(link, XREBlueprintFocus.variant(base, focus_paint(link.focus)))
	raise_wire(link, focus_paint(link.focus) == XREBlueprintFocus.TOP)


## Each hand contributes hover independently, so one idle ray cannot clear the other.
func hover_plus(id: int, right: bool) -> void:
	if (right and _hover_right == id) or (not right and _hover_left == id): return
	_pick_version += 1
	var before := _hover_right if right else _hover_left
	if right: _hover_right = id
	else: _hover_left = id
	for card: Card in _cards:
		for face: Node3D in card.plus_faces:
			face.scale = Vector3.ONE * (HOVER_SCALE if card.id == _hover_right or card.id == _hover_left else 1.0)
	_merge_ids(before, id)


## Highlights only type-compatible endpoints while a connection is being made.
func highlight_ports(type: int, want_input: bool) -> void:
	_pick_version += 1
	var changed := type != _compatible_type or want_input != _compatible_input
	_compatible_type = type
	_compatible_input = want_input
	if changed and _detail:
		_update_levels()
		_levels_now = true
		_apply_levels()
	_scale_ports()
	# Out of focus, the ports a wire may end on stay as they are (D-072).
	if changed: _paint_focus()


## Grows the ports a wire may end on and, more, the ports under a ray.
func _scale_ports() -> void:
	_pick_version += 1
	for card: Card in _cards:
		var grown := false
		for index: int in card.ports.size():
			var hovered := Vector2i(card.id, index) == _port_right or Vector2i(card.id, index) == _port_left
			var scale := Vector3.ONE * (HOVER_SCALE if hovered else COMPATIBLE_SCALE if _compatible(card, index) else 1.0)
			if card.ports[index].scale.is_equal_approx(scale): continue
			card.ports[index].scale = scale
			grown = true
		if card.riser != null and card.riser.connectors:
			grown = _light_tags(card) or grown
		if grown: _merge_card(card)
	# An input's × shows while the ray is on its port (D-137).
	_show_pins()
	update_wires()


## Outlines in white the tags of [param card]'s connectors under a hand's ray: on the port or on the tag
## itself, which is a connector's name or its token. True if anything changed.
func _light_tags(card: Card) -> bool:
	var changed := false
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.index < 0: continue
		var key := Vector2i(card.id, pin.index if pin.input else card.inputs.size() + pin.index)
		var lit := key == _port_right or key == _port_left
		if not lit and pin.board != null and pin.socket != null and pin.socket.visual == pin.board:
			var socket := Vector2i(card.id, card.sockets.find(pin.socket))
			lit = socket == _socket_right or socket == _socket_left
		changed = XRERiserConnectors.light_tag(pin, lit) or changed
	return changed


## Whether a wire being drawn may end on port [param index] of [param card] (in [member Card.ports]).
func _compatible(card: Card, index: int) -> bool:
	if _compatible_type < 0: return false
	var input := index < card.inputs.size()
	if input != _compatible_input: return false
	var port_type := card.input_types[index] if input else card.output_types[index - card.inputs.size()]
	return XREBlueprintGraph.ports_compatible(_compatible_type, port_type) if _compatible_input else XREBlueprintGraph.ports_compatible(port_type, _compatible_type)


## Whether the port of card [param id] at [param index] in its ports is under a hand's ray.
func is_port_hovered(id: int, port: int, input: bool) -> bool:
	var card := _find_card(id)
	if card == null: return false
	var key := Vector2i(id, port if input else card.inputs.size() + port)
	return key == _port_right or key == _port_left


## Both hands contribute action hover independently, using cached card visuals:
## the plus, the trash or port [param port] of card [param id] (an input if
## [param input]) under the ray of the [param right] hand or the other.
## [param edge] is the wire to light: the one on that port ([method get_hit_edge])
## or the one the ray is on ([method get_hit_wire]), or -1.
## A variable's box under that ray is let go too, unless [param keep_box];
## the copy button grows with [param copy], the heading's switch with [param swap].
func hover_actions(id: int, plus: bool, trash: bool, right: bool, port: int = -1, input: bool = false, edge: int = -1, keep_box: bool = false, copy: bool = false, swap: bool = false, pin_plus: bool = false, pin_mark: int = -1, pin_row: int = -1, open: bool = false, pure: bool = false) -> void:
	if not keep_box: _boxes.hover(-1, -1, right)
	_hover_tip(id, right)
	hover_plus(id if plus else -1, right)
	_hover_copy(id if copy else -1, right)
	_hover_function(id if open else -1, id if pure else -1, right)
	_hover_swap(id if swap else -1, right)
	_hover_pins(id, pin_plus, pin_mark, pin_row, right)
	_hover_port(id, port, input, right)
	_hover_edge(edge, right)
	var hovered := id if trash else -1
	if (right and _delete_right == hovered) or (not right and _delete_left == hovered): return
	_pick_version += 1
	var before := _delete_right if right else _delete_left
	if right: _delete_right = hovered
	else: _delete_left = hovered
	for card: Card in _cards:
		card.trash.scale = Vector3.ONE * (HOVER_SCALE if card.id == _delete_right or card.id == _delete_left else 1.0)
	_merge_ids(before, hovered)


func _hover_edge(edge: int, right: bool) -> void:
	if edge == (_edge_right if right else _edge_left): return
	if right: _edge_right = edge
	else: _edge_left = edge
	for wire: Wire in _wires: _paint_wire(wire)
	# Wires to the scene are lit by [XREBlueprints], which asks [method is_edge_lit].
	_paint_links()


## Paints the Variable links (D-081): lit with their socket or themselves under a ray (D-061), by their focus (D-072).
func _paint_links() -> void:
	for link: Wire in _variable_links: _paint_link(link)


## Whether the wire of graph edge [param edge] is lit under a ray.
func is_edge_lit(edge: int) -> bool:
	return edge >= 0 and (edge == _edge_right or edge == _edge_left)


## The graph's edges on port [param port] of card [param id] (an input if
## [param input]), the one whose other end is highest first.
func port_edges(id: int, port: int, input: bool) -> Array[int]:
	var found: Array[Wire] = []
	for wire: Wire in _wires:
		if (wire.to.id == id and wire.to_port == port) if input else (wire.from != null and wire.from.id == id and wire.from_port == port):
			found.append(wire)
	found.sort_custom(func(first: Wire, second: Wire) -> bool:
		return _far_end(first, input).y > _far_end(second, input).y)
	var edges: Array[int] = []
	for wire: Wire in found:
		edges.append(wire.edge)
	return edges


## Where [param wire] ends away from the port it is looked at from: its output's end if that port is an input.
func _far_end(wire: Wire, input: bool) -> Vector3:
	if input and wire.from == null: return _boxes.component_point(wire.variable, wire.component)
	return _port_position(wire.from, wire.from_port, false) if input else _port_position(wire.to, wire.to_port, true)


## The edge on the port the last ray hit that the hit's height picks
## ([method port_edges]: the top of the port picks the first), or -1 for no
## port or no wire on it.
func get_hit_edge() -> int:
	return _hit_edge


func _hover_port(id: int, port: int, input: bool, right: bool) -> void:
	var key := Vector2i(-1, -1)
	if id >= 0 and port >= 0:
		var card := _find_card(id)
		if card != null: key = Vector2i(id, port if input else card.inputs.size() + port)
	if key == (_port_right if right else _port_left): return
	if right: _port_right = key
	else: _port_left = key
	_scale_ports()


func _hover_copy(id: int, right: bool) -> void:
	if id == (_copy_right if right else _copy_left): return
	_pick_version += 1
	var before := _copy_right if right else _copy_left
	if right: _copy_right = id
	else: _copy_left = id
	for card: Card in _cards:
		if card.copy != null: card.copy.scale = Vector3.ONE * (HOVER_SCALE if card.id == _copy_right or card.id == _copy_left else 1.0)
	_merge_ids(before, id)


## Grows a call's open button and an Entry's pure switch under a hand's ray.
func _hover_function(open: int, pure: int, right: bool) -> void:
	if open == (_open_right if right else _open_left) and pure == (_pure_right if right else _pure_left): return
	_pick_version += 1
	if right:
		_open_right = open
		_pure_right = pure
	else:
		_open_left = open
		_pure_left = pure
	for card: Card in _cards:
		if card.open != null: card.open.scale = Vector3.ONE * (HOVER_SCALE if card.id == _open_right or card.id == _open_left else 1.0)
		if card.pure_switch != null: card.pure_switch.scale = Vector3.ONE * (1.15 if card.id == _pure_right or card.id == _pure_left else 1.0)
	_merge_all_changed()


func _hover_swap(id: int, right: bool) -> void:
	if id == (_swap_right if right else _swap_left): return
	_pick_version += 1
	var before := _swap_right if right else _swap_left
	if right: _swap_right = id
	else: _swap_left = id
	for card: Card in _cards:
		if card.swap != null: card.swap.scale = Vector3.ONE * (HOVER_SCALE if card.id == _swap_right or card.id == _swap_left else 1.0)
	_merge_ids(before, id)


## Two squares, one over the other's corner: the copy button (D-093).
static func _make_copy_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3(-0.0025, 0.0025, 0), Vector3(0.0025, -0.0025, 0.0005)]:
		for side: float in [-1.0, 1.0]:
			_append_trash_bar(surface, Vector3(0.012, 0.0018, 0.002), corner + Vector3(0, side * 0.0051, 0))
			_append_trash_bar(surface, Vector3(0.0018, 0.012, 0.002), corner + Vector3(side * 0.0051, 0, 0))
	return surface.commit()


## A box with an arrow going into it: the button that opens a function's body.
static func _make_open_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_append_trash_bar(surface, Vector3(0.0164, 0.0018, 0.002), Vector3(0, -0.0025 + side * 0.0056, 0))
		_append_trash_bar(surface, Vector3(0.0018, 0.0130, 0.002), Vector3(side * 0.0073, -0.0025, 0))
	var tip := Vector3(0.0, 0.0012, 0.0005)
	var tail := Vector3(-0.0066, 0.0108, 0.0005)
	var shaft := BoxMesh.new()
	shaft.size = Vector3(tail.distance_to(tip), 0.0018, 0.002)
	surface.append_from(shaft, 0, Transform3D(Basis(Vector3.BACK, (tip - tail).angle_to(Vector3.RIGHT) * -1.0), (tip + tail) * 0.5))
	_append_trash_bar(surface, Vector3(0.0056, 0.0018, 0.002), tip + Vector3(-0.0019, 0, 0))
	_append_trash_bar(surface, Vector3(0.0018, 0.0056, 0.002), tip + Vector3(0, 0.0019, 0))
	return surface.commit()


## A plain cross of two bars (D-137): the × that removes an input.
static func _make_pin_mark_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle: float in [PI * 0.25, -PI * 0.25]:
		var bar := BoxMesh.new()
		bar.size = Vector3(PIN_MARK_SIZE, 0.0022, 0.002)
		surface.append_from(bar, 0, Transform3D(Basis(Vector3.BACK, angle), Vector3.ZERO))
	return surface.commit()


## The pins' buttons of [param block]'s card when its pins change
## ([method XREBlueprintGraph.variable_pins], D-137, D-138): the plus under
## the card's corner on the side of those pins — left for inputs, right for
## outputs, the trash's height mirrored — while it can take another, and a grey
## × by each of them, inside the card, while it has more than the fewest. In
## archetypes the plus shows with the trash, a × while the ray is on its pin
## or on itself ([method _show_pins]); a classic card shows its plus always.
func _add_pin_buttons(card: Card, block: Dictionary, archetype: bool, inputs: Array, outputs: Array, graph: XREBlueprintGraph) -> void:
	var pins := graph.pins_of(block)
	if pins.is_empty():
		if block.get("kind") in ["break", "make"]: _add_field_buttons(card, block, graph)
		return
	var count: int = pins["count"]
	card.pin_input = pins["input"]
	card.pin_offset = pins["offset"]
	var front := card.face + CARD_THICKNESS * 0.5 + 0.002
	card.pin_front = front
	if pins["can_add"]:
		card.pin_plus_point = Vector3(absf(card.trash_point.x) * (-1.0 if card.pin_input else 1.0), -card.trash_point.y, front)
		card.pin_plus = Node3D.new()
		card.pin_plus.name = "PinPlus"
		card.pin_plus.position = card.pin_plus_point
		card.node.add_child(card.pin_plus)
		for size: Vector3 in [Vector3(0.018, 0.004, 0.002), Vector3(0.004, 0.018, 0.002)]:
			card.pin_plus.add_child(XRERig.create_vr_mesh(shared_box(size), _pin_plus_material))
		card.pin_plus.visible = not archetype
	card.pin_marks.clear()
	card.pin_shifts.clear()
	for index: int in count:
		var mark: Node3D = null
		# Right of an input's port, or of its name if it has one (a Make block's, D-143); left of an output's name, which stands left of its port.
		var shift := PIN_MARK_SHIFT
		var at := index + card.pin_offset
		if card.pin_input:
			var label_text := str((inputs[at] as Array)[0]) if at < inputs.size() and not card.compact else ""
			if not label_text.is_empty(): shift = 0.022 + text_width(label_text, 18) + PIN_MARK_SHIFT * 0.6
		else:
			var name := str((outputs[at] as Array)[0]) if at < outputs.size() else ""
			shift = -(0.022 + text_width(name, 18) + PIN_MARK_SHIFT * 0.6)
			# Left of a Switch case's puck, which stands for its name (D-140); its port is on the edge.
			if block["kind"] == "switch" and _value_mode != XREFeatureSettings.WINDOW:
				var case := XREBlueprintGraph.case_key(index)
				shift = -(CASE_INSET + XREBlueprintTokens.width(XREBlueprintTokens.shown((block["params"] as Dictionary).get(case), case, "")) + PIN_MARK_SHIFT * 0.6)
		# A Make block keeps one element or pair; a pair's × stands on its Key alone (D-143).
		if count > int(pins.get("min", XREBlueprintGraph.MIN_PINS)) and (not pins.get("pair", false) or index % 2 == 0):
			mark = Node3D.new()
			mark.name = "PinMark%d" % index
			mark.add_child(XRERig.create_vr_mesh(_pin_mark_mesh, _pin_mark_material))
			mark.visible = false
			card.node.add_child(mark)
		card.pin_marks.append(mark)
		card.pin_shifts.append(shift)
	_place_pin_marks(card)


## The rack in the collection input of a loop or a method without a wire
## (Collection literal Rack, D-143): left of its port, its tail in it, a dark
## piece rimmed in the element's colour holding the list's pucks one under
## another — a dictionary's key over its value —, a plus under them.
func _add_rack(card: Card, block: Dictionary, graph: XREBlueprintGraph) -> void:
	card.rack_rect = AABB()
	if _collection_literal != XREFeatureSettings.RACK or not block.get("kind") in ["for_each", "for_each_pair", "collection"]: return
	var port := graph.input_port(block, "collection")
	var params: Dictionary = block["params"]
	if port < 0 or port >= card.inputs.size() or graph.source_category(block, port) >= 0 or params.has(XREBlueprintGraph.SCENE_TARGETS): return
	var category := graph.collection_type(block)
	var color := type_color(XREBlueprintCollections.key_of(category) if XREBlueprintCollections.is_dictionary(category) else category)
	var items: Array = []
	var value: Variant = params.get("collection")
	if value is Array: items = (value as Array).duplicate()
	elif value is Dictionary:
		for key: Variant in value as Dictionary:
			items.append(key)
			items.append((value as Dictionary)[key])
	var widest := 0.03
	for item: Variant in items: widest = maxf(widest, XREBlueprintTokens.width(XREBlueprintTokens.text(item, "")) * 0.85)
	var width := widest + RACK_PAD * 2.0
	var height := items.size() * RACK_ROW + RACK_ROW + RACK_PAD
	var at := card.inputs[port]
	var right := at.x - RACK_TAIL
	var z := card.face + CARD_THICKNESS * 0.5 + 0.002
	var top := at.y + RACK_ROW * 0.5 + RACK_PAD * 0.5
	var outline := XREBlueprintShapes.rounded_rect(Vector2(width, height), Vector4.ONE * 0.005)
	var center := Vector3(right - width * 0.5, top - height * 0.5, z)
	var piece := XRERig.create_vr_mesh(XREBlueprintShapes.body(outline, 0.002), shared_material(XREBlueprintIcons.BODY, true))
	piece.position = center
	card.node.add_child(piece)
	var rim := XRERig.create_vr_mesh(XREBlueprintShapes.ring(outline, 0.0, 0.0014, 0.0012), shared_material(color, true))
	rim.position = center
	card.node.add_child(rim)
	var tail_mesh := BoxMesh.new()
	tail_mesh.size = Vector3(at.x - right, 0.004, 0.002)
	var tail := XRERig.create_vr_mesh(tail_mesh, shared_material(color, true))
	tail.position = Vector3((at.x + right) * 0.5, at.y, z)
	card.node.add_child(tail)
	for index: int in items.size():
		var text := XREBlueprintTokens.text(items[index], "")
		var token := make_token(items[index], "", XREBlueprintTokens.width(text), false, false, false, -1, text)
		token.scale = Vector3.ONE * 0.85
		token.position = Vector3(center.x, at.y - index * RACK_ROW, z + 0.002)
		card.node.add_child(token)
	card.rack_plus_point = Vector3(center.x, at.y - items.size() * RACK_ROW, z + 0.002)
	for size: Vector3 in [Vector3(0.012, 0.003, 0.002), Vector3(0.003, 0.012, 0.002)]:
		var mesh := XRERig.create_vr_mesh(shared_box(size), shared_material(Color.WHITE, true))
		mesh.position = card.rack_plus_point
		card.node.add_child(mesh)
	card.rack_rect = AABB(Vector3(right - width, top - height, z - 0.006), Vector3(width, height, 0.014))


## A Break's or a Make's eye by each field without a wire, which hides it,
## and, while fields are hidden, a chip under the card on the fields' side
## saying how many, which lists them to show again (D-139). The eyes show as
## a × does: while the ray is on the field's pin or on the eye.
func _add_field_buttons(card: Card, block: Dictionary, graph: XREBlueprintGraph) -> void:
	if (block.get("struct", {}) as Dictionary).is_empty(): return
	card.pin_eyes = true
	card.pin_input = block["kind"] == "make"
	var front := card.face + CARD_THICKNESS * 0.5 + 0.002
	card.pin_front = front
	var wired: Dictionary[int, bool] = {}
	for edge: Dictionary in graph.edges:
		if card.pin_input and edge["to"] == card.id: wired[int(edge["to_port"])] = true
		if not card.pin_input and edge["from"] == card.id: wired[int(edge["from_port"])] = true
	var fields := XREBlueprintStructs.shown(block)
	var count := fields.size()
	card.pin_marks.clear()
	card.pin_shifts.clear()
	for index: int in count:
		# Past the field's name, which stands by its port on either side (D-140).
		var width := text_width(str(fields[index]["name"]), 18) + 0.022 + PIN_MARK_SHIFT * 0.6
		var shift := width if card.pin_input else -width
		var mark: Node3D = null
		if not wired.has(index):
			mark = Node3D.new()
			mark.name = "FieldEye%d" % index
			mark.add_child(XRERig.create_vr_mesh(_eye_mesh, _pin_mark_material))
			mark.visible = false
			card.node.add_child(mark)
		card.pin_marks.append(mark)
		card.pin_shifts.append(shift)
	_place_pin_marks(card)
	var hidden: int = (block.get("hidden", []) as Array).size()
	if hidden == 0: return
	var text := label("··· %d hidden" % hidden, 16)
	text.modulate = Color("aab2c3")
	card.hidden_chip_size = Vector2(text_width(text.text, 16) + 0.016, 0.02)
	# Flush with the card's edge on the fields' side, just under it.
	var side := -1.0 if card.pin_input else 1.0
	card.hidden_chip_point = Vector3(side * (card.width * 0.5 - card.hidden_chip_size.x * 0.5), -card.height * 0.5 - 0.016, front)
	card.hidden_chip = Node3D.new()
	card.hidden_chip.name = "HiddenChip"
	card.hidden_chip.position = card.hidden_chip_point
	card.node.add_child(card.hidden_chip)
	var pill := XRERig.create_vr_mesh(XREBlueprintShapes.body(XREBlueprintShapes.stadium(card.hidden_chip_size), 0.001), shared_material(Color("232a3b"), true))
	card.hidden_chip.add_child(pill)
	text.position = Vector3(0, 0, 0.0008)
	card.hidden_chip.add_child(text)


## An open eye: an almond's rim and its pupil (D-139).
static func _make_eye_mesh() -> ArrayMesh:
	var almond := PackedVector2Array()
	for index: int in 24:
		var angle := TAU * index / 24.0
		almond.append(Vector2(cos(angle) * 0.0072, sin(angle) * 0.0042))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(XREBlueprintShapes.ring(almond, 0.0, 0.0012, 0.0), 0, Transform3D.IDENTITY)
	surface.append_from(XREBlueprintShapes.body(XREBlueprintShapes.circle(0.0018), 0.001), 0, Transform3D.IDENTITY)
	return surface.commit()


## Whether the last ray hit the chip of a Break's or a Make's hidden fields (D-139).
func get_hit_hidden_chip() -> bool:
	return _hit_hidden_chip


## Whether the last ray hit a rack's list, or the plus under it (D-143).
func get_hit_rack() -> bool:
	return _hit_rack and _rack_card == _hit_id


func get_hit_rack_plus() -> bool:
	return _hit_rack_plus and _rack_card == _hit_id


## Puts each × of [param card] by its pin as it stands now (D-137).
func _place_pin_marks(card: Card) -> void:
	card.reach_known = false
	var ports := card.inputs if card.pin_input else card.outputs
	for index: int in card.pin_marks.size():
		var mark := card.pin_marks[index]
		var at := index + card.pin_offset
		if mark != null and at < ports.size(): mark.position = Vector3(ports[at].x + card.pin_shifts[index], ports[at].y, card.pin_front)


## Shows the × of each pin under a hand's ray, on the pin or on the ×
## itself, by its pin as it stands now (D-137) — on the pin is anywhere in its
## half of the row, its name too (D-140) —, and grows the plus or the × under a ray.
func _show_pins() -> void:
	_pick_version += 1
	for card: Card in _cards:
		if card.pin_plus != null:
			card.pin_plus.scale = Vector3.ONE * (HOVER_SCALE if card.id == _pin_plus_right or card.id == _pin_plus_left else 1.0)
		if card.pin_marks.is_empty(): continue
		var first := (0 if card.pin_input else card.inputs.size()) + card.pin_offset
		for index: int in card.pin_marks.size():
			var mark := card.pin_marks[index]
			if mark == null: continue
			var key := Vector2i(card.id, index)
			var port := Vector2i(card.id, first + index)
			var on_mark := key == _pin_mark_right or key == _pin_mark_left
			mark.visible = on_mark or port == _port_right or port == _port_left or key == _pin_row_right or key == _pin_row_left
			mark.scale = Vector3.ONE * (HOVER_SCALE if on_mark else 1.0)
		_place_pin_marks(card)
	if _watches():
		for card: Card in _cards:
			if card.pin_plus != null or not card.pin_marks.is_empty(): _merge_if_changed(card)


func _hover_pins(id: int, plus: bool, mark: int, row: int, right: bool) -> void:
	var plus_id := id if plus else -1
	var mark_key := Vector2i(id, mark) if mark >= 0 else Vector2i(-1, -1)
	var row_key := Vector2i(id, row) if row >= 0 else Vector2i(-1, -1)
	if plus_id == (_pin_plus_right if right else _pin_plus_left) and mark_key == (_pin_mark_right if right else _pin_mark_left) \
			and row_key == (_pin_row_right if right else _pin_row_left): return
	if right:
		_pin_plus_right = plus_id
		_pin_mark_right = mark_key
		_pin_row_right = row_key
	else:
		_pin_plus_left = plus_id
		_pin_mark_left = mark_key
		_pin_row_left = row_key
	_show_pins()


## Whether the last ray hit the plus of a variadic operator (D-137).
func get_hit_pin_plus() -> bool:
	return _hit_pin_plus


## The input whose × the last ray hit (D-137), or -1.
func get_hit_pin_mark() -> int:
	return _hit_pin_mark


## The pin of the card under the last ray whose half-row it hit (D-140): its
## port, its name, its × or eye; -1 elsewhere.
func get_hit_pin_row() -> int:
	return _hit_pin_row if _pin_row_card == _hit_id and _hit_id >= 0 else -1


## The pin of [param card] whose half of the row [param at] is in, on the face,
## -1 when none (D-140): from the card's middle to its port and a little past
## it — past its × or eye too, which an output's has left of its name.
func _pin_row(card: Card, at: Vector3) -> int:
	if absf(at.z - card.pin_front) > CARD_THICKNESS + 0.02: return -1
	var ports := card.inputs if card.pin_input else card.outputs
	for index: int in mini(card.pin_marks.size(), ports.size() - card.pin_offset):
		var mark := card.pin_marks[index]
		var port := ports[index + card.pin_offset]
		if mark == null or absf(at.y - port.y) > ROW_HEIGHT * 0.5: continue
		var reach := PIN_MARK_SIZE
		if card.pin_input and at.x >= port.x - reach and at.x <= maxf(0.0, mark.position.x + reach): return index
		if not card.pin_input and at.x <= port.x + reach and at.x >= minf(0.0, mark.position.x - reach): return index
	return -1


static func _make_trash_mesh() -> ArrayMesh:
	# One shared mesh/material, one draw per icon instead of seven separate bars.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_trash_bar(surface, Vector3(0.016, 0.002, 0.002), Vector3(0, 0.006, 0))
	_append_trash_bar(surface, Vector3(0.006, 0.002, 0.002), Vector3(0, 0.009, 0))
	_append_trash_bar(surface, Vector3(0.014, 0.002, 0.002), Vector3(0, -0.01, 0))
	for side: float in [-1.0, 1.0]:
		_append_trash_bar(surface, Vector3(0.002, 0.014, 0.002), Vector3(side * 0.006, -0.003, 0))
		_append_trash_bar(surface, Vector3(0.0015, 0.009, 0.002), Vector3(side * 0.002, -0.003, 0))
	return surface.commit()


static func _append_trash_bar(surface: SurfaceTool, dimensions: Vector3, point: Vector3) -> void:
	var shape := BoxMesh.new()
	shape.size = dimensions
	surface.append_from(shape, 0, Transform3D(Basis.IDENTITY, point))


## Nearest oriented body, action icon or surface port; distance is in world meters.
## Both port faces retain an enlarged click area around their contact pad.
## With Ray picking Per frame (D-169), the same ray asked again in the frame, with nothing it reads
## changed since, gets the answer kept from the first ask, all it noted too.
func intersect_ray(origin: Vector3, direction: Vector3, maximum: float) -> float:
	if not _ray_cache: return _intersect_ray(origin, direction, maximum)
	var frame := Engine.get_process_frames()
	var place := global_transform
	var boxes_version := _boxes.pick_version if _boxes != null else 0
	for answer: RayAnswer in _ray_answers:
		if answer.frame != frame or answer.version != _pick_version or answer.boxes_version != boxes_version or answer.maximum != maximum \
				or answer.origin != origin or answer.direction != direction or answer.place != place: continue
		_restore_ray(answer)
		ray_cache_hits += 1
		if check_ray_cache: _check_kept_ray(answer, origin, direction, maximum)
		return answer.result
	var result := _intersect_ray(origin, direction, maximum)
	var kept := _ray_answers[_ray_next]
	_ray_next = (_ray_next + 1) % _ray_answers.size()
	kept.frame = frame
	kept.version = _pick_version
	kept.boxes_version = boxes_version
	kept.origin = origin
	kept.direction = direction
	kept.maximum = maximum
	kept.place = place
	_keep_ray(kept, result)
	return result


## Ray picking (D-169): [param cached] keeps each ray's answer for the frame's next ask of it, else asks each
## time as before. Returns whether it changed.
func set_ray_cache(cached: bool) -> bool:
	if cached == _ray_cache: return false
	_ray_cache = cached
	forget_rays()
	return true


## Forgets the rays kept (D-169): for what changes the cards behind the canvas's back, as the tests do.
func forget_rays() -> void:
	_pick_version += 1


## Wire picking (D-169): [param native] finds the wires a ray passes near with [XREGraphWirePicker], else in
## GDScript as before. Returns whether it changed.
func set_wire_picking(native: bool) -> bool:
	if native == _native_wires: return false
	_native_wires = native
	if native and _wire_picker == null: _wire_picker = XREGraphWirePicker.new()
	forget_rays()
	return true


func _keep_ray(answer: RayAnswer, result: float) -> void:
	answer.result = result
	answer.hit_id = _hit_id
	answer.hit_port = _hit_port
	answer.hit_input = _hit_input
	answer.hit_plus = _hit_plus
	answer.hit_delete = _hit_delete
	answer.hit_swap = _hit_swap
	answer.hit_copy = _hit_copy
	answer.hit_open = _hit_open
	answer.hit_pure = _hit_pure
	answer.button_distance = _button_distance
	answer.hit_pin_plus = _hit_pin_plus
	answer.hit_pin_mark = _hit_pin_mark
	answer.hit_hidden_chip = _hit_hidden_chip
	answer.hit_rack = _hit_rack
	answer.hit_rack_plus = _hit_rack_plus
	answer.rack_card = _rack_card
	answer.hit_pin_row = _hit_pin_row
	answer.pin_row_card = _pin_row_card
	answer.pin_distance = _pin_distance
	answer.hit_edge = _hit_edge
	answer.hit_height = _hit_height
	answer.hit_socket = _hit_socket
	answer.hit_finished = _hit_finished
	answer.hit_box = _hit_box
	answer.hit_wire = _hit_wire
	answer.hit_bend = _hit_bend
	answer.hit_wire_point = _hit_wire_point
	answer.hit_piece = _hit_piece
	if _boxes != null: answer.box_hit = _boxes.get_hit_state()


func _restore_ray(answer: RayAnswer) -> void:
	_hit_id = answer.hit_id
	_hit_port = answer.hit_port
	_hit_input = answer.hit_input
	_hit_plus = answer.hit_plus
	_hit_delete = answer.hit_delete
	_hit_swap = answer.hit_swap
	_hit_copy = answer.hit_copy
	_hit_open = answer.hit_open
	_hit_pure = answer.hit_pure
	_button_distance = answer.button_distance
	_hit_pin_plus = answer.hit_pin_plus
	_hit_pin_mark = answer.hit_pin_mark
	_hit_hidden_chip = answer.hit_hidden_chip
	_hit_rack = answer.hit_rack
	_hit_rack_plus = answer.hit_rack_plus
	_rack_card = answer.rack_card
	_hit_pin_row = answer.hit_pin_row
	_pin_row_card = answer.pin_row_card
	_pin_distance = answer.pin_distance
	_hit_edge = answer.hit_edge
	_hit_height = answer.hit_height
	_hit_socket = answer.hit_socket
	_hit_finished = answer.hit_finished
	_hit_box = answer.hit_box
	_hit_wire = answer.hit_wire
	_hit_bend = answer.hit_bend
	_hit_wire_point = answer.hit_wire_point
	_hit_piece = answer.hit_piece
	if _boxes != null: _boxes.set_hit_state(answer.box_hit)


## For the tests: asks the ray again and counts a kept answer that says otherwise.
func _check_kept_ray(answer: RayAnswer, origin: Vector3, direction: Vector3, maximum: float) -> void:
	var fresh := RayAnswer.new()
	_keep_ray(fresh, _intersect_ray(origin, direction, maximum))
	var same := fresh.result == answer.result and fresh.hit_id == answer.hit_id and fresh.hit_port == answer.hit_port and fresh.hit_input == answer.hit_input \
			and fresh.hit_plus == answer.hit_plus and fresh.hit_delete == answer.hit_delete and fresh.hit_swap == answer.hit_swap and fresh.hit_copy == answer.hit_copy \
			and fresh.hit_open == answer.hit_open and fresh.hit_pure == answer.hit_pure and fresh.button_distance == answer.button_distance \
			and fresh.hit_pin_plus == answer.hit_pin_plus and fresh.hit_pin_mark == answer.hit_pin_mark and fresh.hit_hidden_chip == answer.hit_hidden_chip \
			and fresh.hit_rack == answer.hit_rack and fresh.hit_rack_plus == answer.hit_rack_plus and fresh.rack_card == answer.rack_card \
			and fresh.hit_pin_row == answer.hit_pin_row and fresh.pin_row_card == answer.pin_row_card and fresh.pin_distance == answer.pin_distance \
			and fresh.hit_edge == answer.hit_edge and fresh.hit_height == answer.hit_height and fresh.hit_socket == answer.hit_socket \
			and fresh.hit_finished == answer.hit_finished and fresh.hit_box == answer.hit_box and fresh.hit_wire == answer.hit_wire \
			and fresh.hit_bend == answer.hit_bend and fresh.hit_wire_point == answer.hit_wire_point and fresh.hit_piece == answer.hit_piece and fresh.box_hit == answer.box_hit
	if not same:
		ray_cache_misses += 1
		push_warning("XREBlueprintCanvas: a kept ray says %s, asked again %s" % [answer.hit_id, fresh.hit_id])
	_restore_ray(answer)


func _intersect_ray(origin: Vector3, direction: Vector3, maximum: float) -> float:
	_hit_id = -1
	_hit_port = -1
	_hit_input = false
	_hit_plus = false
	_hit_delete = false
	_hit_swap = false
	_hit_copy = false
	_hit_open = false
	_hit_pure = false
	_button_distance = -1.0
	_hit_pin_plus = false
	_hit_pin_mark = -1
	_hit_hidden_chip = false
	_hit_rack = false
	_hit_rack_plus = false
	_rack_card = -1
	_hit_pin_row = -1
	_pin_row_card = -1
	_pin_distance = -1.0
	_hit_edge = -1
	_hit_height = 0.0
	_hit_socket = -1
	_hit_finished = false
	_hit_box = false
	_hit_wire = -1
	_hit_bend = -1
	_hit_piece = -1
	if not is_visible_in_tree(): return -1.0
	var inverse := global_transform.affine_inverse()
	var local_origin := inverse * origin
	var local_direction := inverse.basis * direction
	var nearest := maximum
	var proximity := INF
	for card: Card in _cards:
		# See-through over an input in use, a card doesn't take the ray from it (D-067).
		if card.faded: continue
		var card_inverse := card.node.transform.affine_inverse()
		var card_origin := card_inverse * local_origin
		var card_direction := card_inverse.basis * local_direction
		# Past all that can be hit of a card, nothing below is asked of it (D-158).
		if not card.reach_known: _measure_reach(card)
		if card.reach.intersects_ray(card_origin, card_direction) == null: continue
		var body := _box_distance(card_origin, card_direction, card.bounds, nearest)
		# A sign takes the ray inside its outline, not its whole box (D-100).
		if body >= 0 and not card.outline.is_empty():
			var at := card_origin + card_direction * body
			if not XREBlueprintShapes.contains(card.outline, Vector2(at.x, at.y)): body = -1.0
		if body >= 0:
			nearest = body
			proximity = INF
			_hit_id = card.id
			_hit_port = -1
			_hit_input = false
			_hit_plus = false
			_hit_delete = false
			_hit_swap = false
			_hit_copy = false
		# Past level 0 a card is its face alone (D-172): its ports, buttons and tokens are not shown.
		if card.level > 0: continue
		for face: Node3D in card.plus_faces:
			# A Riser node's plus is over it in its column's gap: there only while the ray is on the node.
			if card.riser != null and not card.plus.visible: break
			var plus_point := card.plus_point
			var plus_size := Vector3.ONE * PLUS_RADIUS * face.scale.x * 2.0
			var plus_hit := _box_distance(card_origin, card_direction, AABB(plus_point - plus_size * 0.5, plus_size), nearest)
			if plus_hit >= 0:
				nearest = plus_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = true
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
		var trash_size := Vector3.ONE * PLUS_RADIUS * card.trash.scale.x * (TRASH_SCALE if _style == XREFeatureSettings.ARCHETYPES else 1.0) * 2.0
		var trash_hit := _box_distance(card_origin, card_direction, AABB(card.trash_point - trash_size * 0.5, trash_size), nearest) if card.trash.visible and _trash_shown and not card.fixed else -1.0
		if trash_hit >= 0:
			nearest = trash_hit
			_hit_id = card.id
			_hit_port = -1
			_hit_plus = false
			_hit_delete = true
			_hit_swap = false
			_hit_copy = false
		if card.swap != null and card.swap.visible:
			var swap_size := Vector3.ONE * SWAP_SIZE
			var swap_hit := _box_distance(card_origin, card_direction, AABB(card.swap_point - swap_size * 0.5, swap_size), nearest)
			if swap_hit >= 0:
				nearest = swap_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = true
				_hit_copy = false
		# An archetype's copy shows with its trash (D-113); a classic card's always.
		if card.copy != null and card.copy.visible:
			var copy_size := Vector3.ONE * PLUS_RADIUS * card.copy.scale.x * 2.0
			var copy_hit := _box_distance(card_origin, card_direction, AABB(card.copy_point - copy_size * 0.5, copy_size), nearest)
			if copy_hit >= 0:
				nearest = copy_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = true
		# A function call's open button, in the row of its copy, and an Entry's
		# pure switch (docs/blueprint_functions.md); a later, nearer hit takes the ray back.
		if card.open != null and card.open.visible:
			var open_size := Vector3.ONE * PLUS_RADIUS * card.open.scale.x * 2.0
			var open_hit := _box_distance(card_origin, card_direction, AABB(card.open_point - open_size * 0.5, open_size), nearest)
			if open_hit >= 0:
				nearest = open_hit
				_button_distance = open_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_open = true
		if card.pure_switch != null:
			var pure_hit := _box_distance(card_origin, card_direction, _pure_box(card), nearest)
			if pure_hit >= 0:
				nearest = pure_hit
				_button_distance = pure_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_open = false
				_hit_pure = true
		# A variadic operator's plus under it and the × by an input (D-137); a later,
		# nearer hit of anything else takes the ray back ([method _settle_pins]).
		if card.pin_plus != null and card.pin_plus.visible:
			var pin_size := Vector3.ONE * PLUS_RADIUS * card.pin_plus.scale.x * 2.0
			var pin_hit := _box_distance(card_origin, card_direction, AABB(card.pin_plus_point - pin_size * 0.5, pin_size), nearest)
			if pin_hit >= 0:
				nearest = pin_hit
				_pin_distance = pin_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_pin_plus = true
				_hit_pin_mark = -1
		if card.hidden_chip != null and card.hidden_chip.visible:
			var chip_size := Vector3(card.hidden_chip_size.x, card.hidden_chip_size.y, 0.006)
			var chip_hit := _box_distance(card_origin, card_direction, AABB(card.hidden_chip_point - chip_size * 0.5, chip_size), nearest)
			if chip_hit >= 0:
				nearest = chip_hit
				_pin_distance = chip_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_pin_plus = false
				_hit_pin_mark = -1
				_hit_hidden_chip = true
		# A rack's plus, else its list (D-143), beside the card.
		if card.rack_rect.has_volume():
			var plus_box := AABB(card.rack_plus_point - Vector3(0.008, 0.008, 0.006), Vector3(0.016, 0.016, 0.012))
			var plus_hit := _box_distance(card_origin, card_direction, plus_box, nearest)
			var rack_hit := _box_distance(card_origin, card_direction, card.rack_rect, nearest) if plus_hit < 0 else -1.0
			if plus_hit >= 0 or rack_hit >= 0:
				nearest = plus_hit if plus_hit >= 0 else rack_hit
				_hit_id = card.id
				_hit_port = -1
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_rack_card = card.id
				_hit_rack_plus = plus_hit >= 0
				_hit_rack = plus_hit < 0
		for index: int in card.inputs.size():
			var center := card.inputs[index]
			var hit := _port_distance(card_origin, card_direction, center, card.ports[index].scale, nearest)
			if hit < 0: continue
			var score := (card_origin + card_direction * hit - center).length_squared()
			if hit < nearest or score < proximity:
				nearest = hit
				proximity = score
				_hit_id = card.id
				_hit_port = index
				_hit_input = true
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_height = (card_origin + card_direction * hit - center).y / ((PORT_RADIUS + PORT_HIT_MARGIN) * card.ports[index].scale.y)
		for index: int in card.outputs.size():
			var center := card.outputs[index]
			var hit := _port_distance(card_origin, card_direction, center, card.ports[card.inputs.size() + index].scale, nearest)
			if hit < 0: continue
			var score := (card_origin + card_direction * hit - center).length_squared()
			if hit < nearest or score < proximity:
				nearest = hit
				proximity = score
				_hit_id = card.id
				_hit_port = index
				_hit_input = false
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_height = (card_origin + card_direction * hit - center).y / ((PORT_RADIUS + PORT_HIT_MARGIN) * card.ports[card.inputs.size() + index].scale.y)
		# An input's × (D-137) lies on the face beside its port, which bulges over the face:
		# as a token on the face, it wins over the port and the face.
		for index: int in card.pin_marks.size():
			var mark := card.pin_marks[index]
			if mark == null or not mark.visible: continue
			var mark_size := Vector3.ONE * PIN_MARK_SIZE * mark.scale.x
			var mark_hit := _box_distance(card_origin, card_direction, AABB(mark.position - mark_size * 0.5, mark_size), nearest + 0.02)
			if mark_hit < 0: continue
			nearest = minf(mark_hit, nearest)
			_pin_distance = nearest
			_hit_id = card.id
			_hit_port = -1
			_hit_input = false
			_hit_plus = false
			_hit_delete = false
			_hit_swap = false
			_hit_copy = false
			_hit_pin_plus = false
			_hit_pin_mark = index
			_hit_hidden_chip = false
		for index: int in card.sockets.size():
			var socket := card.sockets[index]
			var hit := -1.0
			if socket.kind in [FINISHED, SOURCE, VARIABLE]:
				hit = _port_distance(card_origin, card_direction, socket.center, socket.visual.scale, nearest)
				if hit < 0: continue
				var score := (card_origin + card_direction * hit - socket.center).length_squared()
				if not (hit < nearest or score < proximity): continue
				proximity = score
			else:
				# While a wire is drawn tokens and names give way to the ports under them.
				if _compatible_type >= 0: continue
				# A Riser tag's plate is tried after all the nodes, below.
				if _faces_user and socket.visual.has_meta(XRERiserTags.BOARD): continue
				var size := socket.size * (socket.visual.scale.x / socket.base_scale.x) + Vector3.ONE * 0.004
				# A token on the face wins over the face it lies on.
				hit = _box_distance(card_origin, card_direction, AABB(socket.center - size * 0.5, size), nearest + 0.02)
				if hit < 0: continue
			nearest = minf(hit, nearest)
			_hit_id = card.id
			_hit_socket = index
			_hit_port = socket.port if socket.kind == FINISHED else -1
			_hit_input = false
			_hit_finished = socket.kind == FINISHED
			_hit_plus = false
			_hit_delete = false
			_hit_swap = false
			_hit_copy = false
		# The ray anywhere in a pin's half-row shows its × or eye (D-140): on its
		# name too, on the way from the port to the ×.
		if _hit_id == card.id and not card.pin_marks.is_empty():
			var row := _pin_row(card, card_origin + card_direction * nearest)
			if row >= 0:
				_hit_pin_row = row
				_pin_row_card = card.id
		# The air between an archetype's buttons and between them and its card keeps
		# the card under the ray, so its buttons don't hide on the way to one (D-114).
		if _hit_id != card.id and _style == XREFeatureSettings.ARCHETYPES and card.trash.visible:
			var reach := AABB(card.trash_point - trash_size * 0.5, trash_size)
			if card.swap != null: reach = reach.merge(AABB(card.swap_point - Vector3.ONE * SWAP_SIZE * 0.5, Vector3.ONE * SWAP_SIZE))
			if card.copy != null:
				var copy_size := Vector3.ONE * PLUS_RADIUS * card.copy.scale.x * 2.0
				reach = reach.merge(AABB(card.copy_point - copy_size * 0.5, copy_size))
			if card.open != null:
				var open_size := Vector3.ONE * PLUS_RADIUS * card.open.scale.x * 2.0
				reach = reach.merge(AABB(card.open_point - open_size * 0.5, open_size))
			if card.riser != null:
				# A Riser node's buttons stand over it however it is turned: the air between both and down to its middle.
				if not card.plus_faces.is_empty(): reach = reach.merge(AABB(card.plus_point - trash_size * 0.5, trash_size))
				reach = reach.expand(card.bounds.get_center())
			else:
				# Down into the card: a sign's outline leaves air under its corner.
				var floor_y := card.bounds.get_center().y if not card.outline.is_empty() else card.bounds.end.y
				reach = reach.expand(Vector3(reach.position.x, floor_y, reach.position.z))
			var gap := _box_distance(card_origin, card_direction, reach, nearest)
			# The air down to a variadic operator's plus under it too (D-137).
			if gap < 0 and card.pin_plus != null and card.pin_plus.visible:
				var pin_size := Vector3.ONE * PLUS_RADIUS * card.pin_plus.scale.x * 2.0
				var below := AABB(card.pin_plus_point - pin_size * 0.5, pin_size)
				below = below.expand(Vector3(below.position.x, card.bounds.get_center().y if not card.outline.is_empty() else card.bounds.position.y, below.position.z))
				gap = _box_distance(card_origin, card_direction, below, nearest)
			if gap >= 0:
				nearest = gap
				_hit_id = card.id
				_hit_port = -1
				_hit_input = false
				_hit_socket = -1
				_hit_finished = false
				_hit_plus = false
				_hit_delete = false
				_hit_swap = false
				_hit_copy = false
				_hit_pin_plus = false
				_hit_pin_mark = -1
	if _faces_user and riser(): nearest = _intersect_tags(inverse, local_origin, local_direction, maximum, nearest)
	# A wire in front of a card's face takes the ray from it; ports, sockets and
	# the cards' buttons keep it. Not while a wire is drawn: it ends on ports.
	var drawing := _preview.visible or _compatible_type >= 0
	# A pin's button keeps the ray only if nothing nearer took it after (D-137).
	if (_hit_pin_plus or _hit_pin_mark >= 0 or _hit_hidden_chip) and (not is_equal_approx(_pin_distance, nearest) or _hit_port >= 0 or _hit_socket >= 0):
		_hit_pin_plus = false
		_hit_pin_mark = -1
		_hit_hidden_chip = false
	if (_hit_open or _hit_pure) and (not is_equal_approx(_button_distance, nearest) or _hit_port >= 0 or _hit_socket >= 0):
		_hit_open = false
		_hit_pure = false
	var on_pin := _hit_pin_plus or _hit_pin_mark >= 0 or _hit_hidden_chip or _hit_open or _hit_pure
	if _bends_shown and not drawing and _hit_port < 0 and _hit_socket < 0 and not _hit_plus and not _hit_delete and not _hit_copy and not on_pin:
		var wire_hit := _intersect_wires(local_origin, local_direction, nearest)
		if wire_hit >= 0:
			nearest = wire_hit
			_hit_id = -1
	if _boxes.visible:
		var box := _boxes.intersect_ray(local_origin, local_direction, nearest)
		if box >= 0:
			nearest = box
			_hit_box = true
			_hit_id = -1
			_hit_port = -1
			_hit_socket = -1
			_hit_plus = false
			_hit_delete = false
			_hit_swap = false
			_hit_copy = false
			_hit_open = false
			_hit_pure = false
			_hit_pin_plus = false
			_hit_pin_mark = -1
			_hit_hidden_chip = false
			_hit_wire = -1
			_hit_bend = -1
			return nearest
	if _hit_port >= 0 and _hit_finished:
		# Finished picks the wire of output 0 only while it leaves Finished.
		var card := _find_card(_hit_id)
		if card != null and card.waits:
			var edges := port_edges(_hit_id, 0, false)
			if not edges.is_empty(): _hit_edge = edges[0]
		return nearest
	if _hit_port >= 0 and _hit_socket < 0 and not _hit_input and _hit_port == 0:
		var card := _find_card(_hit_id)
		if card != null and card.finished >= 0 and card.waits:
			# Then has no wire while the wire leaves Finished.
			return nearest
	if _hit_port >= 0:
		var edges := port_edges(_hit_id, _hit_port, _hit_input)
		if not edges.is_empty():
			# Bands from the port's top down, one per wire.
			var band := floori((1.0 - clampf(_hit_height, -1.0, 1.0)) * 0.5 * edges.size())
			_hit_edge = edges[clampi(band, 0, edges.size() - 1)]
	return nearest if _hit_id >= 0 or _hit_wire >= 0 else -1.0


## The nearest plate of a Riser tag the ray (in the canvas's space) is on, no farther than [param nearest] and
## [constant XRERiserTags.OVER] more: the plate is drawn over what lies just before it, so it is picked over
## it, and the ray ends on it, in the air before it never (D-192, the author, 2026-12-07). Returns the ray's
## distance, [param nearest] if none; notes the connector the tag names, or the value it holds.
func _intersect_tags(inverse: Transform3D, local_origin: Vector3, local_direction: Vector3, maximum: float, nearest: float) -> float:
	var tag_nearest := INF
	# A button just before a plate keeps the ray; a node's body, the air it leaves and its ports do not: the plate
	# is drawn over them, a port's sphere reaches it.
	var specific := _hit_plus or _hit_delete or _hit_swap or _hit_copy or _hit_open or _hit_pure \
			or _hit_pin_plus or _hit_pin_mark >= 0 or _hit_hidden_chip or _hit_rack or _hit_rack_plus
	var reach := nearest if specific else minf(nearest + XRERiserTags.OVER, maximum)
	for card: Card in _cards:
		if card.faded or card.level > 0 or card.riser == null or not card.riser.connectors: continue
		var card_inverse := card.node.transform.affine_inverse()
		var card_origin := card_inverse * local_origin
		var card_direction := card_inverse.basis * local_direction
		if not card.reach_known: _measure_reach(card)
		if card.reach.intersects_ray(card_origin, card_direction) == null: continue
		var to_card := card_inverse * inverse
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.board == null or pin.index < 0 or not pin.flag.visible: continue
			var holds := pin.socket != null and pin.socket.visual == pin.board
			# While a wire is drawn a tag's value gives way to the ports under it.
			if holds and _compatible_type >= 0: continue
			var hit := _tag_distance(pin.board, to_card, card_origin, card_direction, reach)
			if hit < 0 or hit >= tag_nearest: continue
			tag_nearest = hit
			nearest = hit
			_hit_id = card.id
			_hit_rack = false
			_hit_rack_plus = false
			_hit_pin_row = -1
			_pin_row_card = -1
			_hit_plus = false
			_hit_delete = false
			_hit_swap = false
			_hit_copy = false
			_hit_open = false
			_hit_pure = false
			_hit_pin_plus = false
			_hit_pin_mark = -1
			_hit_hidden_chip = false
			_hit_height = 0.0
			if holds:
				_hit_socket = card.sockets.find(pin.socket)
				_hit_port = pin.socket.port if pin.socket.kind == FINISHED else -1
				_hit_input = false
				_hit_finished = pin.socket.kind == FINISHED
			else:
				_hit_socket = -1
				_hit_port = pin.index
				_hit_input = pin.input
				_hit_finished = false
	return nearest


## Notes [member Card.reach]: the box of all that [method intersect_ray] tries of
## [param card], at the largest scale a hover or a compatible wire gives it, shown
## or not, for the rays to miss it cheaply (D-158). Every layout that moves those
## parts after [method rebuild] marks it stale.
func _measure_reach(card: Card) -> void:
	var reach := card.bounds
	var plus := PLUS_RADIUS * HOVER_SCALE
	var port := (PORT_RADIUS + PORT_HIT_MARGIN + PORT_DEPTH) * HOVER_SCALE
	if not card.plus_faces.is_empty(): reach = reach.merge(_cube(card.plus_point, plus))
	reach = reach.merge(_cube(card.trash_point, plus * TRASH_SCALE))
	if card.swap != null: reach = reach.merge(_cube(card.swap_point, SWAP_SIZE * 0.5))
	if card.copy != null: reach = reach.merge(_cube(card.copy_point, plus))
	if card.open != null: reach = reach.merge(_cube(card.open_point, plus))
	if card.pure_switch != null: reach = reach.merge(_pure_box(card).grow(0.02))
	if card.pin_plus != null: reach = reach.merge(_cube(card.pin_plus_point, plus))
	if card.hidden_chip != null: reach = reach.merge(AABB(card.hidden_chip_point - Vector3(card.hidden_chip_size.x, card.hidden_chip_size.y, 0.006) * 0.5, Vector3(card.hidden_chip_size.x, card.hidden_chip_size.y, 0.006)))
	if card.rack_rect.has_volume(): reach = reach.merge(card.rack_rect).merge(_cube(card.rack_plus_point, 0.008))
	for center: Vector3 in card.inputs: reach = reach.merge(_cube(center, port))
	for center: Vector3 in card.outputs: reach = reach.merge(_cube(center, port))
	for mark: Node3D in card.pin_marks:
		if mark != null: reach = reach.merge(_cube(mark.position, PIN_MARK_SIZE * HOVER_SCALE * 0.5))
	for socket: Socket in card.sockets:
		reach = reach.merge(_cube(socket.center, port * absf(socket.base_scale.x)))
		var half := socket.size.abs() * HOVER_SCALE * 0.5 + Vector3.ONE * 0.002
		reach = reach.merge(AABB(socket.center - half, half * 2.0))
	# A Riser tag's plate stands off its node, as far as it is wide, turned any way.
	if card.riser != null:
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.board != null: reach = reach.merge(_cube(_tag_center(pin.board), (pin.board.get_meta(&"size") as Vector2).x * 0.5 * HOVER_SCALE + TAG_HIT_MARGIN))
	card.reach = reach.grow(0.01)
	card.reach_known = true


## The box [param half] each way around [param center].
static func _cube(center: Vector3, half: float) -> AABB:
	return AABB(center - Vector3.ONE * half, Vector3.ONE * half * 2.0)


## The nearest wire or knot the ray passes within [constant WIRE_HIT_RADIUS] or
## [constant KNOT_HIT_RADIUS] of, nearer than [param maximum], in the canvas's
## space (D-081); -1 for none. Each tube's bounds sort out the wires far from
## the ray first. A knot on the wire the ray is on wins over its tube.
func _intersect_wires(origin: Vector3, direction: Vector3, maximum: float) -> float:
	if _native_wires:
		# The same search in one native call (D-169).
		var hit := _wire_picker.pick(_wires, _variable_links, _scene_links, origin, direction, maximum, WIRE_HIT_RADIUS, KNOT_HIT_RADIUS)
		if _wire_picker.get_edge() >= 0:
			_hit_wire = _wire_picker.get_edge()
			_hit_bend = _wire_picker.get_bend()
			_hit_piece = _wire_picker.get_piece()
			_hit_wire_point = _wire_picker.get_point()
		return hit
	var nearest := _intersect_tubes(_wires, origin, direction, maximum)
	nearest = _intersect_tubes(_variable_links, origin, direction, nearest)
	nearest = _intersect_tubes(_scene_links, origin, direction, nearest)
	var reach := minf(nearest + KNOT_HIT_RADIUS * 2.0, maximum) if _hit_wire >= 0 else maximum
	var knot_hit := _intersect_knots(_wires, origin, direction, reach, INF)
	knot_hit = _intersect_knots(_variable_links, origin, direction, reach, knot_hit)
	knot_hit = _intersect_knots(_scene_links, origin, direction, reach, knot_hit)
	if knot_hit < INF: return knot_hit
	return nearest if _hit_wire >= 0 else -1.0


## The nearest tube of [param wires] the ray passes near, nearer than
## [param nearest], which is returned if none is: it notes what it hits.
func _intersect_tubes(wires: Array[Wire], origin: Vector3, direction: Vector3, nearest: float) -> float:
	for wire: Wire in wires:
		if not wire.mesh.visible or wire.lod >= 2: continue
		for index: int in wire.pieces.size():
			var piece := wire.pieces[index]
			if _box_distance(origin, direction, piece.custom_aabb.grow(WIRE_HIT_RADIUS), nearest) < 0: continue
			var from := piece.get_point(0)
			for sample: int in range(1, piece.get_point_count()):
				var to := piece.get_point(sample)
				var closest := _ray_segment(origin, direction, from, to)
				var on_wire := from.lerp(to, closest.y)
				if closest.x < nearest and (origin + direction * closest.x).distance_squared_to(on_wire) <= WIRE_HIT_RADIUS * WIRE_HIT_RADIUS:
					nearest = closest.x
					_hit_wire = wire.edge
					_hit_piece = index
					_hit_wire_point = on_wire
				from = to
	return nearest


## The nearest knot of [param wires] the ray passes near, no farther than
## [param reach] and nearer than [param nearest], which is returned if none is.
func _intersect_knots(wires: Array[Wire], origin: Vector3, direction: Vector3, reach: float, nearest: float) -> float:
	for wire: Wire in wires:
		if not wire.mesh.visible or wire.lod >= 2: continue
		for index: int in wire.knots.size():
			var center := wire.bends[index]
			var along := maxf((center - origin).dot(direction) / direction.length_squared(), 0.0)
			var radius := KNOT_HIT_RADIUS * wire.knots[index].scale.x
			if along > reach or along >= nearest or (origin + direction * along).distance_squared_to(center) > radius * radius: continue
			nearest = along
			_hit_wire = wire.edge
			_hit_bend = index
			_hit_piece = index
			_hit_wire_point = center
	return nearest


## Where the ray from [param origin] along [param direction] passes nearest to
## the segment from [param a] to [param b]: the ray's parameter, not behind its
## origin, and the segment's, 0 at [param a] to 1 at [param b].
static func _ray_segment(origin: Vector3, direction: Vector3, a: Vector3, b: Vector3) -> Vector2:
	var along := b - a
	var offset := a - origin
	var dd := direction.dot(direction)
	var du := direction.dot(along)
	var uu := along.dot(along)
	var dw := direction.dot(offset)
	var uw := along.dot(offset)
	var denominator := dd * uu - du * du
	var s := clampf((dw * du - uw * dd) / denominator, 0.0, 1.0) if denominator > 1e-12 else 0.0
	var t := (dw + s * du) / dd
	if t < 0.0:
		# The segment lies behind the origin: its point nearest the origin.
		t = 0.0
		s = clampf(-uw / uu, 0.0, 1.0) if uu > 1e-12 else 0.0
	return Vector2(t, s)


static func _box_distance(origin: Vector3, direction: Vector3, bounds: AABB, maximum: float) -> float:
	var near := 0.0
	var far := maximum
	var end := bounds.end
	for axis: int in 3:
		if absf(direction[axis]) < 0.000001:
			if origin[axis] < bounds.position[axis] or origin[axis] > end[axis]: return -1.0
			continue
		var first := (bounds.position[axis] - origin[axis]) / direction[axis]
		var second := (end[axis] - origin[axis]) / direction[axis]
		near = maxf(near, minf(first, second))
		far = minf(far, maxf(first, second))
		if near > far: return -1.0
	return near


## Where the ray meets the plate of Riser tag [param board] ([method XRERiserTags.hit]), the ray in the space
## [param to_card] takes the canvas's global space to; a little past the plate's edge counts.
func _tag_distance(board: Node3D, to_card: Transform3D, origin: Vector3, direction: Vector3, maximum: float) -> float:
	var size: Vector2 = board.get_meta(&"size")
	var up := (to_card.basis * Vector3.UP).normalized()
	return XRERiserTags.hit(origin, direction, _tag_center(board), to_card * _head_position, up, size * (0.5 * board.scale.x) + Vector2.ONE * TAG_HIT_MARGIN, maximum)


## The middle of Riser tag [param board] in its node's space: its holder under its pin, which is under the node.
static func _tag_center(board: Node3D) -> Vector3:
	var holder := board.get_parent() as Node3D
	var pin := holder.get_parent() as Node3D
	return pin.transform * (holder.transform * board.position)


func _port_distance(origin: Vector3, direction: Vector3, center: Vector3, scale: Vector3, maximum: float) -> float:
	# A port on the edge is round too, seen from every side (D-115), as a Riser pin's end is.
	if _port_display == XREFeatureSettings.SPHERE or _pins == XREFeatureSettings.EDGE or riser():
		# The sphere and the same margin as a disc's around it.
		var radius := (PORT_RADIUS + PORT_HIT_MARGIN) * scale.x
		var along := (center - origin).dot(direction) / direction.length_squared()
		var off := (origin + direction * along).distance_squared_to(center)
		if off > radius * radius: return -1.0
		var depth := sqrt((radius * radius - off) / direction.length_squared())
		var near := along - depth if along - depth >= 0.0 else along + depth
		return near if near >= 0.0 and near <= maximum else -1.0
	if absf(direction.z) < 0.000001: return -1.0
	var z := PORT_DEPTH * scale.z * (1 if direction.z < 0 else -1)
	var distance := (center.z + z - origin.z) / direction.z
	if distance < 0 or distance > maximum: return -1.0
	var point := origin + direction * distance - center
	return distance if Vector2(point.x / scale.x, point.y / scale.y).length() <= PORT_RADIUS + PORT_HIT_MARGIN else -1.0


## Grip near a card uses its oriented body, independently of its front-facing ray.
func intersect_touch(point: Vector3) -> int:
	if not is_visible_in_tree(): return -1
	var nearest := INF
	var id := -1
	for card: Card in _cards:
		var local := card.node.to_local(point)
		var closest := local.clamp(card.bounds.position, card.bounds.end)
		var distance := card.node.to_global(closest).distance_squared_to(point)
		if distance <= TOUCH_RADIUS * TOUCH_RADIUS and distance < nearest:
			nearest = distance
			id = card.id
	return id


## Block ID from the last successful ray intersection.
func get_hit_id() -> int:
	return _hit_id


## Index of the socket the last ray hit on its card ([constant TOKEN] and the others), or -1.
func get_hit_socket() -> int:
	return _hit_socket


## The color of what the last ray hit, for the pipette (D-065): a color
## token's or a box's color, else the token's, the port's or the box's type
## color, the plus's or the trash's own, the card's face. Null for nothing.
func get_hit_color() -> Variant:
	if _hit_box: return _boxes.get_hit_color()
	var card := _find_card(_hit_id)
	if card == null: return null
	if _hit_socket >= 0 and _hit_socket < card.sockets.size():
		var socket := card.sockets[_hit_socket]
		if socket.value is Color: return socket.value
		return MEMBER_COLOR if socket.kind == MEMBER else type_color(socket.type)
	if _hit_port >= 0: return type_color(card.input_types[_hit_port] if _hit_input else card.output_types[_hit_port])
	if _hit_plus: return Color.WHITE
	if _hit_delete: return (_trash_material as BaseMaterial3D).albedo_color
	if _hit_copy: return COPY_COLOR
	return (card.normal as ShaderMaterial).get_shader_parameter(&"face_tint")


## Kind of the socket the last ray hit, or -1.
func get_hit_socket_kind() -> int:
	var card := _find_card(_hit_id)
	return card.sockets[_hit_socket].kind if card != null and _hit_socket >= 0 and _hit_socket < card.sockets.size() else -1


## Parameter of the socket the last ray hit, or empty.
func get_hit_socket_key() -> String:
	var card := _find_card(_hit_id)
	return card.sockets[_hit_socket].key if card != null and _hit_socket >= 0 and _hit_socket < card.sockets.size() else ""


## Whether the last ray hit Play Animation's Finished output; its port is then 0.
func get_hit_finished() -> bool:
	return _hit_finished


## Whether the last ray hit a variable's box ([method get_boxes]).
func get_hit_box() -> bool:
	return _hit_box


## The variables' boxes.
func get_boxes() -> XREBlueprintBoxes:
	return _boxes


## Whether output 0 of block [param id] leaves Finished: the block waits.
func is_waiting(id: int) -> bool:
	var card := _find_card(id)
	return card != null and card.finished >= 0 and card.waits


## Whether block [param id] shows a Finished output.
func has_finished(id: int) -> bool:
	var card := _find_card(id)
	return card != null and card.finished >= 0


## The keys of the token sockets of block [param id], squares too.
func token_keys(id: int) -> Array[String]:
	var keys: Array[String] = []
	var card := _find_card(id)
	if card == null: return keys
	for socket: Socket in card.sockets:
		if socket.kind in [TOKEN, SQUARE]: keys.append(socket.key)
	return keys


## The value the token of [param key] on block [param id] shows.
func token_value(id: int, key: String) -> Variant:
	var socket := _socket(id, key)
	return socket.value if socket != null else null


## Whether the token of [param key] on block [param id] is under a wire.
func is_token_wired(id: int, key: String) -> bool:
	var socket := _socket(id, key)
	return socket != null and socket.wired


## Shows [param value] on the token of [param key] while it is turned, without editing the graph.
## Hides the token of [param key] on block [param id] while it is carried away (D-058);
## the next rebuild shows the socket as the graph has it.
func hide_token(id: int, key: String, hidden: bool = true) -> void:
	_pick_version += 1
	var socket := _socket(id, key)
	if socket != null and socket.visual != null: socket.visual.visible = not hidden
	_merge_ids(id, -1)


## Shows [param value] on the token of [param key] on block [param id] until
## the next rebuild, as [param shown] says if given (an expression, D-063).
func preview_token(id: int, key: String, value: Variant, shown: String = "") -> void:
	_pick_version += 1
	var socket := _socket(id, key)
	if socket != null and socket.text != null:
		socket.text.text = shown if not shown.is_empty() else XREBlueprintTokens.text(value, key)
		# A Riser token says its value on its back too.
		if socket.text.has_meta(&"back"): (socket.text.get_meta(&"back") as Label3D).text = socket.text.text
	_merge_ids(id, -1)


## The global transform of the token of [param key] on block [param id].
func token_transform(id: int, key: String) -> Transform3D:
	var card := _find_card(id)
	var socket := _socket(id, key)
	if card == null or socket == null: return global_transform
	return global_transform * card.node.transform * Transform3D(Basis.IDENTITY, socket.center)


## Where socket [param kind] of block [param id] is, in the canvas's space; the card's center if it has none.
func socket_position(id: int, kind: int) -> Vector3:
	var card := _find_card(id)
	if card == null: return Vector3.ZERO
	for socket: Socket in card.sockets:
		if socket.kind == kind: return card.node.transform * socket.center
	return card.node.position


## Grows the socket under a hand's ray: index [param socket] on block [param id], -1 for none.
func hover_socket(id: int, socket: int, right: bool) -> void:
	var key := Vector2i(id, socket)
	if key == (_socket_right if right else _socket_left): return
	_pick_version += 1
	var before := _socket_right if right else _socket_left
	if right: _socket_right = key
	else: _socket_left = key
	for card: Card in _cards:
		for index: int in card.sockets.size():
			var hovered := Vector2i(card.id, index) == _socket_right or Vector2i(card.id, index) == _socket_left
			var item := card.sockets[index]
			if item.kind in [FINISHED, SOURCE, VARIABLE]: item.visual.scale = item.base_scale * (HOVER_SCALE if hovered else 1.0)
			# The member in a header doesn't grow over its verb: it changes colour (D-110),
			# staying dark on a card out of focus (D-114).
			elif item.visual.name == "Member" and item.visual is Label3D: XREBlueprintFocus.recolor(item.visual as Label3D, MEMBER_HOVER if hovered else MEMBER_COLOR)
			else: item.visual.scale = item.base_scale * (SOCKET_HOVER if hovered else 1.0)
	# A tag with a token under a ray is outlined as one on a port is.
	for card: Card in _cards:
		if (card.id == before.x or card.id == key.x) and card.riser != null and card.riser.connectors: _light_tags(card)
	_merge_ids(before.x, key.x)
	# The wire of a Variable socket under a ray thickens, as a port's does (D-061).
	_paint_links()


## Whether socket [param socket] of block [param id] is under a hand's ray.
func is_socket_hovered(id: int, socket: int) -> bool:
	return Vector2i(id, socket) == _socket_right or Vector2i(id, socket) == _socket_left


func _socket(id: int, key: String) -> Socket:
	var card := _find_card(id)
	if card == null: return null
	for socket: Socket in card.sockets:
		if socket.kind in [TOKEN, SQUARE] and socket.key == key: return socket
	return null


## Port index from the last intersection, or -1 for the card body.
func get_hit_port() -> int:
	return _hit_port


## Whether the last intersected port was an input.
func get_hit_input() -> bool:
	return _hit_input


## Whether the last ray hit the card's add-block button.
func get_hit_plus() -> bool:
	return _hit_plus


## Whether the last ray hit the card's delete action.
func get_hit_delete() -> bool:
	return _hit_delete


## Where the plus of card [param id] is, global, shown or not: where the
## block menu's suggestions or ring open from it (D-093).
func plus_position(id: int) -> Vector3:
	var card := _find_card(id)
	if card == null: return global_position
	return card.node.global_transform * card.plus_point


## Whether the last ray hit the card's copy button (D-093).
func get_hit_copy() -> bool:
	return _hit_copy


## Whether the last ray hit a function call's open button (docs/blueprint_functions.md).
func get_hit_open() -> bool:
	return _hit_open


## Whether the last ray hit an Entry's pure switch (docs/blueprint_functions.md).
func get_hit_pure() -> bool:
	return _hit_pure


## Cached endpoint position in workspace coordinates.
func port_position(id: int, port: int, input: bool) -> Vector3:
	var card := _find_card(id)
	if card == null: return Vector3.ZERO
	return _port_position(card, port, input)


## A wire leaves a disc from its face — the back one with its pins there — and
## a sphere or a port on the edge from its center; Play Animation's output 0
## leaves Finished while it waits (D-052, D-115).
func _port_position(card: Card, port: int, input: bool, finished: int = -1) -> Vector3:
	if not input and port == 0 and card.finished >= 0 and (card.waits if finished < 0 else finished == 1):
		return card.node.transform * (card.sockets[card.finished].center + Vector3.BACK * PORT_DEPTH)
	var visual := card.ports[port if input else card.inputs.size() + port]
	var center := card.inputs[port] if input else card.outputs[port]
	# A Riser pin's wire leaves the shape on its end.
	if card.riser != null: return card.node.transform * center
	if _port_display == XREFeatureSettings.SPHERE or _pins == XREFeatureSettings.EDGE: return card.node.transform * center
	return card.node.transform * (center + (Vector3.FORWARD if card.pins_back else Vector3.BACK) * PORT_DEPTH * visual.scale.z)


## Wires leave outputs rightwards and enter inputs from the left, as in GraphEdit: the card's
## own sides (D-090), so that a card turned towards the head — seen from the side or from behind
## the graph — sends its wires out of the side its ports are on, not along the graph's horizontal.
## A node with a direction for each port (Graph space Riser) sends port [param port]'s its own way.
func port_direction(id: int, input: bool, port: int = -1) -> Vector3:
	var card := _find_card(id)
	return _port_direction(card, input, port) if card != null else Vector3.ZERO


static func _port_direction(card: Card, input: bool, port: int = -1) -> Vector3:
	var index := port if input else card.inputs.size() + port
	if port >= 0 and index < card.directions.size(): return (card.node.basis * card.directions[index]).normalized()
	return -_side(card) if input else _side(card)


## The card's right, along its rows: the graph's with cuboids, turned with a billboard.
static func _side(card: Card) -> Vector3:
	return card.node.basis.x.normalized() if card != null else Vector3.RIGHT


## The side of the card its ports face; back edges loop out this way.
static func _front(card: Card) -> Vector3:
	return card.node.basis.z.normalized() if card != null else Vector3.ZERO


## Reflected type of an existing endpoint.
func port_type(id: int, port: int, input: bool) -> int:
	var card := _find_card(id)
	if card == null: return -1
	return card.input_types[port] if input else card.output_types[port]


## Whether a cached endpoint still exists after reflection or undo.
func has_port(id: int, port: int, input: bool) -> bool:
	var card := _find_card(id)
	return card != null and port >= 0 and port < (card.inputs.size() if input else card.outputs.size())


## A connection preview uses the same pooled geometry as permanent wires. A
## wire from Play Animation's output 0 leaves Finished with [param finished] 1,
## Then with 0, and where its wire is with -1.
func show_connection(id: int, port: int, input: bool, end: Vector3, end_id: int = -1, end_port: int = -1, end_input: bool = false, finished: int = -1) -> void:
	_pick_version += 1
	# Over a port the preview snaps to it; elsewhere its end follows the ray freely.
	var direction := Vector3.ZERO
	if end_id >= 0 and end_port >= 0:
		end = port_position(end_id, end_port, end_input)
		direction = port_direction(end_id, end_input, end_port)
	var card := _find_card(id)
	if card == null: return
	_preview.update_curve(_port_position(card, port, input, finished), port_direction(id, input, port), end, direction, _front(card))
	_preview.visible = true


## A preview from socket [param kind] of card [param id] — Source or Variable — to [param end], in the canvas's space.
func show_socket_link(id: int, kind: int, end: Vector3) -> void:
	_pick_version += 1
	var card := _find_card(id)
	if card == null: return
	for socket: Socket in card.sockets:
		if socket.kind == kind:
			_preview.update_curve(card.node.transform * socket.center, -_side(card), end, Vector3.ZERO, _front(card))
			_preview.visible = true
			return


## Clears preview geometry and compatibility emphasis.
func hide_connection() -> void:
	_pick_version += 1
	_preview.visible = false
	# The pins a wire turned to the hand go back to their wires.
	if _reaching >= 0: reach_pins(-1, Vector3.ZERO, false)
	highlight_ports(-1, false)


## Updates existing mesh transforms after a card preview; creates no geometry.
func update_wires() -> void:
	_pick_version += 1
	for wire: Wire in _wires: _update_wire(wire)
	for link: Wire in _variable_links: _update_variable_link(link)
	_lay_arrows()


## Whether arrowheads run along their wires, and so are laid every frame (D-115).
func _runs_arrows() -> bool:
	return _exec_arrows == XREFeatureSettings.RUNNING or _data_arrows == XREFeatureSettings.RUNNING


## Puts the wires' arrowheads along them as Execution arrows and Data arrows say
## (D-115): along the flow — from an output to its input, from a box to the
## input it feeds and from a Set to the box it writes, from an object to its
## Target —, filled cones or open ones turned about their wire to the head. Allocates nothing.
func _lay_arrows() -> void:
	var layer := _arrows_open if _open_arrows else _arrows_filled
	var other := _arrows_filled if _open_arrows else _arrows_open
	other.multimesh.visible_instance_count = 0
	other.visible = false
	var count := 0
	if _exec_arrows != XREFeatureSettings.OFF or _data_arrows != XREFeatureSettings.OFF:
		var head := to_local(_head_position) if is_inside_tree() else _head_position
		if _native_arrows:
			var listed := 0
			for wire: Wire in _wires:
				listed = _list_arrows(wire, wire.from != null and wire.from.output_types[wire.from_port] == XREBlueprintGraph.EXEC, true, listed)
			for link: Wire in _variable_links: listed = _list_arrows(link, false, link.writes, listed)
			for link: Wire in _scene_links: listed = _list_arrows(link, false, false, listed)
			count = _arrows_native.lay(_arrow_pieces, listed, _arrow_specs, _arrow_sizes, _arrow_colors, head, _arrow_clock, _open_arrows, layer.multimesh.get_rid())
		else:
			for wire: Wire in _wires:
				var execution := wire.from != null and wire.from.output_types[wire.from_port] == XREBlueprintGraph.EXEC
				count = _arrows_on(layer.multimesh, wire, execution, true, head, count)
			for link: Wire in _variable_links: count = _arrows_on(layer.multimesh, link, false, link.writes, head, count)
			for link: Wire in _scene_links: count = _arrows_on(layer.multimesh, link, false, false, head, count)
	layer.multimesh.visible_instance_count = count
	layer.visible = count > 0


## Lists [param wire]'s tubes for [XREGraphArrows] from entry [param listed] on, as [method _arrows_on] lays
## them; the count after them. Grows the lists only when they are full.
func _list_arrows(wire: Wire, execution: bool, forward: bool, listed: int) -> int:
	var mode := _exec_arrows if execution else _data_arrows
	if mode == XREFeatureSettings.OFF or not wire.mesh.visible or wire.lod > 0: return listed
	var code := XREGraphArrows.MODE_AT_END if mode == XREFeatureSettings.AT_END \
			else XREGraphArrows.MODE_RUNNING if mode == XREFeatureSettings.RUNNING else XREGraphArrows.MODE_CHEVRONS
	if forward: code |= XREGraphArrows.SPEC_FORWARD
	var size := _arrow_size(execution)
	var color := _arrow_color(wire)
	var end := wire.pieces.size() - 1 if forward else 0
	for index: int in wire.pieces.size():
		if listed >= _arrow_pieces.size():
			var grown := maxi(64, _arrow_pieces.size() * 2)
			_arrow_pieces.resize(grown)
			_arrow_specs.resize(grown)
			_arrow_sizes.resize(grown)
			_arrow_colors.resize(grown)
		_arrow_pieces[listed] = wire.pieces[index]
		_arrow_specs[listed] = code | (XREGraphArrows.SPEC_END_PIECE if index == end else 0)
		_arrow_sizes[listed] = size
		_arrow_colors[listed] = color
		listed += 1
	return listed


## Graph drawing (D-168): [param merged] draws each card's ports as one mesh of each look, else each by
## itself as before. Returns whether it changed.
func set_merging(merged: bool) -> bool:
	return set_merge_mode(XREFeatureSettings.MERGED if merged else XREFeatureSettings.PER_NODE)


## Graph drawing (D-168, D-170) as a value of [constant XREFeatureSettings.GRAPH_DRAWING]: Per node, Merged
## (the ports) or Card merged (every flat part of a card with a material a merge takes, faces too, merged
## again when anything under the card changes). Returns whether it changed.
func set_merge_mode(mode: StringName) -> bool:
	_asked_merge = mode
	return _apply_merge_mode(XREFeatureSettings.CARD_MERGED if riser() else mode)


func _apply_merge_mode(mode: StringName) -> bool:
	_pick_version += 1
	var merging := mode != XREFeatureSettings.PER_NODE
	var whole := mode == XREFeatureSettings.CARD_MERGED
	if merging == _merging and whole == _merge_whole: return false
	if whole != _merge_whole:
		# Another set of parts: start each card's merge again.
		for card: Card in _cards:
			if card.merge != null:
				card.merge.release()
				card.merge = null
	_merging = merging
	_merge_whole = whole
	XRECardMerge.faces = whole
	for card: Card in _cards: _merge_card(card)
	_flush_tags()
	return true


## Merges [param card]'s ports again as they are now, or gives them back their own drawing without merging.
## Called wherever a port's look, size, place or see-through changes; with Card merged also before each
## frame is drawn for every card whose parts changed since ([method _merge_changed], D-170).
func _merge_card(card: Card) -> void:
	# A held Riser node and its neighbours: merged once without their pins, which draw themselves till the hold
	# is over; their moves merge nothing, only a tag whose text changed merges again.
	var loose := _loose.has(card.id)
	if loose and _loose[card.id]:
		if card.merge != null: card.merge.refresh_boards()
		return
	if loose: _loose[card.id] = true
	if not _merging and not _merge_text and not _detail:
		if card.merge != null:
			card.merge.release()
			card.merge = null
		if _tag_merge != null: _tag_merge.leave(card.id)
		return
	if card.merge == null:
		card.merge = XRECardMerge.new(card.node)
		if _merging and not _merge_whole:
			var parts: Array[GeometryInstance3D] = []
			for port: MeshInstance3D in card.ports:
				if port != null: parts.append(port)
			card.merge.set_parts(parts)
	# A stretched node's body and faces move every frame: all draw themselves, its tags still turn to the eye.
	var stretching := card.id == _stretching
	# A held or stretched node's tags are merged each by itself (D-186): its pins draw alone, but a label can't
	# turn to the eye, nor stand as near it as the plate under it. Before the labels are given out, as these
	# give theirs back.
	var tags: Array[Node3D] = []
	if (loose or stretching) and card.level == 0: tags = _tag_boards(card)
	card.merge.set_boards(tags)
	if _merge_whole:
		_merge_parts.clear()
		if not stretching: _flat_parts(card.node, _merge_parts, loose)
		card.merge.set_parts(_merge_parts.duplicate())
	if _merge_text:
		var labels: Array[Label3D] = []
		if not stretching: _card_labels(card.node, labels, loose)
		card.merge.set_labels(labels)
	if _detail: card.merge.set_hidden(_level_hidden(card))
	# Tag drawing Per graph: a settled node's tags are the graph's; held, stretched or moving, its own.
	var out := _tags_per_graph and card.riser != null and not loose and not stretching and not card.tags_moving
	card.merge.boards_out = out
	card.merge.merge()
	if _tag_merge != null:
		if out: _tag_merge.join(card.id, card.merge, card.node.transform)
		else: _tag_merge.leave(card.id)
	if _watches():
		card.merge.state = XRECardMerge.card_state(card.node, _merge_text)
		if check_merges: card.node.set_meta(&"merge_parts", _part_states(card.node))
	merges += 1


## The boards of the name tags of [param card]'s Riser pins that turn to the eye (D-186).
static func _tag_boards(card: Card) -> Array[Node3D]:
	var boards: Array[Node3D] = []
	if card.riser == null: return boards
	for pin: XREBlueprintRiser.Pin in card.riser.pins:
		if pin.flag == null: continue
		var board := pin.flag.get_node_or_null(^"Board") as Node3D
		if board != null and board.has_meta(XRERiserTags.BOARD): boards.append(board)
	return boards


## Whether cards are merged again whenever anything under them changes (D-170, D-171): Card merged or the text merged.
func _watches() -> bool:
	return _merge_whole or _merge_text or _detail


## Graph text (D-171): [param merged] draws each card's labels as one mesh of glyphs, else each label itself as
## before. Returns whether it changed.
func set_text_merging(merged: bool) -> bool:
	_asked_text = merged
	return _apply_text_merging(merged or riser())


func _apply_text_merging(merged: bool) -> bool:
	_pick_version += 1
	if merged == _merge_text: return false
	for card: Card in _cards:
		if card.merge != null:
			card.merge.release()
			card.merge = null
	_merge_text = merged
	for card: Card in _cards: _merge_card(card)
	_flush_tags()
	return true


## Graph detail (D-172): [param mode] a value of [constant XREFeatureSettings.GRAPH_DETAIL], [param distance] one of
## [constant XREFeatureSettings.DETAIL_DISTANCE]. Full puts every card back as it is at once. Returns whether it changed.
func set_detail(mode: StringName, distance: StringName) -> bool:
	_pick_version += 1
	var detail := mode == XREFeatureSettings.BY_DISTANCE
	var scale := 0.75 if distance == XREFeatureSettings.NEAR else 1.35 if distance == XREFeatureSettings.FAR else 1.0
	if detail == _detail and is_equal_approx(scale, _detail_scale): return false
	var was := _detail
	_detail = detail
	_detail_scale = scale
	if not detail:
		_level_queue.clear()
		for card: Card in _cards:
			card.target_level = 0
			if card.level != 0: _set_level(card, 0)
		if was:
			for card: Card in _cards: _merge_card(card)
		_update_wire_levels()
		_distant_dirty = true
		_rebuild_distant()
		return true
	_levels_now = true
	_update_levels()
	_apply_levels()
	return true


## The level of each card, as detail by distance asks of it now (D-172).
func get_level(id: int) -> int:
	var card := _find_card(id)
	return card.level if card != null else 0


## Applies every level change asked for at once, for the tests and a rebuild.
func settle_levels() -> void:
	_levels_now = true
	_apply_levels()


## Asks each card the level its distance from the last head gives it (D-172), with the hysteresis of
## [constant LEVEL_BACK]; changes go in the queue. A card a hand moves keeps its level; a selected card stays
## at level 2 or nearer, for its frame; a card a wire being drawn may end on is full, for its ports.
func _update_levels() -> void:
	if not _detail: return
	var head := to_local(_head_position)
	var frame := Engine.get_process_frames()
	for card: Card in _cards:
		if card.held_frame >= frame - 1: continue
		var distance := card.node.position.distance_to(head)
		var level := card.level
		# A Riser node's levels come nearer: its flags and values read to about 1 m, its name to 1.2 m.
		var out := RISER_LEVEL_OUT if card.riser != null else LEVEL_OUT
		var back := RISER_LEVEL_BACK if card.riser != null else LEVEL_BACK
		while level < 3 and distance > out[level] * _detail_scale: level += 1
		while level > 0 and distance < back[level - 1] * _detail_scale: level -= 1
		if _selected.has(card.id): level = mini(level, 2)
		if _compatible_type >= 0:
			for index: int in card.ports.size():
				if _compatible(card, index):
					level = 0
					break
		card.target_level = level
		if level != card.level and not _level_queue.has(card): _level_queue.append(card)
	# Far plates turn with the cards only every DISTANT_STEP of the head: each time is a merge of them all.
	if head.distance_squared_to(_distant_head) > DISTANT_STEP * DISTANT_STEP and _cards.any(func(card: Card) -> bool: return card.level == 3): _distant_dirty = true


## Changes the levels of the cards in the queue: a few a frame, nearest detail first; all when [member _levels_now].
func _apply_levels() -> void:
	if not _level_queue.is_empty():
		if _level_queue.size() > 1: _level_queue.sort_custom(func(a: Card, b: Card) -> bool: return a.target_level < b.target_level)
		var count := _level_queue.size() if _levels_now else mini(LEVEL_CHANGES, _level_queue.size())
		for step: int in count:
			var card: Card = _level_queue.pop_front()
			if card == null or not is_instance_valid(card.node) or card.level == card.target_level: continue
			_set_level(card, card.target_level)
		_update_wire_levels()
		_lay_arrows()
		_distant_dirty = true
	_levels_now = false
	if _distant_dirty: _rebuild_distant()


## Shows [param card] at [param level] (D-172): 0 all of it; 1 without what its level 1 doesn't keep
## ([constant LEVEL_KEEPS]); 2 its plate and large title alone; 3 nothing of its own, its plate in the distant mesh.
func _set_level(card: Card, level: int) -> void:
	_pick_version += 1
	level_changes += 1
	card.level = level
	if level == 2 and card.plate == null and card.riser == null: _make_plate(card)
	if card.plate != null:
		card.plate.visible = level == 2
		for title: Label3D in card.plate_titles: title.visible = level == 2
	card.node.visible = level < 3
	_merge_card(card)


## What [param card]'s level hides: its parts not kept at level 1, everything but its plate at level 2.
func _level_hidden(card: Card) -> Array[GeometryInstance3D]:
	var hidden: Array[GeometryInstance3D] = []
	if card.level == 0 or card.level == 3: return hidden
	if card.riser != null:
		# Level 1 without the pins' flags and values, level 2 without the name on the faces too.
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			for part: Node3D in [pin.flag, pin.cube]:
				if part != null: for piece: Node in part.find_children("*", "GeometryInstance3D", true, false):
					if not piece.has_meta(XRECardMerge.MERGED): hidden.append(piece as GeometryInstance3D)
		if card.level == 2:
			for name: Label3D in card.riser.faces: hidden.append(name)
		return hidden
	for child: Node in card.node.get_children():
		if child.has_meta(XRECardMerge.MERGED) or child == card.plate or (child is Label3D and card.plate_titles.has(child as Label3D)): continue
		var kept := child == card.mesh or child == card.frame or LEVEL_KEEPS.has(StringName(child.name))
		if card.level == 2:
			# The plate alone; a selected card's frame too, which shows it at every level.
			kept = child == card.frame and _selected.has(card.id)
		if kept: continue
		if child is GeometryInstance3D: hidden.append(child as GeometryInstance3D)
		for part: Node in child.find_children("*", "GeometryInstance3D", true, false): hidden.append(part as GeometryInstance3D)
	return hidden


## [param card]'s level 2 (D-172): its face in its group's colour, its title twice as large in the middle, smaller
## when it is wider than the card allows. Its header band's colour; a pure function's or an operator's result's, darker.
func _make_plate(card: Card) -> void:
	card.plate_color = _plate_color(card)
	card.plate = XRERig.create_vr_mesh(card.mesh.mesh, _face_material(card.plate_color))
	card.plate.name = "LevelPlate"
	card.plate.transform = card.mesh.transform
	card.node.add_child(card.plate)
	var words: Array[Array] = []
	var verb := card.node.get_node_or_null(^"Verb") as Label3D
	var member := card.node.get_node_or_null(^"Member") as Label3D
	var title := card.node.get_node_or_null(^"Title") as Label3D
	if verb != null: words.append([verb.text, Color.WHITE])
	if member != null: words.append([(" " if verb != null else "") + member.text, MEMBER_COLOR])
	if words.is_empty() and title != null: words.append([title.text, Color.WHITE])
	if words.is_empty():
		var sign := card.node.get_node_or_null(^"Fallback") as Label3D
		if sign != null: words.append([sign.text, Color.WHITE])
	var total := 0.0
	for word: Array in words: total += text_width(str(word[0]), PLATE_TITLE)
	if total <= 0.0: return
	var share := minf(1.0, card.width * PLATE_SHARE / total)
	var x := -total * share * 0.5
	var front := card.bounds.end.z + 0.0006
	for word: Array in words:
		var width := text_width(str(word[0]), PLATE_TITLE) * share
		var text := label(str(word[0]).strip_edges(), PLATE_TITLE)
		text.name = "LevelTitle"
		text.modulate = word[1]
		text.scale = Vector3.ONE * share
		text.position = Vector3(x + width * 0.5 + (text_width(" ", PLATE_TITLE) * share * 0.5 if str(word[0]).begins_with(" ") else 0.0), 0, front)
		card.node.add_child(text)
		card.plate_titles.append(text)
		x += width


func _plate_color(card: Card) -> Color:
	# A Riser node's silhouette in its prism's colour.
	if card.riser != null and card.normal is StandardMaterial3D: return (card.normal as StandardMaterial3D).albedo_color
	var head := card.node.get_node_or_null(^"Head") as GeometryInstance3D
	if head != null and head.material_override is ShaderMaterial:
		var tint: Variant = (head.material_override as ShaderMaterial).get_shader_parameter(&"face_tint")
		if tint is Color: return tint
	if card.frame_material is StandardMaterial3D and card.frame_material != _frame_material:
		return (card.frame_material as StandardMaterial3D).albedo_color.lerp(Color("10141c"), 0.55)
	if card.normal is ShaderMaterial:
		var face: Variant = (card.normal as ShaderMaterial).get_shader_parameter(&"face_tint")
		if face is Color: return face
	return XREBlueprintIcons.BODY


## The cards' face shader in [param color], made once for each colour.
func _face_material(color: Color) -> Material:
	if not _plate_materials.has(color): _plate_materials[color] = _face(_card_shader, color)
	return _plate_materials[color]


## Each wire's level (D-172): its more detailed end's; at level 3 its tubes are in the distant mesh, not drawn.
func _update_wire_levels() -> void:
	for list: Array[Wire] in [_wires, _variable_links, _scene_links]:
		for wire: Wire in list:
			var from := wire.from.level if wire.from != null else 3
			var to := wire.to.level if wire.to != null else 3
			var lod := mini(from, to) if _detail else 0
			if wire.from == null and wire.to == null: lod = 0
			if lod == wire.lod: continue
			wire.lod = lod
			for piece: XREGraphWire in wire.pieces: piece.layers = 0 if lod == 3 else XRERig.VR_LAYER
			for knot: MeshInstance3D in wire.knots: knot.layers = 0 if lod == 3 else XRERig.VR_LAYER


## The distant mesh (D-172): the plate of every card at level 3, its group's colour, and ribbons along the wires
## between them, see-through; one mesh, made again when a card goes to or from level 3 or the cards turn.
func _rebuild_distant() -> void:
	_distant_dirty = false
	_distant_head = to_local(_head_position)
	var meshes: Array = []
	var places: Array = []
	var colors := PackedColorArray()
	for card: Card in _cards:
		if card.level != 3: continue
		if card.plate_color == Color.BLACK: card.plate_color = _plate_color(card)
		meshes.append(_distant_plate(card))
		places.append(card.node.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, card.bounds.end.z)))
		colors.append(card.plate_color)
	var head := to_local(_head_position)
	for list: Array[Wire] in [_wires, _variable_links, _scene_links]:
		for wire: Wire in list:
			if wire.lod != 3 or not wire.mesh.visible: continue
			var color := wire.color
			color.a = RIBBON_SEEN
			for piece: XREGraphWire in wire.pieces:
				var count := piece.get_point_count()
				var step := RIBBON_SAMPLES
				var index := 0
				while index + step < count + step - 1:
					var a := piece.get_point(index)
					var b := piece.get_point(mini(index + step, count - 1))
					index += step
					if a.is_equal_approx(b): continue
					var along := b - a
					var across := along.cross(head - (a + b) * 0.5).normalized()
					if across.is_zero_approx(): across = Vector3.UP
					var normal := across.cross(along).normalized()
					meshes.append(_ribbon_mesh())
					places.append(Transform3D(Basis(along, across * RIBBON, normal), (a + b) * 0.5))
					colors.append(color)
	if meshes.is_empty():
		if _distant != null: _distant.visible = false
		return
	if _distant == null:
		_distant = XRERig.create_vr_mesh(ArrayMesh.new(), null)
		_distant.name = "Distant"
		add_child(_distant)
	_distant.visible = true
	XRECardMerge.merger().merge(_distant.mesh as ArrayMesh, meshes, places, colors, meshes.size(),
			XRECardMerge.material_of([&"plain", Material.RENDER_PRIORITY_MAX - 1, false, BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY, BaseMaterial3D.CULL_DISABLED]))


## How many plates and ribbons the distant mesh draws as one, for the tests: 0 when it is not shown.
func distant_vertices() -> int:
	return (_distant.mesh as ArrayMesh).surface_get_array_len(0) if _distant != null and _distant.visible and (_distant.mesh as ArrayMesh).get_surface_count() > 0 else 0


## [param card]'s plate at level 3: its outline filled, flat, or its rectangle.
static func _distant_plate(card: Card) -> Mesh:
	if card.distant_plate != null: return card.distant_plate
	# A Riser node's silhouette: its prism.
	if card.riser != null:
		card.distant_plate = shared_box(card.bounds.size)
		return card.distant_plate
	if card.outline.size() < 3:
		var quad := QuadMesh.new()
		quad.size = Vector2(card.width, card.height)
		card.distant_plate = quad
		return quad
	var vertices := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.BACK])
	var indices := PackedInt32Array()
	for index: int in card.outline.size():
		vertices.append(Vector3(card.outline[index].x, card.outline[index].y, 0))
		normals.append(Vector3.BACK)
		indices.append_array([0, index + 1, (index + 1) % card.outline.size() + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	card.distant_plate = mesh
	return mesh


static func _ribbon_mesh() -> QuadMesh:
	if _ribbon == null:
		_ribbon = QuadMesh.new()
		_ribbon.size = Vector2.ONE
	return _ribbon


## Shows the title of a far card under the [param right] hand's ray, or the other's (D-172), over it; it keeps
## its size in view as the badge does (D-043).
func _hover_tip(id: int, right: bool) -> void:
	if right: _tip_right = id
	else: _tip_left = id
	var shown := _tip_right if _tip_right >= 0 else _tip_left
	var card := _find_card(shown) if shown >= 0 else null
	# Riser: the whole name of any node under a ray, near or far (the mockup's tip under the ray); with Name
	# tip Auto or At ray, its name in full on a plate (D-188).
	var riser_tip := card != null and card.riser != null
	if riser_tip and _name_tip != XREFeatureSettings.OVER_NODE:
		if _tip != null: _tip.visible = false
		_show_plate(card, _tip_point_right if _tip_right >= 0 else _tip_point_left)
		return
	if _plate != null: _plate.visible = false
	_plate_of = -1
	if card == null or not riser_tip and (not _detail or card.level == 0):
		if _tip != null: _tip.visible = false
		return
	var words := PackedStringArray()
	if riser_tip: words.append(card.riser.name)
	else:
		for name: NodePath in [^"Verb", ^"Member", ^"Title", ^"Fallback"]:
			var part := card.node.get_node_or_null(name) as Label3D
			if part != null: words.append(part.text)
	if words.is_empty(): return
	if _tip == null:
		_tip = Node3D.new()
		_tip.name = "LevelTip"
		add_child(_tip)
		_tip_label = label("", LEVEL_TIP_SIZE)
		_tip_label.outline_size = 12
		_tip_label.outline_modulate = Color(0.06, 0.07, 0.1, 0.92)
		_tip.add_child(_tip_label)
	_tip_label.text = " ".join(words)
	# Riser's tip is drawn over everything, as the mockup's: the node above stands in it, 3 cm over the node.
	# Bodies are transparent at the top priority too: sorted as the nearest, it comes after them.
	_tip_label.no_depth_test = riser_tip
	_tip_label.sorting_offset = RISER_TIP_SORT if riser_tip else 0.0
	if riser_tip:
		# Over the node, turned to the head about the vertical: a node of Riser doesn't turn, its tip does.
		# Over its highest point, however it is turned (Node turn Free).
		var turn := card.node.basis
		var high := absf(turn.y.y) * card.riser.top + absf(turn.x.y) * card.riser.half.x + absf(turn.z.y) * card.riser.half.y
		var over := card.node.position + Vector3(0, high + RISER_TIP_GAP, 0)
		var seen := maxf(over.distance_to(to_local(_head_position)), 1.0)
		_tip.transform = Transform3D(Basis(Vector3.UP, _yaw_to(to_local(_head_position), over)).scaled(Vector3.ONE * seen), over)
		_tip.visible = true
		return
	var top := card.node.transform * Vector3(0, card.height * 0.5, card.bounds.end.z)
	var size := maxf(top.distance_to(to_local(_head_position)), 1.0)
	_tip.transform = Transform3D(card.node.basis.orthonormalized().scaled(Vector3.ONE * size), top + card.node.basis.y.normalized() * LEVEL_TIP_GAP * size)
	_tip.visible = true


## The title over a far card, for the tests: its text, empty when it is hidden; a Riser node's plate's.
func tip_text() -> String:
	if _plate != null and _plate.visible: return _plate.label.text
	return _tip_label.text if _tip != null and _tip.visible else ""


## Where the plate of the node under a ray stands, for the tests; null when it is hidden.
func tip_plate() -> XRERiserTip:
	return _plate if _plate != null and _plate.visible else null


## The point (global) the [param right] hand's ray, or the other's, meets a node at, for the tip at it; before
## [method hover_actions].
func point_tip(point: Vector3, right: bool) -> void:
	if right: _tip_point_right = point
	else: _tip_point_left = point


## How the scene names the object at a block's target path, for the full names of Riser nodes (D-188):
## [param object_name] takes the path and gives the name or nothing. Takes effect on the next [method rebuild].
func set_object_names(object_name: Callable) -> void:
	_riser_options.object_name = object_name


## Name tip Auto and At ray (D-188): the plate with [param card]'s name in full — At ray by [param point]
## (global, INF for the node's middle), moved every frame; Auto beside the node, placed again only when the
## node under the ray, its place or the head has changed.
func _show_plate(card: Card, point: Vector3) -> void:
	if _plate == null:
		_plate = XRERiserTip.new()
		add_child(_plate)
	_plate.set_text(card.riser.full)
	var head := _head_position
	var node := card.node.global_transform
	var middle := node.origin
	var seen := maxf(middle.distance_to(head), 1.0)
	var forward := (middle - head).normalized()
	var right := forward.cross(Vector3.UP)
	right = right.normalized() if right.length_squared() > 0.000001 else Vector3.RIGHT
	var up := right.cross(forward)
	var facing := Basis(right, up, -forward)
	var size := _plate.size * seen
	if _name_tip == XREFeatureSettings.AT_RAY:
		var at := point if point.is_finite() else middle
		var near := at + (head - at).normalized() * TIP_TOWARDS + (right * TIP_OFF.x + up * TIP_OFF.y) * seen
		_plate.global_transform = Transform3D(facing.scaled(Vector3.ONE * seen), near + (right * size.x + up * size.y) * 0.5)
		_plate_of = card.id
		_plate.visible = true
		return
	if _plate_of == card.id and _plate.visible and node.is_equal_approx(_plate_node) and head.distance_to(_plate_head) < TIP_HEAD_STEP: return
	var side := _plate_side if _plate_of == card.id else -1
	_plate_of = card.id
	_plate_node = node
	_plate_head = head
	# Seen from the head, a metre ahead: a point's place across and up.
	var view := Transform3D(facing, head).affine_inverse()
	var own := _seen_rect(card, view)
	var heart := _seen_point(view * middle)
	var depth := maxf(0.1, middle.distance_to(head) - TIP_TOWARDS)
	var angle := size / depth
	var beside := Rect2(own.end.x + TIP_ASIDE, heart.y - angle.y * 0.5, angle.x, angle.y)
	var over := Rect2(heart.x - angle.x * 0.5, own.end.y + TIP_ABOVE, angle.x, angle.y)
	var other_side := Rect2(own.position.x - TIP_ASIDE - angle.x, heart.y - angle.y * 0.5, angle.x, angle.y)
	var covered := Vector3.ZERO
	for other: Card in _cards:
		if other == card or other.riser == null or other.node.position.distance_squared_to(card.node.position) > TIP_NEIGHBOURS * TIP_NEIGHBOURS: continue
		var rect := _seen_rect(other, view)
		covered.x += beside.intersection(rect).get_area()
		covered.y += over.intersection(rect).get_area()
		covered.z += other_side.intersection(rect).get_area()
	# It keeps its side while that side stays free; else the first free one — beside, over, the other side —,
	# else the least covered.
	if side < 0 or covered[side] > TIP_FREE:
		side = 0 if covered.x <= TIP_FREE else 1 if covered.y <= TIP_FREE else 2 if covered.z <= TIP_FREE else covered.min_axis_index()
	_plate_side = side
	var chosen := beside if side == 0 else over if side == 1 else other_side
	var spot := chosen.get_center()
	_plate.global_transform = Transform3D(facing.scaled(Vector3.ONE * seen), head + (right * spot.x + up * spot.y + forward) * depth)
	_plate.visible = true


## The side Auto's plate stands at, for the tests: 0 beside the node, 1 over it, 2 at its other side.
func tip_side() -> int:
	return _plate_side if _plate != null and _plate.visible else -1


## Where [param local] of a view is seen: across and up, a metre ahead.
static func _seen_point(local: Vector3) -> Vector2:
	var depth := maxf(0.05, -local.z)
	return Vector2(local.x, local.y) / depth


## The rectangle [param card] with all a ray can hit of it takes in [param view].
func _seen_rect(card: Card, view: Transform3D) -> Rect2:
	if not card.reach_known: _measure_reach(card)
	var to_view := view * card.node.global_transform
	var rect := Rect2(_seen_point(to_view * card.reach.get_endpoint(0)), Vector2.ZERO)
	for corner: int in range(1, 8):
		rect = rect.expand(_seen_point(to_view * card.reach.get_endpoint(corner)))
	return rect


## The labels under [param node] a text merge may take (D-171).
static func _card_labels(node: Node, into: Array[Label3D], no_pins: bool = false) -> void:
	for child: Node in node.get_children():
		if child.has_meta(XRECardMerge.MERGED) or no_pins and child.has_meta(XREBlueprintRiser.PIN_META): continue
		if child is Label3D: into.append(child as Label3D)
		_card_labels(child, into, no_pins)


## For the tests: what each node under [param node] is as a merge sees it, by its path (D-170).
static func _part_states(node: Node3D) -> Dictionary:
	var states := {}
	for child: Node in node.find_children("*", "Node3D", true, false):
		if child.has_meta(XRECardMerge.MERGED): continue
		var spatial := child as Node3D
		var text := "shown %s at %s" % [spatial.visible, spatial.transform]
		if child is GeometryInstance3D:
			var geometry := child as GeometryInstance3D
			var standard := geometry.material_override as StandardMaterial3D
			text += " seen %s sorted %s material %s %s %s" % [geometry.transparency, geometry.sorting_offset, geometry.material_override,
					(geometry as MeshInstance3D).mesh.get_class() if geometry is MeshInstance3D and (geometry as MeshInstance3D).mesh != null else "", standard.albedo_color if standard != null else ""]
		states[str(node.get_path_to(child))] = text
	return states


## For the tests: which nodes under [param card] changed since its last merge, and how.
func _changed_parts(card: Card) -> String:
	var before: Dictionary = card.node.get_meta(&"merge_parts", {})
	var now := _part_states(card.node)
	var changes: PackedStringArray = []
	for path: String in now:
		if before.get(path, "") != now[path]: changes.append("%s: %s -> %s" % [path, before.get(path, "new"), now[path]])
	for path: String in before:
		if not now.has(path): changes.append("%s: gone" % path)
	return "; ".join(changes.slice(0, 3))


## The parts under [param node] a card merge may take (D-170): its meshes, not its labels, multimeshes or merged meshes.
static func _flat_parts(node: Node, into: Array[GeometryInstance3D], no_pins: bool = false) -> void:
	for child: Node in node.get_children():
		if child.has_meta(XRECardMerge.MERGED) or no_pins and child.has_meta(XREBlueprintRiser.PIN_META): continue
		if child is MeshInstance3D: into.append(child as MeshInstance3D)
		_flat_parts(child, into, no_pins)


## Card merged (D-170): at the end of the frame's process, one card in turn is checked for parts changed since their
## last merge, which merges them again: the code that changes a part merges its card itself, this is the net under
## it. For the tests, with [member check_merges] every card is checked each frame and each one found is counted.
func _merge_changed() -> void:
	if not _loose.is_empty() and Engine.get_process_frames() - _loose_frame > LOOSE_FRAMES: _settle()
	if not _watches() or _cards.is_empty() or not is_visible_in_tree():
		_flush_tags()
		return
	var checks := _cards.size() if check_merges else mini(MERGE_CHECKS, _cards.size())
	for step: int in checks:
		_merge_turn = (_merge_turn + 1) % _cards.size()
		var card := _cards[_merge_turn]
		# A held node's pins move unmerged on purpose (D-183): it is merged whole when the hold is over.
		if _loose.has(card.id): continue
		if card.merge == null or not is_instance_valid(card.node) or XRECardMerge.card_state(card.node, _merge_text) == card.merge.state: continue
		if check_merges:
			stale_merges += 1
			push_warning("XREBlueprintCanvas: card %d changed with no merge after it: %s" % [card.id, _changed_parts(card)])
		_merge_card(card)
	_flush_tags()


## Card merged (D-170): merges [param card] again if anything under it changed since its last merge: for the
## code that changes its parts, which calls it where they change.
func _merge_if_changed(card: Card) -> void:
	if _watches() and card != null and card.merge != null and is_instance_valid(card.node) \
			and XRECardMerge.card_state(card.node, _merge_text) != card.merge.state: _merge_card(card)


## [method _merge_if_changed] of the cards of blocks [param first] and [param second], as a hover leaves one for the other.
func _merge_ids(first: int, second: int) -> void:
	if not _watches(): return
	if first >= 0: _merge_if_changed(_find_card(first))
	if second >= 0 and second != first: _merge_if_changed(_find_card(second))


## [method _merge_if_changed] of every card: for what changes parts of any of them.
func _merge_all_changed() -> void:
	if not _watches(): return
	for card: Card in _cards: _merge_if_changed(card)


## Last in the frame's process (D-170): after what the service and the panels changed in it.
func _enter_tree() -> void:
	process_priority = MERGE_PRIORITY


func _process(_delta: float) -> void:
	_apply_levels()
	_merge_changed()


## How many merged meshes [param id]'s card draws (D-168), for the tests.
func merged_count(id: int) -> int:
	var card := _find_card(id)
	return card.merge.mesh_count() if card != null and card.merge != null else 0


## Arrow layout (D-166): [param native] lays arrowheads with [XREGraphArrows], else in GDScript as before.
## Returns whether it changed.
func set_arrow_layout(native: bool) -> bool:
	if native == _native_arrows: return false
	_native_arrows = native
	_lay_arrows()
	return true


## Lays [param wire]'s arrowheads into [param arrows] from instance [param count]
## on, along its tubes [param forward] or against them; the count after them.
func _arrows_on(arrows: MultiMesh, wire: Wire, execution: bool, forward: bool, head: Vector3, count: int) -> int:
	var mode := _exec_arrows if execution else _data_arrows
	if mode == XREFeatureSettings.OFF or not wire.mesh.visible or wire.lod > 0: return count
	var size := _arrow_size(execution)
	var color := _arrow_color(wire)
	var last := wire.pieces.size() - 1
	for index: int in wire.pieces.size():
		var piece := wire.pieces[index]
		var points := piece.get_point_count()
		if points < 2 or points > _arc.size(): continue
		_arc[0] = 0.0
		for point: int in range(1, points): _arc[point] = _arc[point - 1] + piece.get_point(point).distance_to(piece.get_point(point - 1))
		var length := _arc[points - 1]
		# One at the end of the flow: the last tube's end, or the first's start against it.
		if mode == XREFeatureSettings.AT_END:
			if index == (last if forward else 0) and length > ARROW_END * 2.0 and count < ARROW_LIMIT:
				count = _put_arrow(arrows, piece, points, length - ARROW_END, forward, head, color, size * ARROW_END_SCALE, count)
			continue
		if length < ARROW_MARGIN * 2.0 + 0.02: continue
		var along := ARROW_MARGIN + (fmod(_arrow_clock * ARROW_SPEED, ARROW_STEP) if mode == XREFeatureSettings.RUNNING else ARROW_STEP * 0.5)
		while along < length - ARROW_MARGIN and count < ARROW_LIMIT:
			count = _put_arrow(arrows, piece, points, along, forward, head, color, size, count)
			along += ARROW_STEP
	return count


## The size of an arrowhead on an [param execution] wire or a data wire, a card wire's 1: a Riser pipe's and wire's their own.
func _arrow_size(execution: bool) -> float:
	if riser(): return PIPE_ARROW if execution else RISER_DATA_ARROW
	return 1.0 if execution else 0.8


## The colour of [param wire]'s arrowheads (D-115): its own, lit or darker by
## its focus as its tubes are, and as see-through as they are.
func _arrow_color(wire: Wire) -> Color:
	var color := wire.color
	match focus_paint(wire.focus):
		XREBlueprintFocus.LIT: color = color.lerp(Color.WHITE, XREBlueprintFocus.LIGHT)
		XREBlueprintFocus.DARK: color = Color(color.r * XREBlueprintFocus.DIM, color.g * XREBlueprintFocus.DIM, color.b * XREBlueprintFocus.DIM)
	color.a = wire.color.a * (1.0 - wire.mesh.transparency)
	return color


## One arrowhead [param along] meters down [param piece] in the flow's
## direction, into instance [param count] of [param arrows]; the next instance.
func _put_arrow(arrows: MultiMesh, piece: XREGraphWire, points: int, along: float, forward: bool, head: Vector3, color: Color, size: float, count: int) -> int:
	var length := _arc[points - 1]
	var at := along if forward else length - along
	var index := 0
	while index < points - 2 and _arc[index + 1] < at: index += 1
	var start := piece.get_point(index)
	var end := piece.get_point(index + 1)
	var span := _arc[index + 1] - _arc[index]
	var point := start.lerp(end, clampf((at - _arc[index]) / span, 0.0, 1.0) if span > 0.0 else 0.0)
	var tangent := (end - start).normalized() * (1.0 if forward else -1.0)
	if tangent.is_zero_approx(): return count
	var basis: Basis
	if _open_arrows:
		# Flat along the wire, turned about it to the head.
		var toward := head - point
		toward -= tangent * toward.dot(tangent)
		if toward.is_zero_approx(): toward = tangent.cross(Vector3.UP) if not tangent.cross(Vector3.UP).is_zero_approx() else Vector3.BACK
		toward = toward.normalized()
		basis = Basis(tangent.cross(toward).normalized(), tangent, toward)
	else: basis = Basis(Quaternion(Vector3.UP, tangent))
	var pose := Transform3D(basis.scaled(Vector3.ONE * size), point)
	arrows.set_instance_transform(count, pose)
	arrows.set_instance_color(count, color)
	_arrow_poses[count] = pose
	_arrow_tints[count] = color
	return count + 1


## Where arrowhead [param index] of those drawn now is, in the canvas's space (D-115).
func get_arrow_pose(index: int) -> Transform3D:
	if _native_arrows: return _arrows_native.get_pose(index)
	return _arrow_poses[index] if index >= 0 and index < _arrow_poses.size() else Transform3D()


## The colour of arrowhead [param index] of those drawn now (D-115, D-166).
func get_arrow_color(index: int) -> Color:
	if _native_arrows: return _arrows_native.get_color(index)
	return _arrow_tints[index] if index >= 0 and index < _arrow_tints.size() else Color(0, 0, 0, 0)


## Puts each port of a sign on its rim towards the far ends of its wires, as the
## head sees them (Sign ports Rim, D-115): towards a wire's nearest bend if it
## bends, an input without a wire across from the result, no two nearer than
## 50°, none more than 90° from where it was built (D-132), a wire that runs
## off behind folding back towards that side (D-135); a token goes round with its port.
func _lay_rims() -> void:
	for card: Card in _cards:
		if card.shape == XREBlueprintShapes.Shape.NONE or card.rim_built.size() != card.ports.size(): continue
		card.reach_known = false
		var inverse := card.node.transform.affine_inverse()
		var count := card.ports.size()
		if _rim_angles.size() < count: _rim_angles.resize(count)
		var output := 0.0
		var has_output := false
		for index: int in count:
			var input := index < card.inputs.size()
			var pull := Vector2.ZERO
			for wire: Wire in _wires:
				var far := Vector3.INF
				var bends := wire.knots.size()
				if input and wire.to == card and wire.to_port == index:
					far = wire.bends[bends - 1] if bends > 0 else wire.from.node.position if wire.from != null else _boxes.box_point(wire.variable)
				elif not input and wire.from == card and wire.from_port == index - card.inputs.size() and wire.to != null:
					far = wire.bends[0] if bends > 0 else wire.to.node.position
				if far == Vector3.INF: continue
				var local := inverse * far
				var flat := Vector2(local.x, local.y)
				if not flat.is_zero_approx(): pull += flat.normalized()
			_rim_angles[index] = pull.angle() if not pull.is_zero_approx() else INF
			if _rim_angles[index] != INF: _fold_rim(card, index)
			if not input and not has_output and _rim_angles[index] != INF:
				output = _rim_angles[index]
				has_output = true
		for index: int in count:
			if _rim_angles[index] != INF: continue
			var built := card.rim_built[index]
			# A port without a wire stays where it was built, an input across from the result.
			_rim_angles[index] = output + PI if index < card.inputs.size() and has_output else atan2(built.y, built.x)
		for index: int in count: _fold_rim(card, index)
		for _sweep: int in 24:
			for first: int in count:
				for second: int in range(first + 1, count):
					var gap := angle_difference(_rim_angles[first], _rim_angles[second])
					var need := deg_to_rad(50.0) - absf(gap)
					if need <= 0.0: continue
					var push := need * 0.5 * (1.0 if gap >= 0.0 else -1.0)
					_rim_angles[first] -= push
					_rim_angles[second] += push
					_hold_rim(card, first)
					_hold_rim(card, second)
		var rim_moved := false
		for index: int in count:
			var spot := _rim_point(card, _rim_angles[index])
			var port := card.ports[index]
			var moved_to := Vector3(spot.x, spot.y, port.position.z)
			if not moved_to.is_equal_approx(port.position): rim_moved = true
			port.position = moved_to
			if index < card.inputs.size(): card.inputs[index] = port.position
			else: card.outputs[index - card.inputs.size()] = port.position
		if rim_moved: _merge_card(card)
		for socket: Socket in card.sockets:
			if socket.kind != TOKEN or socket.port < 0 or socket.port >= card.inputs.size(): continue
			var built := card.rim_built[socket.port]
			var turn := angle_difference(atan2(built.y, built.x), _rim_angles[socket.port])
			var offset := Vector2(socket.home.x - built.x, socket.home.y - built.y).rotated(turn)
			# A plug's cap is its visual's origin: it stays in the port, its body level to its left to read (D-132).
			if _value_mode == XREFeatureSettings.PLUGS: offset = Vector2(socket.center.x - socket.visual.position.x, socket.center.y - socket.visual.position.y)
			var port_at := card.ports[socket.port].position
			var center := Vector3(port_at.x + offset.x, port_at.y + offset.y, socket.home.z)
			socket.visual.position += center - socket.center
			socket.center = center


## Keeps port [param index] of [param card] on the rim within 90° of where it
## was built (D-132): an input stays on its side, the result on its own.
func _hold_rim(card: Card, index: int) -> void:
	var built := card.rim_built[index]
	var home := atan2(built.y, built.x)
	_rim_angles[index] = home + clampf(angle_difference(home, _rim_angles[index]), -PI * 0.5, PI * 0.5)


## Turns port [param index] of [param card] towards its wires within 90° of
## where it was built (D-135): a wire that runs off behind, past 90°, turns it
## back towards its side, as far as it is past, rather than to the edge, so a
## result whose wire runs back left stays on the right.
func _fold_rim(card: Card, index: int) -> void:
	var built := card.rim_built[index]
	var home := atan2(built.y, built.x)
	var gap := angle_difference(home, _rim_angles[index])
	if absf(gap) > PI * 0.5: gap = signf(gap) * PI - gap
	_rim_angles[index] = home + gap


## The point of [param card]'s outline at [param angle] from its centre: on a
## circle at its radius, else the outline's point nearest that angle (D-115).
func _rim_point(card: Card, angle: float) -> Vector2:
	if card.shape == XREBlueprintShapes.Shape.CIRCLE: return Vector2.from_angle(angle) * card.width * 0.5
	var best := Vector2.ZERO
	var nearest := INF
	for point: Vector2 in card.outline:
		var gap := absf(angle_difference(point.angle(), angle))
		if gap < nearest:
			nearest = gap
			best = point
	return best


## The way a wire leaves [param card]'s socket of [param kind] (the canvas's space): a card's to its left, a
## Riser node's Variable along its pin.
func _socket_leaves(card: Card, kind: int) -> Vector3:
	if kind == VARIABLE and card.riser != null and card.riser.variable != null: return (card.node.basis * card.riser.variable.leaves).normalized()
	return -_side(card)


## Lays the wire of [param link]'s Variable socket to its variable's box.
func _update_variable_link(link: Wire) -> void:
	# A link's wire leaves its ring, not the socket (D-074).
	var at := link.from.node.transform * (link.link.end if link.link != null else link.from.sockets[link.socket].center)
	var end := _boxes.box_end(link.variable, at, link.writes)
	_lay(link, at, _socket_leaves(link.from, VARIABLE), end[0], end[1], _front(link.from))


## Lays [param wire] from its output, or its variable's box, to its input.
func _update_wire(wire: Wire) -> void:
	if wire.owner >= 0:
		# A link: the Variable one lays itself; [XREBlueprints] lays those to the scene.
		if wire.socket >= 0: _update_variable_link(wire)
		return
	var end := _port_position(wire.to, wire.to_port, true)
	var end_direction := _port_direction(wire.to, true, wire.to_port)
	# Riser Pipe route Ends, elbows: the pipe runs in straight pieces, its elbows the wire's bends.
	if _routed(wire):
		var elbows := _elbows(_port_position(wire.from, wire.from_port, false), end)
		if elbows.size() != wire.bends.size():
			wire.bends = elbows
			_fit_pieces(wire)
		else: wire.bends = elbows
	var start: Vector3
	var start_direction: Vector3
	var front: Vector3
	if wire.from == null:
		# A link's wire goes into its ring, not the port (D-074).
		if wire.link != null: end = wire.to.node.transform * wire.link.end
		var box := _boxes.box_end(wire.variable, end)
		start = box[0]
		start_direction = box[1]
		# Out of its component's output on the box's right side (D-105).
		if wire.component >= 0:
			start = _boxes.component_point(wire.variable, wire.component)
			start_direction = Vector3.RIGHT
		front = _front(wire.to)
	else:
		start = _port_position(wire.from, wire.from_port, false)
		start_direction = _port_direction(wire.from, false, wire.from_port)
		front = (_front(wire.from) + _front(wire.to)).normalized()
	_lay(wire, start, start_direction, end, end_direction, front)


## Whether [param wire] is a Riser execution pipe that runs in straight pieces (Pipe route Ends, elbows): its
## bends are its route's elbows, laid by [method _update_wire], not bends of the author's to keep.
func _routed(wire: Wire) -> bool:
	return wire.owner < 0 and wire.from != null and wire.from.riser != null and _riser_options.route == XREFeatureSettings.ENDS_ELBOWS \
			and wire.from_port >= 0 and wire.from.output_types[wire.from_port] == XREBlueprintGraph.EXEC


## The elbows of a Riser pipe from [param from] (an output on a bottom end) to [param to] (an input on a top
## end) in straight pieces (Pipe route Ends, elbows): down, across, down into it; to a node above, out past
## its side, up over it and down into it, as the mockup's.
static func _elbows(from: Vector3, to: Vector3) -> Array[Vector3]:
	var below := from.y - ELBOW_LEAD
	var above := to.y + ELBOW_LEAD
	if above <= below:
		var middle := (from.y + to.y) * 0.5
		return [Vector3(from.x, middle, from.z), Vector3(to.x, middle, to.z)]
	var side := to.x + ELBOW_SIDE
	return [Vector3(from.x, below, from.z), Vector3(side, below, to.z), Vector3(side, above, to.z), Vector3(to.x, above, to.z)]


## Lays [param wire] from [param start], leaving along [param start_direction],
## to [param end], arriving from [param end_direction] (zero: free), as
## [method XREGraphWire.update_curve] does. Bent (D-081), a tube runs to each
## bend and on to the next, with no loop: at a bend the wire runs from the
## point before it towards the point after it, the first and the last measured
## [constant BEND_LEAD] out of their ends, so it goes through the knot without a corner.
func _lay(wire: Wire, start: Vector3, start_direction: Vector3, end: Vector3, end_direction: Vector3, front: Vector3) -> void:
	var count := wire.knots.size()
	if count == 0:
		wire.mesh.update_curve(start, start_direction, end, end_direction, front)
		return
	var from := start
	var from_direction := start_direction
	for index: int in count:
		var point := wire.bends[index]
		var before: Vector3 = start + start_direction * BEND_LEAD if index == 0 else wire.bends[index - 1]
		var after: Vector3 = end + end_direction * BEND_LEAD if index == count - 1 else wire.bends[index + 1]
		var tangent := (after - before).normalized()
		wire.pieces[index].update_curve(from, from_direction, point, -tangent, Vector3.ZERO)
		wire.knots[index].position = point
		from = point
		from_direction = tangent
	wire.pieces[count].update_curve(from, from_direction, end, end_direction, Vector3.ZERO)


## The wire the last ray hit (D-081): its graph edge or a link's key ([method link_key]), or -1.
func get_hit_wire() -> int:
	return _hit_wire


## The knot the last ray hit on [method get_hit_wire]: its bend, or -1 for the tube.
func get_hit_bend() -> int:
	return _hit_bend


## Where the last ray met [method get_hit_wire], in the canvas's space: its knot's center or the point on its tube.
func get_hit_wire_point() -> Vector3:
	return _hit_wire_point


## How many bends of [method get_hit_wire] come before [method get_hit_wire_point]: where a bend added there goes.
func get_hit_piece() -> int:
	return _hit_piece


## How many bends the wire of graph edge [param edge] is drawn with now.
func bend_count(edge: int) -> int:
	var wire := _find_wire(edge)
	return wire.bends.size() if wire != null else 0


## Where the wire of graph edge [param edge] bends now, in the canvas's space: a copy.
func wire_bends(edge: int) -> Array[Vector3]:
	var bends: Array[Vector3] = []
	var wire := _find_wire(edge)
	if wire != null: bends.assign(wire.bends)
	return bends


## The tubes the wire of graph edge [param edge] is drawn with, from its output.
func wire_pieces(edge: int) -> Array[XREGraphWire]:
	var pieces: Array[XREGraphWire] = []
	var wire := _find_wire(edge)
	if wire != null: pieces.assign(wire.pieces)
	return pieces


## The knot of bend [param bend] of the wire of graph edge [param edge], or null.
func wire_knot(edge: int, bend: int) -> MeshInstance3D:
	var wire := _find_wire(edge)
	return wire.knots[bend] if wire != null and bend >= 0 and bend < wire.knots.size() else null


## Adds a bend at [param point] to the wire of graph edge [param edge], as its
## bend number [param index], until [method commit_bends] or [method reset_bends]:
## the graph is unchanged. Returns the new bend's index; -1 while bends are off
## or the wire has [constant XREBlueprintGraph.MAX_BENDS].
func insert_bend(edge: int, index: int, point: Vector3) -> int:
	_pick_version += 1
	var wire := _find_wire(edge)
	# Riser: not on a pipe whose elbows are its route's.
	if wire == null or not _bends_shown or _routed(wire) or wire.bends.size() >= XREBlueprintGraph.MAX_BENDS: return -1
	index = clampi(index, 0, wire.bends.size())
	wire.bends.insert(index, point)
	_fit_pieces(wire)
	_update_wire(wire)
	return index


## Why [method insert_bend] gave no bend to the wire of graph edge [param edge], for the player.
func bend_refusal(edge: int) -> String:
	var wire := _find_wire(edge)
	if wire != null and _routed(wire): return "An elbow pipe's bends are its route's: with Pipe route Ends, curved it bends."
	if not _bends_shown: return "Wires bend with Wire bends on."
	return "A wire takes at most %d bends." % XREBlueprintGraph.MAX_BENDS


## Moves bend [param index] of the wire of graph edge [param edge] to [param point]:
## a drag's preview, every frame, which allocates nothing.
func preview_bend(edge: int, index: int, point: Vector3) -> void:
	_pick_version += 1
	var wire := _find_wire(edge)
	if wire == null or index < 0 or index >= wire.bends.size(): return
	wire.bends[index] = point
	_update_wire(wire)


## Takes bend [param index] off the wire of graph edge [param edge], or all its
## bends with -1, until [method commit_bends] or [method reset_bends].
func remove_bend(edge: int, index: int = -1) -> void:
	_pick_version += 1
	var wire := _find_wire(edge)
	if wire == null or index >= wire.bends.size(): return
	if index < 0: wire.bends.clear()
	else: wire.bends.remove_at(index)
	_fit_pieces(wire)
	_update_wire(wire)


## Draws the wire of graph edge [param edge] with the bends [param graph] has: ends a preview.
func reset_bends(graph: XREBlueprintGraph, edge: int) -> void:
	_pick_version += 1
	var wire := _find_wire(edge)
	if wire == null: return
	_reload_bends(graph, wire)
	_update_wire(wire)


## Keeps the bends the wire of graph edge [param edge], or link of that key,
## is drawn with in the graph — on the edge or the link's block — as one edit
## called [param title]; false if the document refused it.
func commit_bends(document: XREBlueprintDocument, edge: int, title: String) -> bool:
	_pick_version += 1
	var wire := _find_wire(edge)
	# An elbow pipe's bends are its route's, not kept.
	if wire == null or _routed(wire): return false
	var state := document.graph.snapshot()
	var entry: Dictionary = {}
	if wire.owner < 0:
		var edges: Array = state["edges"]
		if edge < edges.size(): entry = edges[edge]
	else:
		for block: Dictionary in state["nodes"]:
			if block["id"] == wire.owner: entry = block
	if entry.is_empty(): return false
	if riser():
		# Riser's keep the canvas's meters as they are, in the wire's place in that space (D-192).
		var key := XREBlueprintGraph.riser_bends_key(wire.stored)
		if wire.bends.is_empty(): XREBlueprintGraph.erase_space_value(entry, XREBlueprintGraph.RISER_SPACE, key)
		else: XREBlueprintGraph.set_space_value(entry, XREBlueprintGraph.RISER_SPACE, key, PackedVector3Array(wire.bends))
	elif wire.bends.is_empty():
		entry.erase(wire.stored)
	else:
		var stored := PackedVector3Array()
		for point: Vector3 in wire.bends:
			var at := Vector2(point.x, -point.y) / PIXEL_SIZE + _offset
			stored.append(Vector3(at.x, at.y, block_depth(point)))
		entry[wire.stored] = stored
	return document.perform(document.commit.bind(title, state), &"vr_graph")


## Shows what the ray of the [param right] hand, or the other's, is on
## (D-081): bend [param bend] of the wire of graph edge [param edge] grows its
## knot; with bend -1 a white knot marks [param point], where taking the wire
## adds a bend; edge -1 for neither.
func hover_bend(edge: int, bend: int, point: Vector3, right: bool) -> void:
	var ghost := _ghost_right if right else _ghost_left
	ghost.visible = edge >= 0 and bend < 0
	if ghost.visible: ghost.position = point
	var key := Vector2i(edge, bend)
	var before := _bend_right if right else _bend_left
	if key == before: return
	_pick_version += 1
	if right: _bend_right = key
	else: _bend_left = key
	_scale_knot(before)
	_scale_knot(key)


## Whether knot [param bend] of the wire of graph edge [param edge] is under a hand's ray.
func is_bend_hovered(edge: int, bend: int) -> bool:
	return bend >= 0 and (Vector2i(edge, bend) == _bend_right or Vector2i(edge, bend) == _bend_left)


## Whether the white knot of where a bend would go shows under the [param right] hand's ray, or the other's.
func is_ghost_shown(right: bool) -> bool:
	return (_ghost_right if right else _ghost_left).visible


func _scale_knot(key: Vector2i) -> void:
	var knot := wire_knot(key.x, key.y)
	if knot != null: knot.scale = Vector3.ONE * (HOVER_SCALE if is_bend_hovered(key.x, key.y) else 1.0)


## Lets go of the knots the rays lit: they may stand for other bends now.
func _clear_bend_hover() -> void:
	var right := _bend_right
	var left := _bend_left
	_bend_right = Vector2i(-1, -1)
	_bend_left = Vector2i(-1, -1)
	_scale_knot(right)
	_scale_knot(left)


## The wire of graph edge [param edge], or the link of that key.
func _find_wire(edge: int) -> Wire:
	var found := _find_in(_wires, edge)
	if found == null: found = _find_in(_variable_links, edge)
	if found == null: found = _find_in(_scene_links, edge)
	return found


static func _find_in(wires: Array[Wire], edge: int) -> Wire:
	for wire: Wire in wires:
		if wire.edge == edge: return wire
	return null


## Creates one reusable native tube; permanent, preview and scene wires share it.
func create_scene_wire(color: Color) -> XREGraphWire:
	_pick_version += 1
	var wire := XREGraphWire.new()
	wire.layers = XRERig.VR_LAYER
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# Room for a thickened wire beyond the tube's own bounds.
	wire.extra_cull_margin = LIT_WIRE_GROW
	wire.material_override = wire_material(color)
	add_child(wire)
	return wire


## A preview from [param from] to [param to], in the canvas's space: a wire from a petal or a box.
func show_link(from: Vector3, to: Vector3) -> void:
	_pick_version += 1
	_preview.update_curve(from, Vector3.ZERO, to, Vector3.ZERO, Vector3.BACK)
	_preview.visible = true


## A static wire from socket [param kind] of block [param id] — an event's Source — towards the scene object.
func update_socket_wire(link: Wire, id: int, kind: int, end: Vector3) -> void:
	_pick_version += 1
	var card := _find_card(id)
	_lay(link, socket_position(id, kind), _socket_leaves(card, kind), end, Vector3.ZERO, _front(card))


## Lights the cards whose Variable socket is wired to the box of
## [param variable] — a variable in use that can't be deleted — their frames
## and their wires, drawn even where a link hides them (D-079); or puts them back.
func flash_variable(variable: String, lit: bool) -> void:
	_pick_version += 1
	for link: Wire in _variable_links:
		if link.variable != variable: continue
		link.flash = wire_material(Color.WHITE, LIT_WIRE_GROW * 2.0) if lit else null
		_paint_link(link)
		link.from.flash = lit
		_paint_frame(link.from)
	_show_link_wires()


## Lights the frames of cards [param ids] — the calls that keep a function
## from being deleted (docs/blueprint_functions.md) — or puts them back.
func flash_cards(ids: Array[int], lit: bool = true) -> void:
	_pick_version += 1
	for card: Card in _cards:
		if not ids.has(card.id): continue
		card.flash = lit
		_paint_frame(card)
		_merge_if_changed(card)


## A static Target wire ([method add_scene_link]): from its input port, leaving left, free towards the scene object.
func update_scene_wire(link: Wire, id: int, port: int, end: Vector3) -> void:
	_pick_version += 1
	_pull_to_scene(link, id, port, end)
	_lay(link, port_position(id, port, true), port_direction(id, true, port), end, Vector3.ZERO, _front(_find_card(id)))


## Riser: the Target pin [param port] of block [param id] turns to its object at [param end] as to any
## neighbour (item 3), when the object has moved; true if its belt was laid again.
func _pull_to_scene(link: Wire, id: int, port: int, end: Vector3) -> bool:
	if not riser() or link.scene_port == port and link.scene_end.distance_squared_to(end) <= SCENE_STEP * SCENE_STEP: return false
	link.scene_port = port
	link.scene_end = end
	_scene_ends[Vector2i(id, port)] = end
	var card := _find_card(id)
	if card != null: _lay_belt(card)
	return card != null


## A wire of an array of scene objects (D-143), in the canvas's space: the trunk
## from input [param port] of block [param id] to the fork at [param fork] with
## [param from] negative, or a branch from the fork to an object at [param end].
func update_branch_wire(link: Wire, id: int, port: int, fork: Vector3, end: Vector3, branch: bool) -> void:
	_pick_version += 1
	if not branch:
		_lay(link, port_position(id, port, true), port_direction(id, true, port), fork, Vector3.ZERO, _front(_find_card(id)))
		return
	_lay(link, fork, Vector3.ZERO, end, Vector3.ZERO, _front(_find_card(id)))


## [param shown] is the type whose color it has, if not its own: an operator's
## input of any value wired is in the color of what comes in (D-065).
func _add_port(card: Card, spec: Array, index: int, input: bool, row: int = -1, shown: int = -1) -> Label3D:
	var point := _row_point(card, row if row >= 0 else index, input)
	var color := type_color(shown if shown >= 0 else spec[1])
	var type: int = shown if shown >= 0 else spec[1]
	var spherical := _port_display == XREFeatureSettings.SPHERE and not _port_shapes and not (type == XREBlueprintGraph.EXEC and _style == XREFeatureSettings.ARCHETYPES)
	# An archetype card's execution ports stand on its edges, half out (D-106).
	if type == XREBlueprintGraph.EXEC and card.headed: point.x = card.width * (-0.5 if input else 0.5)
	var label_point := point
	var edge := _pins == XREFeatureSettings.EDGE
	# On the edge, in the middle of the node's depth (D-115); its name stays on the face.
	if edge: point = Vector3(point.x if card.shape != XREBlueprintShapes.Shape.NONE else card.width * (-0.5 if input else 0.5), point.y, 0.0)
	# Shaded by the view angle, as wires are, so that it reads as round.
	elif spherical: point.z = card.face + CARD_THICKNESS * 0.5 + PORT_RADIUS * SPHERE_LIFT
	var mesh := _edge_visual(type, color) if edge else _port_visual(type, color, spherical)
	mesh.position = point
	card.node.add_child(mesh)
	# By the port's index, not its row: an archetype's rows are in another order (D-101).
	card.ports[index if input else card.inputs.size() + index] = mesh
	if input:
		card.inputs[index] = point
		card.input_types[index] = spec[1]
	else:
		card.outputs[index] = point
		card.output_types[index] = spec[1]
	# An operator's ports have no names (D-065): its symbol says what they are.
	var text := label(spec[0] if not card.compact else "", 18)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if input else HORIZONTAL_ALIGNMENT_RIGHT
	text.position = label_point + Vector3(0.022 if input else -0.022, 0, 0)
	card.node.add_child(text)
	return text


## A port on a node's edge (Pins On the edge, D-115): an arrowhead along the flow
## for execution, else a ball, shaded by the view angle as wires are.
func _edge_visual(type: int, color: Color) -> MeshInstance3D:
	if XREBlueprintCollections.is_collection(type): return collection_visual(type)
	if type != XREBlueprintGraph.EXEC: return XRERig.create_vr_mesh(_sphere_mesh, wire_material(color))
	if _edge_arrow == null:
		_edge_arrow = CylinderMesh.new()
		_edge_arrow.top_radius = 0.0
		_edge_arrow.bottom_radius = PORT_RADIUS * 0.95
		_edge_arrow.height = PORT_RADIUS * 2.4
		_edge_arrow.radial_segments = 16
		_edge_arrow.rings = 1
	var arrow := XRERig.create_vr_mesh(_edge_arrow, wire_material(color))
	# Its tip along the card's rows, the way execution flows.
	arrow.rotation.z = -PI * 0.5
	return arrow


## Where the port of row [param row] is on the left ([param input]) or the right edge of [param card].
## An operator's result is in the middle of its card's height.
func _row_point(card: Card, row: int, input: bool) -> Vector3:
	# An archetype's row 0 is its header, the rest under it (D-101).
	if card.headed:
		var y := card.height * 0.5 - HEAD_HEIGHT * 0.5 if row == 0 else card.height * 0.5 - HEAD_HEIGHT - HEAD_GAP - ROW_HEIGHT * 0.5 - (row - 1) * ROW_HEIGHT
		return Vector3((-card.width * 0.5 + 0.014) if input else (card.width * 0.5 - 0.014), y, card.face + 0.003)
	# A tag's output is on its right end (D-106).
	if card.tag: return Vector3(card.width * 0.5 if not input else -card.width * 0.5, -row * ROW_HEIGHT, card.face + 0.003)
	# A bead's ports are on its arcs (D-103).
	if card.bead:
		var places := card.shape_inputs if input else card.shape_outputs
		var spot := places[row] if row < places.size() else Vector2(card.width * (-0.5 if input else 0.5), -row * ROW_HEIGHT)
		return Vector3(spot.x, spot.y, card.face + 0.003)
	# A sign's ports are on its outline (D-100).
	if card.shape != XREBlueprintShapes.Shape.NONE:
		var place := Vector2(card.width * 0.5, 0) if not input else card.shape_inputs[row] if row < card.shape_inputs.size() else Vector2(-card.width * 0.5, -row * ROW_HEIGHT)
		return Vector3(place.x, place.y, card.face + 0.003)
	var top := 0.0 if card.compact and not input else card.first_row
	return Vector3((-card.width * 0.5 + 0.014) if input else (card.width * 0.5 - 0.014), top - row * ROW_HEIGHT, card.face + 0.003)


## The rows of [param block]'s card (D-052): on the left its inputs, then square
## sockets for settings without ports, an event's Source and a Variable; on the
## right its outputs, with Finished after Play Animation's Then.
func _layout(graph: XREBlueprintGraph, block: Dictionary, inputs: Array, outputs: Array) -> Array:
	var left: Array[Dictionary] = []
	var right: Array[Dictionary] = []
	var finished := _wait_mode == XREFeatureSettings.FINISHED_PORT and XREBlueprintTokens.has_finished(block)
	for index: int in inputs.size(): left.append({"port": index})
	if _value_mode != XREFeatureSettings.WINDOW:
		for key: String in XREBlueprintTokens.square_keys(block, finished): left.append({"square": key})
	if XREBlueprintTokens.targets_in_scene(_target_mode) and block["kind"] == "signal": left.append({"source": true})
	if _variable_mode == XREFeatureSettings.BOXES and block["kind"] in ["get_variable", "set_variable"]: left.append({"variable": true})
	for index: int in outputs.size():
		right.append({"port": index})
		if index == 0 and finished: right.append({"finished": true})
	return [left, right]


## Whether [param block]'s target has a member to pick — a property, a signal,
## an animation — which an adapter is for (D-112).
static func _has_member(block: Dictionary) -> bool:
	return not XREBlueprintTokens.member_key(block).is_empty()


## Builds the rows of [param layout] ([method _layout]) on [param card].
func _add_rows(card: Card, graph: XREBlueprintGraph, block: Dictionary, inputs: Array, outputs: Array, layout: Array) -> void:
	card.inputs.resize(inputs.size())
	card.input_types.resize(inputs.size())
	card.outputs.resize(outputs.size())
	card.output_types.resize(outputs.size())
	card.ports.resize(inputs.size() + outputs.size())
	var left: Array[Dictionary] = layout[0]
	var right: Array[Dictionary] = layout[1]
	var params: Dictionary = block["params"]
	var wired: Dictionary[int, bool] = {}
	for edge: Dictionary in graph.edges:
		if edge["to"] == card.id: wired[int(edge["to_port"])] = true
	var tokens := XREBlueprintTokens.port_keys(graph, block) if _value_mode != XREFeatureSettings.WINDOW else ([] as Array[String])
	var member_key := XREBlueprintTokens.member_key(block) if XREBlueprintTokens.member_on_card(_target_mode) else ""
	for row: int in left.size():
		var entry := left[row]
		# An operator's token goes right by its port, before the symbol.
		var occupied := row < right.size() or card.compact
		if entry.has("port"):
			var index: int = entry["port"]
			var spec: Array = inputs[index]
			var bare := heading_of(block) == XREFeatureSettings.MEMBER
			# Wired, an operator's input of any value takes the color of what comes in, as an Unreal wildcard pin.
			# Its token's type too, not wired (D-107): a 1.0 makes a float's port, not any value's.
			var operand := graph.operand_type(block, spec[2]) if card.compact and spec[1] == XREBlueprintGraph.VALUE and spec.size() > 2 else TYPE_NIL
			var shown := XREBlueprintGraph.port_type(operand) if operand != TYPE_NIL else -1
			# A Make block's pin takes any value; it is in the colour of the elements its collection is of (D-143).
			if block["kind"] in ["make_array", "make_dictionary"] and spec[1] == XREBlueprintGraph.VALUE and spec.size() > 2:
				shown = graph.items_category(block, str(spec[2]).left(str(spec[2]).rfind("_") + 1))
			var text := _add_port(card, spec, index, true, row, shown)
			# In on an archetype's header has no name: it is the header's edge (D-101).
			if entry.has("head"): text.text = ""
			var key: String = spec[2] if spec.size() > 2 else ""
			var linked: Dictionary = _linked_inputs.get(Vector2i(card.id, index), {})
			var target_link: bool = key == "target" and block["kind"] != "signal" and XREBlueprintTokens.targets_in_scene(_target_mode) \
					and XREBlueprintLinks.is_link(block, XREBlueprintLinks.TARGET) and not wired.has(index)
			if not linked.is_empty():
				# The wire from the variable's box is a link in the port (D-074).
				var variable := str(linked["variable"])
				_add_link(card, _row_point(card, row, true), XREBlueprintLinks.VARIABLE, linked["type"], variable if XREBlueprintLinks.shows_name(_link_preview) else "link",
						int(linked["getter"]), index, -1, variable)
			# With the member in the header the target row has only the wire, or a link's bare ring (D-101).
			elif target_link and bare:
				_add_target_link(card, block, _row_point(card, row, true), index, -1, true)
			# An adapter picks a member of its object (D-059); a call that takes the object
			# itself, as Rotate X, has none: its wire or link goes straight into the port (D-112).
			elif target_link and XREBlueprintTokens.adapter(_target_mode) and _has_member(block):
				_add_adapter(card, block, _row_point(card, row, true), true, index)
			elif target_link:
				_add_target_link(card, block, _row_point(card, row, true), index, -1)
				if not member_key.is_empty(): _add_member(card, text, member_key, str(params.get(member_key, "")), block)
			elif key == "target" and bare: pass
			elif key == "target" and XREBlueprintTokens.adapter(_target_mode) and block["kind"] != "signal":
				if not wired.has(index) and _has_member(block): _add_adapter(card, block, _row_point(card, row, true))
			elif key == "target" and not member_key.is_empty() and block["kind"] != "signal":
				_add_member(card, text, member_key, str(params.get(member_key, "")), block)
			elif key in tokens:
				_add_token(card, key, params.get(key), index, row, text, occupied, wired.has(index), false, XREBlueprintTokens.expression_of(block, key))
		elif entry.has("square"):
			var key: String = entry["square"]
			var point := _row_point(card, row, true)
			var square := BoxMesh.new()
			square.size = Vector3(0.0136, 0.0136, 0.0012)
			var socket_visual := XRERig.create_vr_mesh(square, shared_material(Color(1, 1, 1, 0.55), true))
			socket_visual.position = point
			card.node.add_child(socket_visual)
			var text := label(XREBlueprintFunctions.title_of(key) if not card.bead else "", 18)
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			text.position = point + Vector3(0.022, 0, 0)
			card.node.add_child(text)
			_add_token(card, key, params.get(key), -1, row, text, occupied, false, true, XREBlueprintTokens.expression_of(block, key))
		elif entry.has("source"):
			var text := _add_virtual(card, SOURCE, "signal", "Source", XREBlueprintGraph.OBJECT, row, true)
			var linked := XREBlueprintLinks.is_link(block, XREBlueprintLinks.TARGET)
			if heading_of(block) == XREFeatureSettings.MEMBER:
				if linked: _add_target_link(card, block, _row_point(card, row, true), -1, SOURCE, true)
			elif linked and XREBlueprintTokens.adapter(_target_mode): _add_adapter(card, block, _row_point(card, row, true), true, -1)
			elif linked: _add_target_link(card, block, _row_point(card, row, true), -1, SOURCE)
			# With the member in the header the Source has only its wire (D-101, D-107).
			if heading_of(block) == XREFeatureSettings.MEMBER: pass
			elif XREBlueprintTokens.member_on_card(_target_mode): _add_member(card, text, "signal", str(params.get("signal", "")), block)
			elif XREBlueprintTokens.adapter(_target_mode) and not linked: _add_adapter(card, block, _row_point(card, row, true))
		elif entry.has("variable"):
			var variable := graph.find_variable(str(params.get("variable", "")))
			var type := XREBlueprintGraph.port_type(XREBlueprintGraph.variable_type(variable)) if not variable.is_empty() else XREBlueprintGraph.VALUE
			var text := _add_virtual(card, VARIABLE, "variable", "Variable", type, row, true)
			# No name by the socket (D-061): the wire goes to the variable's box, which has it.
			if variable.is_empty(): _add_member(card, text, "", "choose a box", block)
			elif XREBlueprintLinks.is_link(block, XREBlueprintLinks.VARIABLE):
				var variable_name := str(variable["name"])
				var named := variable_name if XREBlueprintLinks.shows_name(_link_preview) else "link"
				_add_link(card, _row_point(card, row, true), XREBlueprintLinks.VARIABLE, type, "" if heading_of(block) == XREFeatureSettings.MEMBER else named,
						card.id, -1, VARIABLE, variable_name)
	for row: int in right.size():
		var entry := right[row]
		if entry.has("port"):
			var text := _add_port(card, outputs[entry["port"]], entry["port"], false, row)
			if entry.has("head"): text.text = ""
			# A Switch's case is its value's puck where its output's name is (D-140).
			if block["kind"] == "switch" and _value_mode != XREFeatureSettings.WINDOW and int(entry["port"]) < XREBlueprintGraph.pin_count(block):
				text.text = ""
				var case := XREBlueprintGraph.case_key(int(entry["port"]))
				_add_case_token(card, case, params.get(case), row)
			if card.headed and block["kind"] == "branch": _add_tab(card, card.outputs[int(entry["port"])], int(entry["port"]), str((outputs[int(entry["port"])] as Array)[0]))
			# A bead's outputs have small names outside it when it has more than one (D-103).
			if card.bead and right.size() > 1: _name_outside(text, str((outputs[entry["port"]] as Array)[0]))
		elif entry.has("finished"):
			var finished := _add_virtual(card, FINISHED, "wait", "Finished", XREBlueprintGraph.EXEC, row, false)
			if card.bead: _name_outside(finished, "Finished")
			card.finished = card.sockets.size() - 1
			card.waits = bool(params.get("wait", false))


## The value of a Switch's case [param key] as a puck in the row of its
## output, where the output's name would be, right by its port (D-140): the
## case is an output, so its value is never a plug or an input's socket.
func _add_case_token(card: Card, key: String, value: Variant, row: int) -> void:
	var shown := XREBlueprintTokens.shown(value, key, "")
	var width := XREBlueprintTokens.width(shown)
	var point := _row_point(card, row, false)
	var center := Vector3(card.width * 0.5 - CASE_INSET - width * 0.5, point.y, card.face + PUCK_DEPTH * 0.5 + 0.001)
	var token := make_token(value, key, width, false, false, false, -1, shown)
	token.position = center
	card.node.add_child(token)
	var socket := Socket.new()
	socket.kind = SQUARE
	socket.key = key
	socket.type = XREBlueprintTokens.color_type(value, key)
	socket.port = -1
	socket.center = center
	socket.size = Vector3(width, XREBlueprintTokens.HEIGHT + 0.004, PUCK_DEPTH + 0.004)
	socket.visual = token
	socket.text = token.get_meta(&"text") as Label3D if token.has_meta(&"text") else null
	socket.value = value
	card.sockets.append(socket)


## Puts a bead's output name [param text] small, outside it over its port (D-103).
func _name_outside(label_node: Label3D, text: String) -> void:
	label_node.text = text
	label_node.font_size = 13
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label_node.position += Vector3(0.022 + 0.012, 0.012, 0)


## A port-like socket that is not one of the block's ports: Finished, Source or Variable.
func _add_virtual(card: Card, kind: int, key: String, title: String, type: int, row: int, input: bool) -> Label3D:
	var point := _row_point(card, row, input)
	if type == XREBlueprintGraph.EXEC and card.headed: point.x = card.width * (-0.5 if input else 0.5)
	var mesh := _port_visual(type, type_color(type), false)
	mesh.position = point
	card.node.add_child(mesh)
	var socket := Socket.new()
	socket.kind = kind
	socket.key = key
	socket.type = type
	socket.port = 0 if kind == FINISHED else -1
	socket.center = point
	socket.size = Vector3(PORT_RADIUS * 2.0, PORT_RADIUS * 2.0, PORT_DEPTH * 2.0)
	socket.visual = mesh
	card.sockets.append(socket)
	# A bead has no room for a socket's name inside (D-103).
	var text := label(title if not card.bead else "", 18)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if input else HORIZONTAL_ALIGNMENT_RIGHT
	text.position = point + Vector3(0.022 if input else -0.022, 0, 0)
	card.node.add_child(text)
	return text


## The name of the target's member after [param after], as a small petal of
## its own with a gap before it, so that it doesn't run into the label
## (D-055); a socket whose trigger opens the member's petals (D-052).
func _add_member(card: Card, after: Label3D, key: String, member: String, block: Dictionary) -> void:
	# The ▸ says that the name is a choice: the trigger on it opens the object's petals (D-057).
	var shown := (member + " ▸" if not key.is_empty() else member) if not member.is_empty() else XREBlueprintTokens.member_placeholder(block)
	var pill := XREBlueprintPetals.make_pill(shown, 1.0 if not member.is_empty() else 0.6)
	var scale := 0.72
	var width := float(pill.get_meta(&"width")) * scale
	var start := after.position.x + text_width(after.text, 18) + 0.012
	width = minf(width, card.width * 0.5 - 0.012 - start)
	pill.scale = Vector3(minf(scale, width / float(pill.get_meta(&"width"))), scale, scale)
	pill.position = Vector3(start + width * 0.5, after.position.y, card.face + 0.002)
	card.node.add_child(pill)
	var socket := Socket.new()
	socket.kind = MEMBER
	socket.key = key
	socket.type = XREBlueprintGraph.OBJECT
	socket.center = pill.position
	socket.size = Vector3(maxf(width, 0.02) + 0.006, XREBlueprintPetals.PILL_HEIGHT * scale + 0.006, 0.008)
	socket.visual = pill
	socket.base_scale = pill.scale
	socket.value = member
	card.sockets.append(socket)


## The adapter of [param block]'s target (D-059): a plug in the port at
## [param point], in the colour of objects, with the member's name on it; the
## wire to the object leaves its far end ([method adapter_end]). It is a member
## socket: the trigger on it opens the object's petals, as the name does.
## With [param link] its pin is a link's ring (D-074), a link socket of input
## [param port] (-1 for an event's Source), and the wire to the object is hidden.
func _add_adapter(card: Card, block: Dictionary, point: Vector3, link: bool = false, port: int = -1) -> void:
	var shown := XREBlueprintTokens.adapter_text(block)
	var width := XREBlueprintTokens.width(shown)
	var plug := make_token(null, "", width, true, false, false, XREBlueprintGraph.OBJECT, shown)
	plug.position = Vector3(point.x, point.y, card.face)
	card.node.add_child(plug)
	var key := XREBlueprintTokens.member_key(block)
	var socket := Socket.new()
	socket.kind = MEMBER
	socket.key = key if not key.is_empty() else "target"
	socket.type = XREBlueprintGraph.OBJECT
	socket.center = Vector3(point.x - PLUG_GAP - width * 0.5, point.y, card.face + PLUG_DEPTH * 0.5)
	socket.size = Vector3(width + 0.006, 0.026 + 0.006, PLUG_DEPTH + 0.004)
	socket.visual = plug
	socket.base_scale = plug.scale
	socket.value = shown
	# A pin at the far end, as a port has (D-060): a neck and a port of the
	# object's colour, where the wire to the object goes in.
	var depth := PLUG_DEPTH * 0.5
	var edge := -PLUG_GAP - width
	if link:
		# A link's ring past the adapter's end instead of its pin (D-074): the object's
		# projection in it, or "link"; the wire it hides leaves its far side.
		var head := _make_link_head(XREBlueprintGraph.OBJECT, "" if XREBlueprintLinks.shows_projection(_link_preview) else "link")
		head.position = Vector3(edge - LINK_RING + 0.002, 0, depth)
		plug.add_child(head)
		if XREBlueprintLinks.shows_projection(_link_preview): head.set_meta(&"projection", true)
		card.sockets.append(socket)
		var ring := Socket.new()
		ring.kind = LINK
		ring.key = XREBlueprintLinks.TARGET
		ring.type = XREBlueprintGraph.OBJECT
		ring.port = port
		ring.link_kind = SOURCE if block["kind"] == "signal" else -1
		ring.flag_block = card.id
		ring.center = Vector3(point.x + head.position.x, point.y, card.face + depth)
		ring.size = Vector3(LINK_RING * 2.0 + 0.006, LINK_RING * 2.0 + 0.006, PLUG_DEPTH + 0.004)
		ring.visual = head
		ring.base_scale = head.scale
		ring.value = str((block["params"] as Dictionary).get("target", "."))
		ring.end = Vector3(point.x + head.position.x - LINK_RING, point.y, card.face + depth)
		plug.set_meta(&"adapter_end", ring.end)
		card.sockets.append(ring)
		return
	var pin_x := edge - PLUG_GAP - PORT_RADIUS
	var neck := CylinderMesh.new()
	neck.top_radius = 0.0045
	neck.bottom_radius = 0.0045
	neck.height = PLUG_GAP + PORT_RADIUS
	neck.radial_segments = 12
	var neck_mesh := XRERig.create_vr_mesh(neck, _token_shaded(type_color(XREBlueprintGraph.OBJECT)))
	neck_mesh.rotation.z = PI * 0.5
	neck_mesh.position = Vector3((edge + pin_x) * 0.5, 0, depth)
	plug.add_child(neck_mesh)
	var pin := _port_visual(XREBlueprintGraph.OBJECT, type_color(XREBlueprintGraph.OBJECT), _port_display == XREFeatureSettings.SPHERE)
	pin.position = Vector3(pin_x, 0, depth)
	plug.add_child(pin)
	plug.set_meta(&"pin", pin)
	socket.center.x -= (PLUG_GAP + PORT_RADIUS * 2.0) * 0.5
	socket.size.x += PLUG_GAP + PORT_RADIUS * 2.0
	plug.set_meta(&"adapter_end", Vector3(point.x + pin_x, point.y, card.face + depth))
	card.sockets.append(socket)


## Where the wire to the object leaves the adapter of block [param id], in the canvas's space; null without one.
func adapter_end(id: int) -> Variant:
	var card := _find_card(id)
	if card == null: return null
	for socket: Socket in card.sockets:
		if socket.kind == MEMBER and socket.visual != null and socket.visual.has_meta(&"adapter_end"):
			return card.node.transform * (socket.visual.get_meta(&"adapter_end") as Vector3)
	return null


## A static wire from the adapter of block [param id], leaving left, free towards the scene object.
func update_adapter_wire(link: Wire, id: int, start: Vector3, end: Vector3) -> void:
	_pick_version += 1
	var card := _find_card(id)
	var leave := -_side(card)
	# A Riser node's adapter lies along its Target pin, which turns to the object: the wire goes on the way
	# the pin points, from the adapter's end where the pin has turned it.
	if card != null and card.riser != null:
		for pin: XREBlueprintRiser.Pin in card.riser.pins:
			if pin.socket == null or pin.socket.kind != MEMBER: continue
			var turned: Variant = adapter_end(id) if _pull_to_scene(link, id, pin.index, end) else null
			if turned is Vector3: start = turned
			leave = (card.node.basis * card.directions[pin.index]).normalized()
			# A connector points up from its end: its wire to the object goes off level, towards it (D-186).
			if pin.mode == XREBlueprintRiser.Mode.CONNECTOR:
				var toward := card.node.basis.inverse() * (end - start)
				toward.y = 0.0
				leave = (card.node.basis * (toward.normalized() if not toward.is_zero_approx() else Vector3.BACK)).normalized()
	_lay(link, start, leave, end, Vector3.ZERO, _front(card))


## The link of [param block]'s target (D-074) in its input [param port] or its
## Source socket ([param kind]): its object's name or "link" on it, and a ring
## for the object's projection, which [XREBlueprints] puts in ([method target_heads]);
## [param bare] without a name, as the member is in the header (D-101).
func _add_target_link(card: Card, block: Dictionary, point: Vector3, port: int, kind: int, bare: bool = false) -> void:
	_add_link(card, point, XREBlueprintLinks.TARGET, XREBlueprintGraph.OBJECT, "" if bare else XREBlueprintLinks.target_text(block, _link_preview, _target_mode),
			card.id, port, kind, str((block["params"] as Dictionary).get("target", ".")), XREBlueprintLinks.shows_projection(_link_preview))


## A link (D-074) at [param point], the port of input [param port] or the
## socket of [param kind]: a plug saying [param text] in the colour of
## [param type], with a ring at its far end, where the wire it hides leaves.
## Its socket names the reference of [param key] held by block
## [param flag_block], [param value] — a variable's name or a target path.
## With [param projection] its ring waits for the object's projection.
func _add_link(card: Card, point: Vector3, key: String, type: int, text: String, flag_block: int, port: int, kind: int, value: String, projection: bool = false) -> void:
	var width := XREBlueprintTokens.width(text)
	# A bare ring says link where no projection comes in it (D-110).
	var link := make_link(text, width, type, "link" if text.is_empty() and not projection else "")
	link.position = Vector3(point.x, point.y, card.face)
	card.node.add_child(link)
	if projection: (link.get_meta(&"head") as Node3D).set_meta(&"projection", true)
	var socket := Socket.new()
	socket.kind = LINK
	socket.key = key
	socket.type = type
	socket.port = port
	socket.link_kind = kind
	socket.flag_block = flag_block
	# The pill and the ring; the plug's cap is left to the port it is in.
	var extent := width + LINK_RING * 2.0
	socket.center = Vector3(point.x - PLUG_GAP - extent * 0.5, point.y, card.face + PLUG_DEPTH * 0.5)
	socket.size = Vector3(extent + 0.006, 0.026 + 0.006, PLUG_DEPTH + 0.004)
	socket.visual = link
	socket.base_scale = link.scale
	socket.text = link.get_meta(&"text") as Label3D if link.has_meta(&"text") else null
	socket.value = value
	socket.end = link.position + (link.get_meta(&"end") as Vector3)
	card.sockets.append(socket)


## A link's mesh (D-074): a plug as a token's ([method make_token]), saying
## [param text], [param width] wide, in the colour of [param type], and its
## ring past the far end. Its ring's node is its "head" metadata, where the wire
## it hides leaves its "end", how far it reaches its "extent", its label its "text".
static func make_link(text: String, width: float, type: int, ring_text: String = "") -> Node3D:
	# A bare link (D-101) is its ring alone by the port, no plug (D-107).
	var bare := text.is_empty()
	var link := make_token(null, "", width, true, false, false, type, text) if not bare else Node3D.new()
	link.name = "Link"
	if bare: width = 0.0
	var head := _make_link_head(type, ring_text)
	head.position = Vector3((-PLUG_GAP - width - LINK_RING + 0.002) if not bare else -PORT_RADIUS - LINK_RING, 0, PLUG_DEPTH * 0.5)
	link.add_child(head)
	link.set_meta(&"head", head)
	link.set_meta(&"end", head.position + Vector3.LEFT * LINK_RING)
	link.set_meta(&"extent", (PLUG_GAP + width + LINK_RING * 2.0) if not bare else PORT_RADIUS + LINK_RING * 2.0)
	return link


## A link's ring in the colour of [param type], facing +Z on a dark disc, and
## [param text] in it if any. Its "inside" metadata is the node a projection goes in.
static func _make_link_head(type: int, text: String = "") -> Node3D:
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = LINK_RING * 0.72
		_ring_mesh.outer_radius = LINK_RING
		_ring_mesh.rings = 24
		_ring_mesh.ring_segments = 8
		_ring_fill = CylinderMesh.new()
		_ring_fill.top_radius = LINK_RING * 0.8
		_ring_fill.bottom_radius = LINK_RING * 0.8
		_ring_fill.height = 0.001
		_ring_fill.radial_segments = 20
	var head := Node3D.new()
	head.name = "LinkHead"
	var ring := XRERig.create_vr_mesh(_ring_mesh, _token_shaded(type_color(type)))
	ring.rotation.x = PI * 0.5
	head.add_child(ring)
	var fill := XRERig.create_vr_mesh(_ring_fill, _token_material(TOKEN_FACE))
	fill.rotation.x = PI * 0.5
	fill.position.z = -0.001
	head.add_child(fill)
	var inside := Node3D.new()
	inside.name = "Inside"
	inside.position.z = LINK_RING * 0.5
	head.add_child(inside)
	head.set_meta(&"inside", inside)
	if not text.is_empty():
		var word := label(text, 13)
		word.position.z = 0.0012
		word.sorting_offset = TOKEN_SORTING
		head.add_child(word)
	return head


## The rings of target links waiting for their object's projection (D-074):
## [code][block id, node to put it in][/code] for each; a ring filled once has children.
func target_heads() -> Array[Array]:
	var heads: Array[Array] = []
	for card: Card in _cards:
		for socket: Socket in card.sockets:
			if socket.kind != LINK or socket.key != XREBlueprintLinks.TARGET: continue
			var head := socket.visual if socket.visual.has_meta(&"inside") else socket.visual.get_meta(&"head") as Node3D
			if head.has_meta(&"projection"): heads.append([card.id, head.get_meta(&"inside")])
	return heads


## Where the wire that the link of [param key] on block [param id] hides
## leaves it, in the canvas's space; null without one.
func link_end(id: int, key: String) -> Variant:
	var card := _find_card(id)
	if card == null: return null
	for socket: Socket in card.sockets:
		if socket.kind == LINK and socket.key == key: return card.node.transform * socket.end
	return null


## The link socket of [param card] in input [param port] or in the socket of [param kind], or null.
func _link_socket(card: Card, port: int, kind: int) -> Socket:
	for socket: Socket in card.sockets:
		if socket.kind == LINK and socket.port == port and socket.link_kind == kind: return socket
	return null


## Hides the link of [param ref] while it is carried away (D-058, D-074), or shows it again.
func hide_link(ref: Dictionary, hidden: bool) -> void:
	_pick_version += 1
	var card := _find_card(int(ref["card"]))
	var socket := _link_socket(card, int(ref["port"]), int(ref["kind"])) if card != null else null
	if socket != null: socket.visual.visible = not hidden
	_merge_if_changed(card)


## The inline Get Variable (D-061) whose wire comes into input [param port] of block [param id], or -1.
func inline_getter(id: int, port: int) -> int:
	for wire: Wire in _wires:
		if wire.from == null and wire.to.id == id and wire.to_port == port: return wire.getter
	return -1


## The link the last ray hit, as a ref of [XREBlueprintLinks], or empty.
func get_hit_link() -> Dictionary:
	var card := _find_card(_hit_id)
	if card == null or _hit_socket < 0 or _hit_socket >= card.sockets.size() or card.sockets[_hit_socket].kind != LINK: return {}
	var socket := card.sockets[_hit_socket]
	return XREBlueprintLinks.ref(socket.flag_block, socket.key, card.id, socket.port, socket.link_kind)


## What the link the last ray hit stands for: a variable's name or a target path; empty for none.
func get_hit_link_value() -> String:
	var card := _find_card(_hit_id)
	if card == null or _hit_socket < 0 or _hit_socket >= card.sockets.size() or card.sockets[_hit_socket].kind != LINK: return ""
	return str(card.sockets[_hit_socket].value)


## The input port of the socket the last ray hit — a token's or a link's — or -1.
func get_hit_socket_port() -> int:
	var card := _find_card(_hit_id)
	return card.sockets[_hit_socket].port if card != null and _hit_socket >= 0 and _hit_socket < card.sockets.size() else -1


## Where the reference [param ref] goes into its card, in the canvas's space:
## its input port or its Source or Variable socket (D-074).
func ref_point(ref: Dictionary) -> Vector3:
	var card := _find_card(int(ref["card"]))
	if card == null: return Vector3.ZERO
	if int(ref["kind"]) in [SOURCE, VARIABLE]: return socket_position(card.id, int(ref["kind"]))
	return _port_position(card, int(ref["port"]), true) if int(ref["port"]) >= 0 else card.node.position


## The wire the variable reference [param ref] is drawn as — from a box to a
## port or to a Variable socket — or null (D-074); a target's is [XREBlueprints]'s.
## Its tube up to its first bend (D-081), [method show_ref_wire] shows all of it.
func ref_wire(ref: Dictionary) -> XREGraphWire:
	var wire := _ref_wire(ref)
	return wire.mesh if wire != null else null


## Shows or hides every tube and knot of the wire of the variable reference [param ref] (D-074, D-081).
func show_ref_wire(ref: Dictionary, shown: bool) -> void:
	_pick_version += 1
	var wire := _ref_wire(ref)
	if wire != null: set_wire_shown(wire, shown)


func _ref_wire(ref: Dictionary) -> Wire:
	if ref["key"] != XREBlueprintLinks.VARIABLE: return null
	if int(ref["kind"]) == VARIABLE:
		for link: Wire in _variable_links:
			if link.from.id == int(ref["card"]): return link
		return null
	for wire: Wire in _wires:
		if wire.getter == int(ref["block"]): return wire
	return null


## The nearest drawn wire from a variable's box — to a port or to a Variable
## socket — that is not a link yet, on the ray from [param origin] along
## [param direction] (global) within [param maximum] (D-074): its distance, or
## -1. [method get_wire_ref] and [method get_wire_point] say which and where.
## Target wires are [XREBlueprints]'s. The wires test the ray natively
## ([method XREGraphWire.intersect_ray]): it may run every frame.
func intersect_link_wire(origin: Vector3, direction: Vector3, maximum: float) -> float:
	_wire_ref = {}
	if not is_visible_in_tree(): return -1.0
	var nearest := maximum
	var found := false
	for wire: Wire in _wires:
		if wire.variable.is_empty() or wire.link != null or not wire.mesh.visible: continue
		var hit := intersect_wire(wire, origin, direction, nearest)
		if hit < 0.0: continue
		nearest = hit
		found = true
		_wire_ref = XREBlueprintLinks.ref(wire.getter, XREBlueprintLinks.VARIABLE, wire.to.id, wire.to_port, -1)
	for link: Wire in _variable_links:
		if link.link != null or not link.mesh.visible: continue
		var hit := intersect_wire(link, origin, direction, nearest)
		if hit < 0.0: continue
		nearest = hit
		found = true
		_wire_ref = XREBlueprintLinks.ref(link.from.id, XREBlueprintLinks.VARIABLE, link.from.id, -1, VARIABLE)
	if not found: return -1.0
	_wire_point = origin + direction * nearest
	return nearest


## Where the ray from [param origin] along [param direction] (global) meets
## [param wire] nearer than [param maximum], as [method intersect_link_wire]
## takes it (D-074): natively, on each of its tubes (D-081); -1 for nowhere.
func intersect_wire(wire: Wire, origin: Vector3, direction: Vector3, maximum: float) -> float:
	var found := -1.0
	# The ends of a bent wire's tubes are its knots, not ports: they keep no margin (D-090).
	var margin := WIRE_MARGIN if wire.pieces.size() == 1 else 0.0
	for piece: XREGraphWire in wire.pieces:
		var hit := piece.intersect_ray(origin, direction, WIRE_REACH, maximum, margin)
		if hit < 0.0: continue
		maximum = hit
		found = hit
	return found


## The ref of the wire the last [method intersect_link_wire] hit, or empty.
func get_wire_ref() -> Dictionary:
	return _wire_ref


## Where the last [method intersect_link_wire] met its wire, global.
func get_wire_point() -> Vector3:
	return _wire_point


## A token of [param value] for parameter [param key]: a puck in a slot at the
## right of its row, or after its label if the row has an output; a plug in
## the port, or in the square socket with [param square]. Under a wire a puck
## is faint and a plug is out.
func _add_token(card: Card, key: String, value: Variant, port: int, row: int, after: Label3D, occupied: bool, wired: bool, square: bool, expression: String = "") -> void:
	var plug := _value_mode == XREFeatureSettings.PLUGS
	if plug and wired: return
	var empty := value == null
	# A value typed as an expression shows it as typed (D-063).
	var shown := XREBlueprintTokens.shown(value, key, expression) if not empty else "0.00"
	# An oval's ports have no names: its second and third tokens say theirs, "min 0" (D-100); so do a bead's of two values or more (D-103).
	if (card.shape == XREBlueprintShapes.Shape.OVAL and row > 0) or card.named_tokens: shown = "%s %s" % [key, shown]
	var width := XREBlueprintTokens.width(shown)
	var point := _row_point(card, row, true)
	var center: Vector3
	if plug:
		center = Vector3(point.x - PLUG_GAP - width * 0.5, point.y, card.face + PLUG_DEPTH * 0.5)
	elif card.shape != XREBlueprintShapes.Shape.NONE:
		# A sign has no room inside: a puck lies left of its port (D-100).
		center = Vector3(point.x - 0.016 - width * 0.5, point.y, card.face + PUCK_DEPTH * 0.5 + 0.001)
	elif occupied:
		center = Vector3(after.position.x + text_width(after.text, 18) + 0.008 + width * 0.5, point.y, card.face + PUCK_DEPTH * 0.5 + 0.001)
	else:
		center = Vector3(card.width * 0.5 - 0.016 - width * 0.5, point.y, card.face + PUCK_DEPTH * 0.5 + 0.001)
	var token: Node3D
	if empty:
		# Its token taken out (D-054): nothing is drawn (D-058), but the socket
		# still takes a token back where it was.
		token = Node3D.new()
		token.position = center
	else:
		token = make_token(value, key, width, plug, square, wired, -1, shown)
		token.position = center if not plug else Vector3(point.x, point.y, card.face)
	card.node.add_child(token)
	var socket := Socket.new()
	socket.kind = SQUARE if square else TOKEN
	socket.key = key
	socket.type = XREBlueprintTokens.color_type(value, key)
	socket.port = port
	socket.center = center
	socket.size = Vector3(width, XREBlueprintTokens.HEIGHT + 0.004, PLUG_DEPTH if plug else PUCK_DEPTH + 0.004)
	socket.visual = token
	socket.text = token.get_meta(&"text") as Label3D if token.has_meta(&"text") else null
	socket.wired = wired
	socket.value = value
	card.sockets.append(socket)


## A token's mesh, [param width] wide (D-052): a solid piece with rounded
## ends, its sides in its type's color shaded by the view angle, its front
## dark with its value. A puck is centered on its origin; with [param plug] a
## plug's cap is at its origin, in the port, and its body to the left (a
## square cap with [param square]). Under a wire it is [param faded]. Its
## label is its "text" metadata. The body and the front are one mesh each,
## shared by tokens of the same size. [param size] gives its height and depth
## instead of the kind's.
static func make_token(value: Variant, key: String, width: float, plug: bool, square: bool, faded: bool, type: int = -1, shown: String = "", centred: bool = false, size: Vector2 = Vector2.ZERO) -> Node3D:
	var token := Node3D.new()
	token.name = "Token"
	var border := type_color(type if type >= 0 else XREBlueprintTokens.color_type(value, key))
	var alpha := FADED if faded else 1.0
	var height := 0.026 if plug else XREBlueprintTokens.HEIGHT
	var depth := PLUG_DEPTH if plug else PUCK_DEPTH
	if size != Vector2.ZERO:
		height = size.x
		depth = size.y
	var shapes := _token_meshes(width, height, depth, plug, square, centred)
	var body := XRERig.create_vr_mesh(shapes[0], _token_shaded(Color(border, alpha)))
	token.add_child(body)
	var face := XRERig.create_vr_mesh(shapes[1], _token_material(Color(TOKEN_FACE, alpha)))
	face.set_meta(&"face", true)
	token.add_child(face)
	var left := -PLUG_GAP - width * 0.5 if plug else 0.0
	var front := depth * 0.5 + 0.0009 + (depth * 0.5 if plug and not centred else 0.0)
	var text := label(shown if not shown.is_empty() else XREBlueprintTokens.text(value, key), 16)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.position = Vector3(left, 0, front + 0.0003)
	text.modulate = Color(1, 1, 1, alpha)
	# Sorted after the face it lies on: from some angles the face's center came nearer and covered it.
	text.sorting_offset = TOKEN_SORTING
	token.add_child(text)
	if value is Color:
		var swatch := QuadMesh.new()
		swatch.size = Vector2(0.012, 0.012)
		var chip := XRERig.create_vr_mesh(swatch, _token_material(value as Color))
		chip.position = Vector3(left - width * 0.5 + height * 0.5 + 0.004, 0, front + 0.0002)
		chip.sorting_offset = TOKEN_SORTING
		token.add_child(chip)
		text.position.x = left + 0.006
	token.set_meta(&"text", text)
	return token


static var _token_shapes: Dictionary[String, Array] = {}


## The body and the front of a token of this size, built once for each size.
static func _token_meshes(width: float, height: float, depth: float, plug: bool, square: bool, centred: bool) -> Array:
	var key := "%d:%d:%d:%s:%s:%s" % [roundi(width * 1000.0), roundi(height * 1000.0), roundi(depth * 1000.0), plug, square, centred]
	if _token_shapes.has(key): return _token_shapes[key]
	var left := -PLUG_GAP - width * 0.5 if plug else 0.0
	var center_z := depth * 0.5 if plug and not centred else 0.0
	# The neck and the cap of a plug lie on a card's face; of a centred one, in its middle.
	var neck_z := 0.0 if centred else 0.003
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_pill(body, Vector3(left, 0, center_z), width, height, depth)
	if plug:
		var neck := CylinderMesh.new()
		neck.top_radius = 0.0045
		neck.bottom_radius = 0.0045
		neck.height = PLUG_GAP
		neck.radial_segments = 12
		body.append_from(neck, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-PLUG_GAP * 0.5, 0, neck_z)))
		if square:
			var box := BoxMesh.new()
			box.size = Vector3(0.017, 0.017, 0.006)
			body.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, neck_z)))
		else:
			var disc := CylinderMesh.new()
			disc.top_radius = PORT_RADIUS * 1.05
			disc.bottom_radius = PORT_RADIUS * 1.05
			disc.height = 0.006
			disc.radial_segments = 24
			body.append_from(disc, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, neck_z)))
	body.generate_normals()
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_pill(face, Vector3(left, 0, center_z + depth * 0.5 + 0.0004), width - 0.004, height - 0.005, 0.0008)
	var shapes := [body.commit(), face.commit()]
	_token_shapes[key] = shapes
	return shapes


## A pill [param width] by [param height], [param depth] thick, centered at [param center]: a box with round ends.
static func _append_pill(surface: SurfaceTool, center: Vector3, width: float, height: float, depth: float) -> void:
	var middle := BoxMesh.new()
	middle.size = Vector3(maxf(width - height, 0.001), height, depth)
	surface.append_from(middle, 0, Transform3D(Basis.IDENTITY, center))
	for side: float in [-1.0, 1.0]:
		var end := CylinderMesh.new()
		end.top_radius = height * 0.5
		end.bottom_radius = height * 0.5
		end.height = depth
		end.radial_segments = 16
		surface.append_from(end, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), center + Vector3(side * (width - height) * 0.5, 0, 0)))


static func _token_material(color: Color) -> Material:
	if not _token_materials.has(color): _token_materials[color] = material(color, true)
	return _token_materials[color]


static var _token_shader: Shader
static var _shaded_materials: Dictionary[Color, Material] = {}


## Unlit as the cards, but shaded by the view angle, as wires are, so that a token reads as a solid.
static func _token_shaded(color: Color) -> Material:
	if _shaded_materials.has(color): return _shaded_materials[color]
	if _token_shader == null:
		_token_shader = Shader.new()
		_token_shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = tint.rgb * mix(0.5, 1.0, sqrt(facing));
	ALPHA = tint.a;
}
"""
	var result := ShaderMaterial.new()
	result.shader = _token_shader
	result.render_priority = Material.RENDER_PRIORITY_MAX
	result.set_shader_parameter(&"tint", color)
	_shaded_materials[color] = result
	return result


## Width of [param text] on a card's label of [param font_size], in meters.
static func text_width(text: String, font_size: int) -> float:
	return XRERig.vr_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * LABEL_PIXEL


## Builds the variables' boxes at their places (D-078) and the wires of the Variable sockets to them (D-052).
func _build_boxes(graph: XREBlueprintGraph) -> void:
	_boxes.visible = _variable_mode == XREFeatureSettings.BOXES
	if not _boxes.visible:
		_boxes.rebuild(XREBlueprintGraph.new(), {}, _value_mode, {})
		_boxes.visible = false
		return
	var used: Dictionary[String, bool] = {}
	for block: Dictionary in graph.nodes:
		if block["kind"] in ["get_variable", "set_variable"]: used[str(block["params"]["variable"])] = true
	# Turned as the cards are, with the display they are rebuilt for (D-090).
	_boxes.face(_head_position, _faces_user and _facing != XREFeatureSettings.OFF)
	_boxes.rebuild(graph, _box_places(graph), _value_mode, used, _composite == XREFeatureSettings.SPLIT, _style == XREFeatureSettings.ARCHETYPES, _port_shapes, riser())
	for card: Card in _cards:
		var block := graph.find_node(card.id)
		for index: int in card.sockets.size():
			if card.sockets[index].kind != VARIABLE: continue
			var variable := str((block["params"] as Dictionary).get("variable", ""))
			if not _boxes.has_box(variable): continue
			var link := Wire.new()
			link.from = card
			link.socket = index
			link.variable = variable
			link.owner = card.id
			link.edge = link_key(card.id, true)
			link.stored = XREBlueprintGraph.VARIABLE_BENDS
			# A Set writes its box: an archetypes' box takes it at its top (D-106).
			link.writes = block["kind"] == "set_variable"
			# A link in the socket hides its wire, faint while drawn (D-074).
			link.link = _link_socket(card, -1, VARIABLE)
			_add_wire(link, type_color(card.sockets[index].type), block)
			if link.link != null: set_wire_seen(link, &"link", LINK_SEEN)
			_variable_links.append(link)


func _add_frame(card: Card, size: Vector3, cuboid: bool) -> void:
	# Four coplanar border strips, or a cuboid's twelve edges, share one draw call, built only on document changes.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if cuboid:
		for axis: int in 3:
			for first: float in [-1.0, 1.0]:
				for second: float in [-1.0, 1.0]:
					var edge := BoxMesh.new()
					var dimensions := Vector3.ONE * 0.0015
					dimensions[axis] = size[axis] + 0.0015
					edge.size = dimensions
					var corner := Vector3.ZERO
					corner[(axis + 1) % 3] = size[(axis + 1) % 3] * first * 0.5
					corner[(axis + 2) % 3] = size[(axis + 2) % 3] * second * 0.5
					surface.append_from(edge, 0, Transform3D(Basis.IDENTITY, corner))
		card.frame = XRERig.create_vr_mesh(surface.commit(), _frame_material)
		# Its material is the selection's and the focus's ([method _paint_frame]).
		card.frame.set_meta(&"painted", true)
		card.node.add_child(card.frame)
		return
	for axis: int in 2:
		for side: float in [-1.0, 1.0]:
			var shape := BoxMesh.new()
			var dimensions := Vector3.ONE * 0.001
			dimensions[axis] = size[axis]
			shape.size = dimensions
			var point := Vector3(0, 0, 0.001)
			point[1 - axis] = size[1 - axis] * side * 0.5
			surface.append_from(shape, 0, Transform3D(Basis.IDENTITY, point))
	card.frame = XRERig.create_vr_mesh(surface.commit(), _frame_material)
	card.frame.set_meta(&"painted", true)
	card.node.add_child(card.frame)


func _find_card(id: int) -> Card:
	for card: Card in _cards:
		if card.id == id: return card
	return null


## Graph materials Shared (D-167): the parts' materials and meshes of one look are made once and shared,
## so that the renderer sorts and binds fewer of them. Nothing changes a shared one in place: a look of its
## own (focus, a texture) is a copy ([method XREBlueprintFocus.variant]). Per part: a new one each time, as before.
static var share_parts := true
static var _shared_materials: Dictionary = {}
static var _shared_meshes: Dictionary = {}
## Entries the caches keep at most; past it they start again (parts keep theirs).
const SHARED_LIMIT := 4096


## Whether the parts' materials and meshes are shared (D-167). Forgets the shared ones on a change.
static func set_sharing(shared: bool) -> void:
	share_parts = shared
	_shared_materials.clear()
	_shared_meshes.clear()


## The materials shared now, by their look (for the tests).
static func shared_materials() -> Dictionary:
	return _shared_materials


## A material or mesh shared under [param key], made by [param make] the first time; made anew without sharing.
static func _shared_material(key: Array, make: Callable) -> Material:
	if not share_parts: return make.call()
	if _shared_materials.has(key): return _shared_materials[key]
	if _shared_materials.size() >= SHARED_LIMIT: _shared_materials.clear()
	var result: Material = make.call()
	_shared_materials[key] = result
	return result


static func _shared_mesh(key: Array, make: Callable) -> Mesh:
	if not share_parts: return make.call()
	if _shared_meshes.has(key): return _shared_meshes[key]
	if _shared_meshes.size() >= SHARED_LIMIT: _shared_meshes.clear()
	var result: Mesh = make.call()
	_shared_meshes[key] = result
	return result


## [method material] for a part that keeps it as it is (D-167): shared by every part of the same look,
## with [param texture] as its albedo. Never change the result; [method material] makes one to change.
static func shared_material(color: Color, overlay: bool = false, texture: Texture2D = null) -> StandardMaterial3D:
	return _shared_material([&"plain", color, overlay, texture], func() -> Material:
		var result := material(color, overlay)
		if texture != null: result.albedo_texture = texture
		return result) as StandardMaterial3D


## A box of [param size], shared as [method shared_material] is.
static func shared_box(size: Vector3) -> BoxMesh:
	return _shared_mesh([&"box", size], func() -> Mesh:
		var box := BoxMesh.new()
		box.size = size
		return box) as BoxMesh


## Shared unlit materials keep graph geometry readable independently of scene lighting.
static func material(color: Color, overlay: bool = false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.albedo_color = color
	if overlay:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		result.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		result.render_priority = Material.RENDER_PRIORITY_MAX
	return result


## Unlit like the cards, but shaded by the view angle so the tube reads as round. ALPHA keeps
## it in the transparent pass above the scene dimmer, with the overlays' render priority.
## [param grow] thickens the tube by that many meters around, along its normals.
static func wire_material(color: Color, grow: float = 0.0) -> ShaderMaterial:
	return _shared_material([&"wire", color, grow], _new_wire_material.bind(color, grow)) as ShaderMaterial


static func _new_wire_material(color: Color, grow: float) -> ShaderMaterial:
	if _wire_shader == null:
		_wire_shader = Shader.new()
		_wire_shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float grow = 0.0;
void vertex() { VERTEX += NORMAL * grow; }
void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = tint.rgb * mix(0.45, 1.0, sqrt(facing));
	ALPHA = 1.0;
}
"""
	var result := ShaderMaterial.new()
	result.shader = _wire_shader
	result.render_priority = Material.RENDER_PRIORITY_MAX
	result.set_shader_parameter(&"tint", color)
	result.set_shader_parameter(&"grow", grow)
	return result


static var _strand_shader: Shader
static var _ribbon: QuadMesh
var _plate_materials: Dictionary[Color, Material] = {}


## A collection's wire of two strands (D-143): [param outer] where the tube
## turns away, [param core] in its middle facing the head, a little thicker.
static func strand_material(outer: Color, core: Color) -> ShaderMaterial:
	return _shared_material([&"strand", outer, core], _new_strand_material.bind(outer, core)) as ShaderMaterial


static func _new_strand_material(outer: Color, core: Color) -> ShaderMaterial:
	if _strand_shader == null:
		_strand_shader = Shader.new()
		_strand_shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float grow = 0.0;
void vertex() { VERTEX += NORMAL * grow; }
void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = facing > 0.82 ? core.rgb : tint.rgb * mix(0.45, 1.0, sqrt(facing));
	ALPHA = 1.0;
}
"""
	var result := ShaderMaterial.new()
	result.shader = _strand_shader
	result.render_priority = Material.RENDER_PRIORITY_MAX
	result.set_shader_parameter(&"tint", outer)
	result.set_shader_parameter(&"core", core)
	result.set_shader_parameter(&"grow", LIT_WIRE_GROW * 0.6)
	return result


## Fixed-orientation text on the VR layer, independent of scene lighting.
static func label(text: String, font_size: int) -> Label3D:
	var result := XRERig.create_vr_label(font_size, 0.0007)
	result.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	result.render_priority = Material.RENDER_PRIORITY_MAX
	result.text = text
	return result
