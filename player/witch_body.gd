class_name WitchBody extends Node3D
## Her body: a small skeleton of hip, knee, shoulder and elbow joints, so the walk,
## the jump and the cast come from the joints and not from a bobbing box.
##
## The rig faces +Z. The hips sit at HIP_Y, the legs hang under them, and the torso
## carries the arms, the head and the hat. Every joint is moved toward a target angle
## each frame, so a change from walking to standing to casting is a blend and not a snap.
##
## What she wears is built from Wardrobe, so a new dress or hat appears the moment it is
## chosen. Her skin and her face come from Wardrobe too: a new skin rebuilds the whole
## body, a new face rebuilds only the head. Each eye is a painted picture on a small
## dome, so a new iris or a heavier lid costs no new shapes. The rake she calls her wand
## sits in the right hand and lifts when she casts.

## The skin she has if Wardrobe holds nothing yet.
const SKIN := Color(0.95, 0.80, 0.66)
const HAIR := Color(0.30, 0.19, 0.14)
const EYE := Color(0.17, 0.12, 0.14)
## The white of an eye, and the faint pink in its corners.
const EYE_WHITE := Color(0.98, 0.97, 0.94)
const EYE_PINK := Color(0.9, 0.74, 0.72)
const MOUTH := Color(0.67, 0.39, 0.37)
const CAPE_COLOUR := Color(0.26, 0.16, 0.40)
const BOOT := Color(0.22, 0.17, 0.22)
const RAKE_WOOD := Color(0.55, 0.4, 0.25)
const RAKE_METAL := Color(0.6, 0.6, 0.62)

## The hip joint. The legs are 0.4 m long, so her feet stand on y = 0.
const HIP_Y := 0.4
## How far a hip swings per metre walked.
const STRIDE := 1.35
## How quickly a joint reaches its target. Higher is stiffer.
const FOLLOW := 22.0
const CAST_TIME := 0.42
## A rake swing: the arm goes up and forward, then down across her.
const SWING_TIME := 0.24

var _rig: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _wand: Node3D
var _cape: MeshInstance3D
var _cape_pivot: Node3D
## The dress and hat meshes, so a new outfit replaces the old one.
var _cloth: Array[Node] = []

## The colour her skin is built with, and the skin and face she was last built from.
var _skin := SKIN
var _skin_id := ""
var _face_id := ""

## The painted eyes: one picture for each iris, skin and lid, one material for each
## picture, and one dome mesh for all of them.
static var _eye_pictures: Dictionary = {}
static var _eye_materials: Dictionary = {}
static var _eye_mesh: ArrayMesh

var _walk := 0.0
var _breath := 0.0
var _cast := 0.0
var _swing := 0.0
var _flare := 1.0


func _ready() -> void:
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	_skin = Wardrobe.skin_colour()
	_skin_id = Wardrobe.skin_id()
	_face_id = Wardrobe.face_id()
	_build_skeleton()
	Wardrobe.changed.connect(_on_wardrobe_changed)
	rebuild_outfit()


func _on_wardrobe_changed() -> void:
	## A new skin changes every limb and a new face changes the head, so the body is built
	## again for both. Anything else is cloth.
	if Wardrobe.skin_id() != _skin_id or Wardrobe.face_id() != _face_id:
		rebuild_body()
	else:
		rebuild_outfit()


func rebuild_body() -> void:
	## The rig is dropped whole and built again with the new skin. Her place in the room
	## stays put: this node does not move.
	if _rig != null and is_instance_valid(_rig):
		remove_child(_rig)
		_rig.queue_free()
	_rig = null
	_legs.clear()
	_knees.clear()
	_arms.clear()
	_elbows.clear()
	_hands.clear()
	_cloth.clear()
	_skin = Wardrobe.skin_colour()
	_skin_id = Wardrobe.skin_id()
	_face_id = Wardrobe.face_id()
	_build_skeleton()
	rebuild_outfit()


## ------------------------------------------------------------------ the skeleton

