class_name Grey extends RefCounted
## Construction helpers. Every shaded block gets a procedural surface texture by
## style (grass, wood, brick, stone, tile, metal, snow or a plain grain), so the flat
## colours read as real material. Unshaded and glowing materials stay plain.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_PROJECTILE := 4
const LAYER_MONSTER := 8
const LAYER_DEBRIS := 16
const LAYER_PICKUP := 32

static var _cache: Dictionary = {}


static func mat(colour: Color, unshaded: bool = false, emission: float = 0.0, style: String = "") -> StandardMaterial3D:
	## `style` picks the surface texture: grass, wood, brick, stone, asphalt, tile,
	## metal, snow, or grain (the default painted look). Unshaded and glowing
	## materials get no texture, so labels, glitter and flames stay clean.
	var key := "%s|%s|%.2f|%s" % [colour.to_html(), unshaded, emission, style]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.95
	m.metallic = 0.0
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif emission > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = emission
	else:
		SurfaceTextures.apply(m, style)
	_cache[key] = m
	return m


static func mesh_box(parent: Node, pos: Vector3, size: Vector3, colour: Color, rot: Vector3 = Vector3.ZERO, style: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat(colour, false, 0.0, style)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func mesh_cylinder(parent: Node, pos: Vector3, radius: float, height: float, colour: Color, rot: Vector3 = Vector3.ZERO, top_radius: float = -1.0, style: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = radius
	cyl.top_radius = radius if top_radius < 0.0 else top_radius
	cyl.height = height
	cyl.radial_segments = 12
	mi.mesh = cyl
	mi.material_override = mat(colour, false, 0.0, style)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func mesh_sphere(parent: Node, pos: Vector3, radius: float, colour: Color, style: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	mi.mesh = sphere
	mi.material_override = mat(colour, false, 0.0, style)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func static_box(parent: Node, pos: Vector3, size: Vector3, colour: Color, rot: Vector3 = Vector3.ZERO, style: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation = rot
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat(colour, false, 0.0, style)
	body.add_child(mi)
	return body


static func glitter_cloud(parent: Node3D, colour: Color, amount: int = 10,
		spread: float = 0.16, size: float = 0.025, lifetime: float = 1.2,
		follow: bool = true, glow: bool = true, square: bool = true) -> GPUParticles3D:
	## A small cloud of specks in one colour: the glitter round a jar, the trail behind a
	## shot, a swarm of flies with `glow` off. `follow` keeps the specks with the thing
	## they belong to; a trail leaves them where they were made. A speck is a flat square
	## that turns to face the camera, or a small ball with `square` off.
	var cloud := GPUParticles3D.new()
	cloud.amount = maxi(amount, 1)
	cloud.lifetime = lifetime
	cloud.preprocess = lifetime
	cloud.local_coords = follow
	cloud.emitting = true
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A wide box: a trail in world space runs off a tight one and vanishes.
	cloud.visibility_aabb = AABB(Vector3(-10.0, -10.0, -10.0), Vector3(20.0, 20.0, 20.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = spread
	process.direction = Vector3.UP
	process.spread = 180.0
	process.initial_velocity_min = 0.02
	process.initial_velocity_max = 0.14
	process.gravity = Vector3(0.0, 0.08, 0.0)
	process.scale_min = size * 0.5
	process.scale_max = size * 1.5
	process.color = colour
	# Each speck fades out over its life, so a cloud has no hard edge.
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	cloud.process_material = process
	var dot: Mesh
	if square:
		# A flat square, turned to the camera: glitter is a flake, not a bead.
		var flake := QuadMesh.new()
		flake.size = Vector2(2.0, 2.0)
		dot = flake
	else:
		var bead := SphereMesh.new()
		bead.radius = 1.0
		bead.height = 2.0
		bead.radial_segments = 6
		bead.rings = 3
		dot = bead
	var speck := StandardMaterial3D.new()
	speck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	speck.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	speck.vertex_color_use_as_albedo = true
	speck.albedo_color = Color.WHITE
	if square:
		# The particle's own size has to survive the turn to the camera, or every flake
		# comes out at the mesh's full size.
		speck.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		speck.billboard_keep_scale = true
	dot.material = speck
	cloud.draw_pass_1 = dot
	parent.add_child(cloud)
	return cloud


static func tint_cloud(cloud: GPUParticles3D, colour: Color) -> void:
	## Recolour a cloud that is already built, for a pooled thing like a projectile.
	if cloud == null:
		return
	var process := cloud.process_material as ParticleProcessMaterial
	if process != null:
		process.color = colour


static func label(parent: Node, text: String, pos: Vector3, size: int = 48, colour: Color = Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.modulate = colour
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.pixel_size = 0.0025
	parent.add_child(l)
	return l
