class_name Pinata extends StaticBody3D
## §9.3: a paper donkey the size of a car, hanging from its frame, full of glitter.
## It takes ten seconds of glorious destruction and showers the playground.

signal shattered

const MAX_HP := 300.0
const BODY := Color(0.93, 0.44, 0.55)
const TRIM := Color(0.98, 0.82, 0.35)

var hp := MAX_HP
var broken := false
var _meshes: Array[MeshInstance3D] = []
var _shape: CollisionShape3D
var _swing := 0.0


func _ready() -> void:
	collision_layer = Grey.LAYER_WORLD
	collision_mask = 0
	add_to_group("breakable")
	add_to_group("pinata")
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.5, 0.9)
	_shape.shape = box
	add_child(_shape)
	_build()
	_swing = SeedRNG.randf_range(0.0, TAU)


func _build() -> void:
	_meshes.append(Grey.mesh_box(self, Vector3.ZERO, Vector3(2.0, 1.2, 0.8), BODY))
	_meshes.append(Grey.mesh_box(self, Vector3(-1.15, 0.35, 0), Vector3(0.6, 0.55, 0.55), BODY))
	_meshes.append(Grey.mesh_box(self, Vector3(-1.5, 0.15, 0), Vector3(0.35, 0.3, 0.35), BODY))
	# ears, legs and a tail, so the silhouette reads as a donkey
	_meshes.append(Grey.mesh_box(self, Vector3(-1.2, 0.75, 0.18), Vector3(0.12, 0.3, 0.1), BODY, Vector3(0, 0, 0.3)))
	_meshes.append(Grey.mesh_box(self, Vector3(-1.2, 0.75, -0.18), Vector3(0.12, 0.3, 0.1), BODY, Vector3(0, 0, 0.3)))
	for z in [-0.3, 0.3]:
		for x in [-0.6, 0.6]:
			_meshes.append(Grey.mesh_box(self, Vector3(x, -0.8, z), Vector3(0.16, 0.6, 0.16), BODY))
	_meshes.append(Grey.mesh_box(self, Vector3(1.15, 0.2, 0), Vector3(0.3, 0.12, 0.12), TRIM, Vector3(0, 0, 0.4)))
	# crepe paper stripes: the part that says "party" from across the playground
	for i in 5:
		_meshes.append(Grey.mesh_box(self, Vector3(-0.8 + float(i) * 0.4, 0.1, 0.0),
			Vector3(0.16, 1.22, 0.84), TRIM if i % 2 == 0 else Color(0.45, 0.72, 0.85)))
	# The rope it hangs from: a short one, up to the frame above it.
	Grey.mesh_cylinder(self, Vector3(0, 1.12, 0), 0.035, 1.34, Color(0.35, 0.3, 0.25))


func _process(delta: float) -> void:
	# a piñata should always look like it might be about to fall
	_swing += delta * 1.4
	rotation.z = sin(_swing) * 0.05
	rotation.y = sin(_swing * 0.7) * 0.03


func take_hit(info: DamageInfo) -> void:
	if broken:
		return
	var multiplier := 1.0
	if info.spell != null:
		multiplier = ReactionTable.prop_multiplier(SpellSpec.PropMaterial.PAPER, info.element, info.spell.carrier, info.spell.twist, false)
	hp -= info.amount * multiplier
	DestructionManager.spawn_flash(info.point, info.spell.element_colour() if info.spell != null else TRIM, 0.25)
	if hp <= 0.0:
		_shatter()


func _shatter() -> void:
	if broken:
		return
	broken = true
	collision_layer = 0
	_shape.set_deferred("disabled", true)
	for mi in _meshes:
		mi.visible = false
	set_process(false)
	remove_from_group("breakable")

	DestructionManager.spawn_debris(global_position, BODY, 30, 2.2)
	DestructionManager.spawn_debris(global_position, TRIM, 18, 2.6)
	DestructionManager.celebrate(global_position)
	# every colour inside, in a shower (§9.3) — jars on the floor, not numbers in a pocket.
	# Silver is in the shower like every other colour she has found.
	for colour in ComponentPocket.found_glitter:
		DestructionManager.spawn_glitter_drop(global_position + Vector3(0, -0.5, 0), colour, 8)
	# the one heart container in the chapter, and only as a big reward: a whole heart
	# inside it, or a torn piece, or empty
	var contents := 2 if SeedRNG.randf() < 0.5 else SeedRNG.randi_range(0, 1)
	DestructionManager.spawn_heart_container(global_position + Vector3(0, -0.5, 0), contents)
	GameState.note_prop_broken()
	GameState.toast.emit("The piñata! Every colour at once.")
	for i in 8:
		DestructionManager.spawn_flash(global_position + Vector3(SeedRNG.randf_range(-1.2, 1.2), SeedRNG.randf_range(0.0, 1.0), SeedRNG.randf_range(-0.6, 0.6)),
			Color(1.0, 0.95, 0.7), 0.5)
	shattered.emit()