func _build_skeleton() -> void:
	# The body can be built again for a new skin, so the rig is made here when it is
	# missing and the joints are hung under it.
	if _rig == null:
		_rig = Node3D.new()
		_rig.name = "Rig"
		add_child(_rig)
	_hips = Node3D.new()
	_hips.position = Vector3(0.0, HIP_Y, 0.0)
	_rig.add_child(_hips)
	_torso = Node3D.new()
	_hips.add_child(_torso)

	# the seat, so the skirt has something under it
	var seat := Grey.mesh_sphere(_hips, Vector3.ZERO, 0.095, _skin)
	seat.scale = Vector3(1.0, 0.8, 0.9)

	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var leg := Node3D.new()
		leg.position = Vector3(side_f * 0.062, 0.0, 0.0)
		_hips.add_child(leg)
		_legs.append(leg)
		_capsule(leg, Vector3(0.0, -0.09, 0.0), 0.048, 0.2, _skin)
		var knee := Node3D.new()
		knee.position = Vector3(0.0, -0.18, 0.0)
		leg.add_child(knee)
		_knees.append(knee)
		_capsule(knee, Vector3(0.0, -0.085, 0.0), 0.04, 0.17, _skin)
		# a small boot: the sole reaches y = 0 when the leg is straight
		Grey.mesh_box(knee, Vector3(0.0, -0.195, 0.035), Vector3(0.078, 0.05, 0.15), BOOT)
		Grey.mesh_sphere(knee, Vector3(0.0, -0.155, -0.025), 0.045, BOOT)

	# the waist and chest, then the short neck that holds the head clear
	Grey.mesh_sphere(_torso, Vector3(0.0, 0.02, 0.0), 0.088, _skin)
	var chest := _capsule(_torso, Vector3(0.0, 0.09, 0.0), 0.082, 0.17, _skin)
	chest.scale = Vector3(1.0, 1.0, 0.85)
	Grey.mesh_cylinder(_torso, Vector3(0.0, 0.19, 0.0), 0.032, 0.07, _skin)

	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.32, 0.005)
	_torso.add_child(_head)
	_build_head()

	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var arm := Node3D.new()
		arm.position = Vector3(side_f * 0.115, 0.15, 0.0)
		arm.rotation.z = side_f * 0.1
		_torso.add_child(arm)
		_arms.append(arm)
		_capsule(arm, Vector3(0.0, -0.07, 0.0), 0.032, 0.15, _skin)
		var elbow := Node3D.new()
		elbow.position = Vector3(0.0, -0.14, 0.0)
		arm.add_child(elbow)
		_elbows.append(elbow)
		_capsule(elbow, Vector3(0.0, -0.065, 0.0), 0.028, 0.14, _skin)
		var hand := Node3D.new()
		hand.position = Vector3(0.0, -0.14, 0.0)
		elbow.add_child(hand)
		_hands.append(hand)
		Grey.mesh_sphere(hand, Vector3(0.0, -0.015, 0.0), 0.038, _skin)

	# the cape hangs from the shoulders, so it swings with the torso
	_cape_pivot = Node3D.new()
	_cape_pivot.position = Vector3(0.0, 0.17, -0.075)
	_torso.add_child(_cape_pivot)
	_cape = Grey.mesh_box(_cape_pivot, Vector3(0.0, -0.18, -0.01), Vector3(0.24, 0.36, 0.02),
		CAPE_COLOUR)

	# the rake she decided was a wand, in her right hand
	_wand = Node3D.new()
	_wand.position = Vector3(0.0, -0.01, 0.02)
	_wand.rotation = Vector3(-0.4, 0.0, 0.12)
	_hands[1].add_child(_wand)
	_capsule(_wand, Vector3(0.0, 0.2, 0.0), 0.011, 0.48, RAKE_WOOD)
	Grey.mesh_box(_wand, Vector3(0.0, 0.45, 0.0), Vector3(0.16, 0.018, 0.026), RAKE_METAL)
	for tine in 4:
		Grey.mesh_box(_wand, Vector3((float(tine) - 1.5) * 0.042, 0.47, 0.035),
			Vector3(0.012, 0.06, 0.012), RAKE_METAL, Vector3(0.25, 0.0, 0.0))
	Grey.mesh_box(_wand, Vector3(0.0, 0.08, 0.022), Vector3(0.05, 0.03, 0.02),
		Color(0.7, 0.3, 0.4))


