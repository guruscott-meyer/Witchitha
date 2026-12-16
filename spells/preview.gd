class_name SpellPreview extends Node3D
## §7.4: the preview and the projectile must never disagree, so both use
## SpellResolver.arc_points and the same gravity constant. The reticle changes shape to
## show what the cast will do: an arc for the beanbag, a letter for the soup, a line for
## the ribbon, a line out and back for the yo-yo.

var _mesh: MeshInstance3D
var _material: StandardMaterial3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.mesh = ImmediateMesh.new()
	_material = Grey.mat(Color(0.95, 0.95, 0.85), true, 0.6)
	_mesh.material_override = _material
	_mesh.top_level = true
	add_child(_mesh)


func clear() -> void:
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.clear_surfaces()


func update_for(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.clear_surfaces()
	_material.albedo_color = data.element_colour().lightened(0.25)

	match data.carrier:
		SpellSpec.Carrier.BEANBAG:
			_draw_arc(data, origin, dir)
		SpellSpec.Carrier.ALPHABET_SOUP:
			_draw_letter(data, origin, dir)
		SpellSpec.Carrier.RIBBON:
			_draw_line(data, origin, dir)
		SpellSpec.Carrier.YO_YO:
			_draw_yoyo(data, origin, dir)
		SpellSpec.Carrier.BUBBLE_SOLUTION:
			_draw_burst(data, origin, dir)
		_:
			_draw_dot(data, origin + dir * 8.0)


func _draw_arc(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	var velocity := data.aim_velocity if data.aim_velocity.length_squared() > 0.0 else dir * data.speed
	var t := SpellResolver.flight_time_to_ground(origin, velocity, data.gravity)
	var points := SpellResolver.arc_points(origin, velocity, data.gravity, t, 28)
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	for i in points.size() - 1:
		mesh.surface_add_vertex(points[i])
		mesh.surface_add_vertex(points[i + 1])
	mesh.surface_end()
	if points.size() > 0:
		_draw_ring(points[points.size() - 1], data.blast_radius, 18)


func _draw_letter(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	## The pellets spawn in the camera plane, so the glyph is drawn there too.
	if data.letter_points.is_empty():
		_draw_dot(data, origin + dir * 6.0)
		return
	var cam := get_viewport().get_camera_3d()
	var right := Vector3.RIGHT
	var up := Vector3.UP
	if cam != null:
		var basis := cam.global_transform.basis
		right = basis.x.normalized()
		up = basis.y.normalized()
	var centre := origin + dir * 3.0
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	for p in data.letter_points:
		var world: Vector3 = centre + right * p.x * LetterGlyphs.SPAN + up * p.y * LetterGlyphs.SPAN
		_draw_cross(mesh, world, 0.05)
	mesh.surface_end()


func _draw_line(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 40.0, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end := origin + dir * 40.0
	if not hit.is_empty():
		end = hit.get("position")
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	mesh.surface_add_vertex(origin)
	mesh.surface_add_vertex(end)
	mesh.surface_end()


func _draw_yoyo(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	## Out on the string and home again: both passes hit, so the line is drawn twice.
	var far := origin + dir * data.speed * data.return_time
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	mesh.surface_add_vertex(origin)
	mesh.surface_add_vertex(far)
	mesh.surface_add_vertex(far + Vector3.UP * 0.03)
	mesh.surface_add_vertex(origin + Vector3.UP * 0.03)
	mesh.surface_end()
	_draw_ring(far, 0.18, 10)


func _draw_burst(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	# Bubbles have no fuse. They drift until something stops them, so the ring sits
	# where they will burst: a short way ahead, or on the first wall.
	var reach := data.speed * 1.6
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * reach, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var centre := origin + dir * reach
	if not hit.is_empty():
		centre = hit.get("position")
	_draw_ring(centre, data.blast_radius, 16)


func _draw_dot(data: SpellData, point: Vector3) -> void:
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	_draw_cross(mesh, point, 0.08)
	mesh.surface_end()


func _draw_cross(mesh: ImmediateMesh, point: Vector3, size: float) -> void:
	mesh.surface_add_vertex(point - Vector3.RIGHT * size)
	mesh.surface_add_vertex(point + Vector3.RIGHT * size)
	mesh.surface_add_vertex(point - Vector3.UP * size)
	mesh.surface_add_vertex(point + Vector3.UP * size)
	mesh.surface_add_vertex(point - Vector3.BACK * size)
	mesh.surface_add_vertex(point + Vector3.BACK * size)


func _draw_ring(centre: Vector3, radius: float, steps: int) -> void:
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	for i in steps + 1:
		var a := TAU * float(i) / float(steps)
		var p := centre + Vector3(cos(a) * radius, 0.02, sin(a) * radius)
		if i > 0:
			var prev_a := TAU * float(i - 1) / float(steps)
			var prev := centre + Vector3(cos(prev_a) * radius, 0.02, sin(prev_a) * radius)
			mesh.surface_add_vertex(prev)
			mesh.surface_add_vertex(p)
	mesh.surface_end()


func _process(_delta: float) -> void:
	pass