func _build_head() -> void:
	## The skull, cheeks, ears and nose are the same on every face. The eyes and the
	## mouth are what make one face unlike the next.
	var face := Wardrobe.worn_face()
	var style := int(face.get("style", 0))
	var eye: Color = face.get("eye", EYE)
	var skull := Grey.mesh_sphere(_head, Vector3.ZERO, 0.11, _skin)
	skull.scale = Vector3(0.95, 1.05, 0.95)
	for side in [-1.0, 1.0]:
		_ear(float(side))
	_build_nose()
	match style:
		1:
			_bright_face(eye)
		2:
			_sleepy_face(eye)
		3:
			_fierce_face(eye)
		_:
			_round_face(eye)


func _ear(side: float) -> void:
	## A shell with a fold in it, instead of a plain ball.
	var ear := Grey.mesh_sphere(_head, Vector3(side * 0.103, 0.0, -0.012), 0.026, _skin)
	ear.scale = Vector3(0.45, 1.0, 0.85)
	var fold := Grey.mesh_sphere(_head, Vector3(side * 0.112, -0.002, -0.004), 0.014,
		_skin.darkened(0.16))
	fold.scale = Vector3(0.28, 0.9, 0.72)


func _build_nose() -> void:
	## A slim bridge, a small round tip, two wings and two dark nostrils.
	Grey.mesh_cylinder(_head, Vector3(0.0, 0.002, 0.0965), 0.008, 0.044, _skin,
		Vector3(-0.14, 0.0, 0.0), 0.005)
	var tip := Grey.mesh_sphere(_head, Vector3(0.0, -0.021, 0.0990), 0.0115, _skin)
	tip.scale = Vector3(1.05, 0.95, 1.0)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var wing := Grey.mesh_sphere(_head, Vector3(side_f * 0.011, -0.0285, 0.0935), 0.008, _skin)
		wing.scale = Vector3(1.0, 0.8, 0.9)
		var nostril := Grey.mesh_sphere(_head, Vector3(side_f * 0.007, -0.0335, 0.0995),
			0.0022, _skin.darkened(0.45))
		nostril.scale = Vector3(1.1, 0.55, 0.3)


## ------------------------------------------------------------------ the eyes

func _eye(side: float, iris: Color, width: float, lid: float) -> void:
	## An eye is a small picture on a shallow dome. The texture holds the white, the
	## iris, the pupil and the lid, so a face looks different without new shapes.
	## `width` sizes the whole eye and `lid` runs from 0 (wide open) to 1 (shut).
	var at := Vector3(side * 0.0435, 0.004, 0.0952)
	var yaw := side * 0.40
	var mi := MeshInstance3D.new()
	mi.mesh = _eye_dome()
	mi.material_override = _eye_material(iris, lid)
	mi.scale = Vector3(width * 0.5, width * 0.39, width * 0.13)
	mi.position = at + Vector3(sin(yaw), 0.0, cos(yaw)) * -0.0006
	mi.rotation.y = yaw
	_head.add_child(mi)


static func _eye_dome() -> ArrayMesh:
	## A shallow round dome, one unit across, with a picture laid on it as seen from
	## the front. The back is never seen: it sits inside the head.
	if _eye_mesh != null:
		return _eye_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var segs := 20
	var depth := 0.55
	for ring in rings + 1:
		var rr := float(ring) / float(rings)
		for s in segs:
			var a := TAU * float(s) / float(segs)
			var x := cos(a) * rr
			var y := sin(a) * rr
			var z := sqrt(maxf(0.0, 1.0 - rr * rr)) * depth
			st.set_uv(Vector2(0.5 + x * 0.5, 0.5 - y * 0.5))
			st.set_normal(Vector3(x, y, z / (depth * depth)).normalized())
			st.add_vertex(Vector3(x, y, z))
	for ring in rings:
		for s in segs:
			var i0 := ring * segs + s
			var i1 := ring * segs + (s + 1) % segs
			var i2 := (ring + 1) * segs + s
			var i3 := (ring + 1) * segs + (s + 1) % segs
			st.add_index(i0)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i3)
	_eye_mesh = st.commit()
	return _eye_mesh


func _eye_material(iris: Color, lid: float) -> StandardMaterial3D:
	var key := "%s|%s|%d" % [iris.to_html(), _skin.to_html(), roundi(lid * 20.0)]
	if _eye_materials.has(key):
		return _eye_materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _eye_texture(iris, lid)
	m.roughness = 0.32
	m.metallic = 0.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_eye_materials[key] = m
	return m


func _eye_texture(iris: Color, lid: float) -> ImageTexture:
	## The eye is painted: the white, a soft pink in the corners, the iris with its
	## strands and rim, the pupil and a glint. The lid is painted over the top in her
	## own skin, with a dark lash along its edge.
	var key := "%s|%s|%d" % [iris.to_html(), _skin.to_html(), roundi(lid * 20.0)]
	if _eye_pictures.has(key):
		return _eye_pictures[key]
	var tex := ImageTexture.create_from_image(_paint_eye(iris, lid))
	_eye_pictures[key] = tex
	return tex


func _paint_eye(iris: Color, lid: float) -> Image:
	var n := 96
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var white := EYE_WHITE
	var lash := Color(0.15, 0.10, 0.12)
	var line := 0.22 + lid * 0.40
	for y in n:
		for x in n:
			var u := (float(x) + 0.5) / float(n)
			var v := (float(y) + 0.5) / float(n)
			# the opening: a wide oval
			var dx := (u - 0.5) / 0.48
			var dy := (v - 0.5) / 0.34
			var d := dx * dx + dy * dy
			if d > 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var col := white.lerp(EYE_PINK, smoothstep(0.55, 1.0, d) * 0.35)
			# the iris: strands, a dark rim, a pupil, and a glint up and to the left
			var ix := (u - 0.5) / 0.137
			var iy := (v - 0.56) / 0.175
			var r := sqrt(ix * ix + iy * iy)
			if r < 1.0:
				var a := atan2(iy, ix)
				var strand := 0.5 + 0.5 * sin(a * 9.0 + sin(a * 3.0) * 1.2)
				col = iris.lerp(iris.lightened(0.14), strand * 0.5)
				col = col.lerp(iris.darkened(0.55), smoothstep(0.80, 1.0, r))
				col = col.lerp(Color(0.03, 0.02, 0.04), 1.0 - smoothstep(0.40, 0.52, r))
				var gx := ix + 0.30
				var gy := iy + 0.34
				var g := 1.0 - smoothstep(0.10, 0.26, sqrt(gx * gx + gy * gy))
				col = col.lerp(Color(1.0, 1.0, 0.98), g)
				var bx := ix - 0.34
				var by := iy - 0.38
				var b := 1.0 - smoothstep(0.05, 0.13, sqrt(bx * bx + by * by))
				col = col.lerp(white, b * 0.7)
			if v < line:
				col = _skin.lerp(_skin.darkened(0.2), smoothstep(line - 0.14, line, v))
			elif v < line + 0.038:
				col = col.lerp(lash, 1.0 - smoothstep(line, line + 0.038, v))
			col.a = 1.0
			img.set_pixel(x, y, col)
	return img


## ------------------------------------------------------------------ the mouth

func _lips(half_width: float, lift: float, gap: float) -> void:
	## Two lips with a crease where they meet. `lift` curls the corners up into a
	## smile, and `gap` parts them over a dark space and a row of teeth.
	var lip := _lip_colour()
	var upper := Grey.mesh_sphere(_head, Vector3(0.0, -0.0465 + lift * 0.5, 0.0890),
		half_width * 0.6, lip)
	upper.scale = Vector3(1.65, 0.5, 0.5)
	var lower := Grey.mesh_sphere(_head, Vector3(0.0, -0.0565 - gap * 0.6 + lift, 0.0890),
		half_width * 0.64, lip)
	lower.scale = Vector3(1.55, 0.62, 0.55)
	if gap > 0.0:
		Grey.mesh_box(_head, Vector3(0.0, -0.0545 + lift * 0.6, 0.0880),
			Vector3(half_width * 1.1, gap, 0.006), Color(0.16, 0.09, 0.10))
		Grey.mesh_box(_head, Vector3(0.0, -0.0545 + lift * 0.6 + gap * 0.18, 0.0915),
			Vector3(half_width * 0.95, gap * 0.4, 0.004), Color(0.96, 0.94, 0.88))
	else:
		Grey.mesh_box(_head, Vector3(0.0, -0.0515 + lift * 0.6, 0.0925),
			Vector3(half_width * 1.75, 0.0018, 0.004), lip.darkened(0.45))


func _lip_colour() -> Color:
	## A darker skin needs a deeper lip, or the mouth looks painted on.
	var dark := clampf((0.62 - _skin.get_luminance()) * 1.7, 0.0, 1.0)
	return MOUTH.darkened(0.1).lerp(MOUTH.darkened(0.55), dark)


func _round_face(eye: Color) -> void:
	## Big wide eyes with a high lid, a small closed mouth and a blush.
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		_eye(side_f, eye, 0.062, 0.05)
	_lips(0.014, 0.0, 0.0)


func _bright_face(eye: Color) -> void:
	## Wide open eyes, freckles and a smiling mouth that shows a little tooth.
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		_eye(side_f, eye, 0.064, 0.0)
		for i in 3:
			var freckle := Grey.mesh_sphere(_head, Vector3(side_f * (0.052 + 0.0075 * float(i)),
				-0.020 - 0.004 * float(i), 0.081 - 0.003 * float(i)), 0.0032,
				_skin.darkened(0.28))
			freckle.scale = Vector3(1.0, 0.8, 0.35)
	_lips(0.018, 0.004, 0.003)


func _sleepy_face(eye: Color) -> void:
	## A heavy lid over most of the eye, and a flat little mouth.
	for side in [-1.0, 1.0]:
		_eye(float(side), eye, 0.058, 0.55)
	_lips(0.013, 0.0, 0.0)


func _fierce_face(eye: Color) -> void:
	## Narrow eyes under angled brows, and a wide grin.
	var brow := _skin.darkened(0.55)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		_eye(side_f, eye, 0.056, 0.22)
		Grey.mesh_box(_head, Vector3(side_f * 0.047, 0.030, 0.0955), Vector3(0.042, 0.0085, 0.012),
			brow, Vector3(0.0, 0.0, side_f * 0.40))
	_lips(0.020, 0.0, 0.006)


## ------------------------------------------------------------------ what she wears

func rebuild_outfit() -> void:
	## A new dress and hat, with the old ones dropped. The rig itself stays put, so the
	## player never sees her body rebuilt and never loses her place.
	for node in _cloth:
		if is_instance_valid(node):
			node.queue_free()
	_cloth.clear()
	_build_dress(Wardrobe.worn_dress())
	_build_hat(Wardrobe.worn_hat())
	_build_hair(Wardrobe.worn_hair())


func _build_dress(entry: Dictionary) -> void:
	var cloth: Color = entry.get("cloth", Color(0.36, 0.24, 0.52))
	var trim: Color = entry.get("trim", Color(0.24, 0.16, 0.36))
	var style := int(entry.get("style", 0))

	_cloth.append(Grey.mesh_cylinder(_hips, Vector3(0.0, -0.1, 0.0), 0.2, 0.34, cloth,
		Vector3.ZERO, 0.1))
	_cloth.append(Grey.mesh_cylinder(_torso, Vector3(0.0, 0.085, 0.0), 0.09, 0.19, cloth,
		Vector3.ZERO, 0.075))
	_cloth.append(Grey.mesh_cylinder(_hips, Vector3(0.0, -0.255, 0.0), 0.205, 0.035, trim))
	_cloth.append(Grey.mesh_cylinder(_torso, Vector3(0.0, 0.172, 0.0), 0.055, 0.03, trim))
	if style == 1:
		_cloth.append(Grey.mesh_cylinder(_hips, Vector3(0.0, -0.16, 0.0), 0.216, 0.05, trim))
	elif style == 2:
		# a ragged hem: five small tatters round the bottom
		for i in 5:
			var a := TAU * float(i) / 5.0
			_cloth.append(Grey.mesh_box(_hips,
				Vector3(cos(a) * 0.19, -0.285, sin(a) * 0.19), Vector3(0.05, 0.08, 0.03),
				cloth, Vector3(0.0, -a, 0.0)))
	for arm in _arms:
		_cloth.append(_capsule(arm, Vector3(0.0, -0.02, 0.0), 0.048, 0.08, cloth))


func _build_hat(entry: Dictionary) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 0.055, 0.0)
	pivot.rotation.z = -0.09
	_head.add_child(pivot)
	_cloth.append(pivot)
	var cloth: Color = entry.get("cloth", Color(0.28, 0.18, 0.42))
	var band: Color = entry.get("band", Color(0.86, 0.7, 0.3))
	var style := int(entry.get("style", 0))
	if style == 1:
		# a wide straw brim and a low crown
		_cloth.append(Grey.mesh_cylinder(pivot, Vector3(0.0, 0.02, 0.0), 0.235, 0.02, cloth))
		_cloth.append(Grey.mesh_cylinder(pivot, Vector3(0.0, 0.1, 0.0), 0.11, 0.16, cloth,
			Vector3.ZERO, 0.05))
		_cloth.append(Grey.mesh_cylinder(pivot, Vector3(0.0, 0.04, 0.0), 0.115, 0.035, band))
	else:
		_cloth.append(Grey.mesh_cylinder(pivot, Vector3(0.0, 0.015, 0.0), 0.165, 0.022, cloth))
		_cloth.append(Grey.mesh_cylinder(pivot, Vector3(0.0, 0.11, 0.0), 0.1, 0.18, cloth,
			Vector3.ZERO, 0.006))
		_cloth.append(Grey.mesh_cylinder(pivot, Vector3(0.0, 0.045, 0.0), 0.104, 0.035, band))
		if style == 2:
			_cloth.append(Grey.mesh_sphere(pivot, Vector3(0.0, 0.21, 0.0), 0.03,
				Color(0.95, 0.9, 0.7)))


func _build_hair(entry: Dictionary) -> void:
	## The hair is part of the outfit, so a new style replaces the old one. It hangs on
	## the head, under any hat.
	var colour: Color = entry.get("colour", HAIR)
	var style := int(entry.get("style", 0))
	# the cap of hair over the skull, the same for every style
	var cap := Grey.mesh_sphere(_head, Vector3(0.0, 0.01, -0.03), 0.108, colour)
	_cloth.append(cap)
	if style == 1:
		cap.scale = Vector3(0.96, 0.98, 0.88)
		# two braids, each three bunches, falling past her chin
		for side in [-1.0, 1.0]:
			var side_f := float(side)
			_capsule_head(Vector3(side_f * 0.1, -0.05, -0.015), 0.022, 0.1, colour)
			_capsule_head(Vector3(side_f * 0.115, -0.13, -0.015), 0.018, 0.09, colour)
			_capsule_head(Vector3(side_f * 0.125, -0.2, -0.015), 0.014, 0.08, colour)
			Grey.mesh_sphere(_head, Vector3(side_f * 0.13, -0.245, -0.015), 0.016,
				Color(0.82, 0.72, 0.46))
	elif style == 2:
		# hair swept up into a bun at the back of the head, clear of a hat brim
		Grey.mesh_sphere(_head, Vector3(0.0, 0.085, -0.11), 0.06, colour)
		Grey.mesh_cylinder(_head, Vector3(0.0, 0.045, -0.03), 0.09, 0.04, colour)
		var fringe := Grey.mesh_sphere(_head, Vector3(0.0, 0.07, 0.045), 0.092, colour)
		fringe.scale = Vector3(1.0, 0.42, 0.62)
	elif style == 3:
		# a short crop that sits on the head and covers the ears
		cap.position = Vector3(0.0, 0.0, -0.012)
		cap.scale = Vector3(0.99, 1.0, 0.94)
		for side in [-1.0, 1.0]:
			var side_f := float(side)
			var tuft := Grey.mesh_sphere(_head, Vector3(side_f * 0.098, -0.03, 0.0), 0.045,
				colour)
			tuft.scale = Vector3(0.6, 1.0, 1.0)
		var short_fringe := Grey.mesh_sphere(_head, Vector3(0.0, 0.062, 0.06), 0.085, colour)
		short_fringe.scale = Vector3(1.0, 0.34, 0.5)
	else:
		cap.scale = Vector3(0.98, 1.0, 0.9)
		# loose hair: two thin strands in front and a panel down her back
		for side in [-1.0, 1.0]:
			_capsule_head(Vector3(float(side) * 0.1, -0.055, -0.02), 0.016, 0.16, colour)
		var panel := Grey.mesh_box(_head, Vector3(0.0, -0.1, -0.08), Vector3(0.15, 0.17, 0.05),
			colour)
		panel.scale = Vector3(1.0, 1.0, 1.0)


func _capsule_head(pos: Vector3, radius: float, height: float, colour: Color) -> MeshInstance3D:
	var mi := _capsule(_head, pos, radius, height, colour)
	_cloth.append(mi)
	return mi


## ------------------------------------------------------------------ movement

func animate(delta: float, speed: float, on_floor: bool, gliding: bool) -> void:
	## One call each frame: the speed decides the stride, the floor decides the pose,
	## and the cast timer lifts the wand arm over everything else.
	if _legs.size() < 2 or _arms.size() < 2:
		return
	_breath += delta
	_cast = maxf(_cast - delta, 0.0)
	_swing = maxf(_swing - delta, 0.0)
	var ratio := clampf(speed / 4.5, 0.0, 1.0)
	_walk += delta * speed * STRIDE
	var stride := 0.78 * ratio
	var cast_t := 0.0
	if _cast > 0.0:
		cast_t = sin((1.0 - _cast / CAST_TIME) * PI)
	var swing_t := 0.0
	if _swing > 0.0:
		swing_t = 1.0 - _swing / SWING_TIME
	var air := not on_floor
	var air_hip: Array[float] = [-0.5, 0.3]
	var air_knee: Array[float] = [0.8, 0.25]

	for i in 2:
		var hip_target := 0.0
		var knee_target := 0.04
		if air:
			hip_target = air_hip[i]
			knee_target = air_knee[i]
		else:
			var phase := _walk + PI * float(i)
			hip_target = sin(phase) * stride
			knee_target = maxf(0.0, sin(phase)) * ratio + 0.04
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, hip_target,
			clampf(delta * FOLLOW, 0.0, 1.0))
		_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, knee_target,
			clampf(delta * FOLLOW, 0.0, 1.0))

	for i in 2:
		var side_f := -1.0 if i == 0 else 1.0
		var arm_swing := -sin(_walk + PI * float(i)) * stride * 0.7
		var x_target := arm_swing
		var z_target := side_f * 0.1
		var elbow_target := -0.12 - 0.3 * ratio
		if air:
			x_target = -0.25
			z_target = side_f * (1.15 if gliding else 0.55)
			elbow_target = -0.5
		if i == 1:
			# the right arm carries the rake: it swings less, and it lifts to cast
			x_target = arm_swing * 0.5 - 0.08
			elbow_target = -0.2
			if air:
				x_target = -0.35
			x_target = lerpf(x_target, -1.55, cast_t)
			z_target = lerpf(z_target, side_f * 0.22, cast_t)
			elbow_target = lerpf(elbow_target, -0.55, cast_t)
			if _swing > 0.0:
				# the swing takes the arm over: up in front, then down and across
				x_target = lerpf(-1.3, 0.4, swing_t)
				elbow_target = lerpf(-0.5, -0.05, swing_t)
				z_target = side_f * 0.12
		_arms[i].rotation.x = lerp_angle(_arms[i].rotation.x, x_target,
			clampf(delta * FOLLOW, 0.0, 1.0))
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, z_target,
			clampf(delta * FOLLOW, 0.0, 1.0))
		_elbows[i].rotation.x = lerp_angle(_elbows[i].rotation.x, elbow_target,
			clampf(delta * FOLLOW, 0.0, 1.0))

	_torso.rotation.x = lerpf(_torso.rotation.x, -0.07 * ratio + sin(_breath * 1.6) * 0.008,
		clampf(delta * 8.0, 0.0, 1.0))
	# the hips turn with the swing, so the whole body follows the rake
	var yaw_target := 0.0
	if _swing > 0.0:
		yaw_target = lerpf(0.3, -0.35, swing_t)
	_torso.rotation.y = lerpf(_torso.rotation.y, yaw_target, clampf(delta * 18.0, 0.0, 1.0))
	_head.rotation.x = lerpf(_head.rotation.x, 0.04 * ratio, clampf(delta * 8.0, 0.0, 1.0))
	_head.rotation.y = lerpf(_head.rotation.y, sin(_breath * 0.7) * 0.06 * (1.0 - ratio),
		clampf(delta * 5.0, 0.0, 1.0))

	var bob := 0.0
	if not air:
		bob = -absf(sin(_walk)) * 0.014 * ratio + sin(_breath * 1.7) * 0.004 * (1.0 - ratio)
	_rig.position.y = lerpf(_rig.position.y, bob, clampf(delta * 12.0, 0.0, 1.0))

	_flare = move_toward(_flare, 1.0, delta * 2.2)
	_cape.scale = Vector3(_flare, 1.0 + (_flare - 1.0) * 0.6, 1.0)
	_cape_pivot.rotation.x = lerpf(_cape_pivot.rotation.x,
		-0.08 - 0.3 * ratio - (0.25 if air else 0.0), clampf(delta * 8.0, 0.0, 1.0))
	# The rake is kept by the wrist, not the shoulder: its angle in the body is set
	# here, and the wrist takes out whatever the arm and elbow are doing. It stands
	# beside her at rest, it sways with each step, and it sweeps with a swing.
	var chain := _arms[1].rotation.x + _elbows[1].rotation.x
	var rake_world := 0.12 + sin(_breath * 0.9) * 0.06 * (1.0 - ratio)
	rake_world += sin(_walk) * 0.18 * ratio
	if air:
		rake_world = 0.3
	if cast_t > 0.0:
		rake_world = lerpf(rake_world, 0.72, cast_t)
	if _swing > 0.0:
		rake_world = lerpf(-1.25, 1.55, swing_t)
	_wand.rotation.x = lerpf(_wand.rotation.x, rake_world - chain,
		clampf(delta * 26.0, 0.0, 1.0))
	_wand.rotation.z = lerpf(_wand.rotation.z, -0.2, clampf(delta * 10.0, 0.0, 1.0))
	_wand.rotation.y = lerpf(_wand.rotation.y, sin(_walk * 0.5) * 0.25 * ratio,
		clampf(delta * 8.0, 0.0, 1.0))


func raise_wand() -> void:
	## A cast: the arm lifts and the rake is shown forward.
	_cast = CAST_TIME


func swing_rake() -> void:
	## A hit: the arm and the rake sweep down across her for a quarter of a second.
	_swing = SWING_TIME


func flare(amount: float) -> void:
	## The cape billows on a dash or a flutter jump.
	_flare = maxf(_flare, amount)


static func _capsule(parent: Node, pos: Vector3, radius: float, height: float, colour: Color,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = maxf(height, radius * 2.0)
	cap.radial_segments = 12
	cap.rings = 4
	mi.mesh = cap
	mi.material_override = Grey.mat(colour)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
