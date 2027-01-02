extends Node
## §6.6/§14.4: one destruction manager owns the debris pool, the live-chunk budget and
## the loot economy. Individual props never manage their own debris, and props are never
## freed — they are hidden and flagged.

const MAX_DEBRIS := 100
const DEBRIS_LIFE := 6.0
const SETTLE_TIME := 2.5
## Every break and every defeated enemy pays a small jar of glitter. A defeated enemy
## always drops a heart sticker or torn heart piece, and it has a 10% chance to throw
## out a random spell sticker, like a break. A break always pays a small jar, has a 10%
## chance to throw out a random spell sticker, and a separate 25% chance to drop a heart
## sticker or torn piece. A beaten boss always pays a full heart sticker, a spell
## sticker and a full jar of glitter. Most random stickers are carriers and twists,
## duplicates included; a colour sticker is very rare and only for a colour she has
## already found.
## A whole heart is the rarer find: most of them were torn before she got to them.
const WHOLE_HEART_CHANCE := 0.10
const STICKER_DROP_CHANCE := 0.10
const HEART_DROP_CHANCE := 0.25
## A full jar holds as much glitter as a pickup jar made with the default amount.
const BOSS_JAR_AMOUNT := 6

var _debris_root: Node3D
var _vfx_root: Node3D
var _debris: Array[Dictionary] = []
## The demo ships no audio files: every wave is made here, kept, and played from a
## short-lived 3D player at the thing that made the noise.
const SOUND_RATE := 22050
## Sounds are on. Set this to false to silence the game.
const SOUNDS_ON := true
## Headroom, so a pile of breaks and goblins never clips the master bus.
const SOUND_GAIN_DB := -4.0
## How many 3D sounds may run at once. A heavy moment drops the extra instead of
## stacking a hundred players on one frame.
const MAX_VOICES := 24
## The wand sits a little higher or lower for each colour, so two potions sound
## different: Silver, Red, Blue, Yellow, Green, Rainbow. Every colour is the same soft
## "poof" below, at its own pitch.
const CAST_PITCH := [1.0, 0.88, 1.1, 1.2, 0.94, 1.06]

## A break holds the whole game for a moment, and nudges the view of a player who is
## close enough to feel it. Both settle on their own.
const HIT_STOP_TIME := 0.05
const HIT_STOP_SCALE := 0.02
const KICK_RANGE := 14.0
## About 1.3 degrees of view, more when the break is close.
const KICK_ANGLE := 0.022
var _hit_stop_until := 0
var _hit_stop_was := 1.0
var _hit_stop_set := 1.0
var _waves := {}
var _meow_stream: AudioStreamWAV
var _ui_root: Node


func _ready() -> void:
	## The freeze must always end, even if the book opens in the middle of it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_debris_root = Node3D.new()
	_debris_root.name = "Debris"
	add_child(_debris_root)
	_vfx_root = Node3D.new()
	_vfx_root.name = "VFX"
	add_child(_vfx_root)
	# Menu sounds have no place in the world, and they must play while the book holds
	# the game still, so they have their own player root.
	_ui_root = Node.new()
	_ui_root.name = "UI"
	add_child(_ui_root)


func _process(delta: float) -> void:
	if _hit_stop_until > 0:
		if Time.get_ticks_msec() < _hit_stop_until:
			return
		# Only put time back if nothing else changed it during the freeze.
		if is_equal_approx(Engine.time_scale, _hit_stop_set):
			Engine.time_scale = _hit_stop_was
		_hit_stop_until = 0
	if get_tree().paused:
		return
	for entry in _debris:
		if not entry.active:
			continue
		entry.age += delta
		var body: RigidBody3D = entry.body
		if not is_instance_valid(body):
			continue
		if entry.age > SETTLE_TIME and not body.freeze:
			body.freeze = true
		if entry.age > DEBRIS_LIFE - 1.2:
			body.scale = body.scale.lerp(Vector3.ONE * 0.01, delta * 3.0)
		if entry.age > DEBRIS_LIFE:
			entry.active = false
			body.visible = false
			body.freeze = true
			body.scale = Vector3.ONE


func spawn_debris(pos: Vector3, colour: Color, count: int, power: float = 1.0) -> void:
	for i in count:
		var entry := _next_debris()
		if entry.is_empty():
			return
		var body: RigidBody3D = entry.body
		entry.active = true
		entry.age = 0.0
		body.visible = true
		body.scale = Vector3.ONE * SeedRNG.randf_range(0.7, 1.2)
		body.freeze = false
		body.position = pos + Vector3(
			SeedRNG.randf_range(-0.15, 0.15),
			SeedRNG.randf_range(0.0, 0.25),
			SeedRNG.randf_range(-0.15, 0.15))
		body.rotation = Vector3(SeedRNG.randf_range(0.0, TAU), SeedRNG.randf_range(0.0, TAU), SeedRNG.randf_range(0.0, TAU))
		body.linear_velocity = Vector3(
			SeedRNG.randf_range(-2.4, 2.4),
			SeedRNG.randf_range(1.2, 4.6),
			SeedRNG.randf_range(-2.4, 2.4)) * power
		body.angular_velocity = Vector3(
			SeedRNG.randf_range(-8.0, 8.0),
			SeedRNG.randf_range(-8.0, 8.0),
			SeedRNG.randf_range(-8.0, 8.0))
		var mesh: MeshInstance3D = entry.mesh
		if mesh != null:
			mesh.material_override = Grey.mat(colour.darkened(SeedRNG.randf_range(-0.15, 0.2)))


func _next_debris() -> Dictionary:
	for entry in _debris:
		if not entry.active:
			return entry
	if _debris.size() < MAX_DEBRIS:
		var entry := _make_debris()
		_debris.append(entry)
		return entry
	# budget reached: recycle the oldest live chunk rather than growing the pool
	var oldest := _debris[0]
	_debris.remove_at(0)
	_debris.append(oldest)
	oldest.age = 0.0
	return oldest


func _make_debris() -> Dictionary:
	var body := RigidBody3D.new()
	body.collision_layer = Grey.LAYER_DEBRIS
	body.collision_mask = Grey.LAYER_WORLD
	body.mass = 0.15
	body.linear_damp = 0.6
	body.angular_damp = 0.8
	body.visible = false
	body.freeze = true
	_debris_root.add_child(body)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var s := Vector3(
		SeedRNG.randf_range(0.07, 0.16),
		SeedRNG.randf_range(0.05, 0.13),
		SeedRNG.randf_range(0.07, 0.16))
	box.size = s
	shape.shape = box
	body.add_child(shape)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = s
	mi.mesh = mesh
	body.add_child(mi)

	return {"body": body, "mesh": mi, "age": 0.0, "active": false}


func spawn_heart_drop(pos: Vector3, pieces: int = GameState.HEART_PIECES) -> HeartSticker:
	## A heart sticker lies on the floor like any other pickup: she has to walk over it.
	return HeartSticker.make(_drop_root(), _floor_under(pos), pieces)


func spawn_heart_container(pos: Vector3, contents: int = 0) -> HeartContainer:
	## Only a big reward gives one of these out. The piñata is the one in this chapter.
	return HeartContainer.make(_drop_root(), _floor_under(pos), contents)


func spawn_shield_sticker(pos: Vector3) -> ShieldSticker:
	## Only the playground piñata drops one of these: the one shield sticker of the yard.
	return ShieldSticker.make(_drop_root(), _floor_under(pos))


func spawn_sticker_drop(pos: Vector3, thrown: bool = true) -> ComponentDrop:
	## One random spell sticker on the floor. A thrown sticker tumbles out of a broken
	## prop or a monster; otherwise it pops out where it was put. The opening chapter
	## gives only its placed stickers, so no random sticker falls there.
	if ComponentPocket.intro_only:
		return null
	var rolled := ComponentPocket.roll_sticker_drop()
	var kind := rolled.x
	var value := rolled.y
	var drop_carrier := value if kind == ComponentPocket.KIND_CARRIER else -1
	var drop_twist := value if kind == ComponentPocket.KIND_TWIST else -1
	var drop_colour := value if kind == ComponentPocket.KIND_GLITTER else -1
	var velocity := Vector3.ZERO
	if thrown:
		velocity = Vector3(SeedRNG.randf_range(-1.6, 1.6), SeedRNG.randf_range(2.4, 3.6),
			SeedRNG.randf_range(-1.6, 1.6))
	return ComponentDrop.make(_drop_root(), pos, drop_carrier, drop_twist, velocity, drop_colour)


func spawn_glitter_drop(pos: Vector3, colour: int, amount: int) -> GlitterCache:
	## Glitter is a thing on the floor too, like a component: the break pays it, and she
	## takes it by walking over it. Nothing lands in the pouch by itself.
	var spot := pos + Vector3(SeedRNG.randf_range(-0.3, 0.3), 0.0, SeedRNG.randf_range(-0.3, 0.3))
	var jar := GlitterCache.make(_drop_root(), _floor_under(spot), colour, maxi(amount, 1))
	return jar


func _floor_under(pos: Vector3) -> Vector3:
	## Jars do not fall, so they are placed on the floor below where they were released —
	## a piñata three metres up must not leave its glitter hanging in the air.
	var space := get_viewport().world_3d.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 24.0, Grey.LAYER_WORLD)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return pos
	return hit.position + Vector3.UP * 0.16


func drop_monster_loot(pos: Vector3, boss: bool = false) -> void:
	## §6.2: a plain enemy always pays a heart sticker or torn piece and a small jar of
	## glitter, and has a 10% chance of a random spell sticker. A boss always pays a full
	## heart sticker, a spell sticker and a full jar of glitter.
	spawn_heart_drop(pos + Vector3.UP * 0.2, GameState.HEART_PIECES if boss else _heart_pieces())
	if boss or SeedRNG.chance(STICKER_DROP_CHANCE):
		spawn_sticker_drop(pos + Vector3.UP * 0.5, true)
	var jar_amount := BOSS_JAR_AMOUNT if boss else SeedRNG.randi_range(1, 2)
	spawn_glitter_drop(pos + Vector3.UP * 0.2, GlitterPouch.loot_colour(), jar_amount)


func _heart_pieces() -> int:
	## A whole heart is the rarer find: most were torn before she got to them.
	if SeedRNG.randf() <= WHOLE_HEART_CHANCE:
		return GameState.HEART_PIECES
	return SeedRNG.randi_range(1, 2)


func _drop_root() -> Node:
	var level := get_tree().current_scene
	if level == null:
		return self
	var root := level.get_node_or_null("Loot")
	if root == null:
		root = Node3D.new()
		root.name = "Loot"
		level.add_child(root)
	return root


func spawn_flash(pos: Vector3, colour: Color, radius: float = 0.5) -> void:
	## A flash is punctuation, not scenery: small, additive, gone in a fifth of a second.
	## The radius is clamped because a 2.5 m blast sphere at arm's length fills the screen.
	var r := clampf(radius, 0.06, 0.55)
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = r
	sphere.height = r * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	mi.mesh = sphere
	var flash := StandardMaterial3D.new()
	flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash.albedo_color = Color(colour.r, colour.g, colour.b, 0.85)
	mi.material_override = flash
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_root.add_child(mi)
	var tween := mi.create_tween()
	tween.tween_property(mi, "scale", Vector3.ONE * 1.7, 0.12)
	tween.parallel().tween_property(mi, "transparency", 1.0, 0.18)
	tween.tween_callback(mi.queue_free)


func spawn_smoke(pos: Vector3, colour: Color, size: float = 0.18) -> void:
	## A puff that rises and fades — the greybox stand-in for a particle system. Used for
	## the green Toad smoke, which has to be visible on a monster for several seconds.
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = size * 0.5
	sphere.height = size
	sphere.radial_segments = 8
	sphere.rings = 4
	mi.mesh = sphere
	var smoke := StandardMaterial3D.new()
	smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.albedo_color = Color(colour.r, colour.g, colour.b, 0.55)
	mi.material_override = smoke
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("smoke")
	_vfx_root.add_child(mi)
	var tween := mi.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mi, "position", pos + Vector3(
		SeedRNG.randf_range(-0.25, 0.25), 0.8, SeedRNG.randf_range(-0.25, 0.25)), 0.9)
	tween.tween_property(mi, "scale", Vector3.ONE * 2.2, 0.9)
	tween.tween_property(mi, "transparency", 1.0, 0.9)
	tween.chain().tween_callback(mi.queue_free)


func impact(pos: Vector3, strength: float = 1.0) -> void:
	## Called when a prop breaks: a moment of stopped time, and a small kick of the view
	## for a player near it. Two breaks at once share one freeze.
	if not GameState.running or GameState.finished or get_tree().paused:
		return
	var now := Time.get_ticks_msec()
	var end := now + int(HIT_STOP_TIME * 1000.0 * strength)
	if _hit_stop_until > 0:
		_hit_stop_until = maxi(_hit_stop_until, end)
	else:
		_hit_stop_was = Engine.time_scale
		_hit_stop_until = end
		Engine.time_scale = minf(_hit_stop_was, HIT_STOP_SCALE)
		_hit_stop_set = Engine.time_scale
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("kick"):
		var close := clampf(1.0 - player.global_position.distance_to(pos) / KICK_RANGE, 0.0, 1.0)
		if close > 0.0:
			player.kick(KICK_ANGLE * strength * close)


func _play(pos: Vector3, wave: AudioStreamWAV, unit_size: float,
		max_distance: float, pitch: float = 1.0, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	## One player per sound, freed when it ends. Several can overlap, up to MAX_VOICES.
	## With sounds off, or with the voices spent, every call stops here and returns null.
	if not SOUNDS_ON or _voices() >= MAX_VOICES:
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = wave
	player.unit_size = unit_size
	player.max_distance = max_distance
	player.pitch_scale = pitch
	player.volume_db = SOUND_GAIN_DB + volume_db
	player.position = pos
	# A sound that starts in a paused game still has to be heard.
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	_vfx_root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _voices() -> int:
	## How many sounds are running now. A finished player frees itself, so this count is
	## the live ones plus any still queued to go.
	var count := 0
	for child in _vfx_root.get_children():
		if child is AudioStreamPlayer3D and not child.is_queued_for_deletion():
			count += 1
	return count


func _ui(wave: AudioStreamWAV, volume_db: float = 0.0) -> AudioStreamPlayer:
	## A plain 2D sound for the book, the dialog and the rank page. It plays while the
	## game is paused, because the menu is the thing making it.
	if not SOUNDS_ON or _ui_root == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = wave
	player.volume_db = SOUND_GAIN_DB + volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _render(kind: String, length: float, sample: Callable) -> AudioStreamWAV:
	## Builds a mono 16-bit wave once and keeps it. `sample` is given the time in seconds
	## and the length, and returns one sample between -1 and 1.
	if _waves.has(kind):
		return _waves[kind]
	var frames := int(float(SOUND_RATE) * length)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / float(SOUND_RATE)
		data.encode_s16(i * 2, int(clampf(sample.call(t, length), -1.0, 1.0) * 32767.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = SOUND_RATE
	wave.stereo = false
	wave.data = data
	_waves[kind] = wave
	return wave


func _noise(x: float) -> float:
	## Steady pseudo noise in the range -1..1, the same every time. Pass a sample index:
	## a time in seconds would move too slowly to sound like noise.
	var s := sin(x * 12.9898) * 43758.5453
	return (s - floorf(s)) * 2.0 - 1.0


func clink(pos: Vector3) -> AudioStreamPlayer3D:
	## A short metallic tick for a hit that does nothing: three high notes with a fast
	## decay.
	return _play(pos, _clink_wave(), 6.0, 40.0)


func _clink_wave() -> AudioStreamWAV:
	return _render("clink", 0.12, _clink_sample)


func _clink_sample(t: float, _length: float) -> float:
	var ring := sin(TAU * 2500.0 * t) * 0.5 + sin(TAU * 3850.0 * t) * 0.3 + sin(TAU * 5300.0 * t) * 0.16
	return ring * exp(-t * 42.0) * 0.7


func shatter(pos: Vector3) -> AudioStreamPlayer3D:
	## Ceramic going over: a bright ring under a spray of shards.
	return _play(pos, _render("shatter", 0.3, _shatter_sample), 7.0, 45.0,
		SeedRNG.randf_range(0.92, 1.08))


func _shatter_sample(t: float, _length: float) -> float:
	var ring := sin(TAU * 1850.0 * t) * 0.3 + sin(TAU * 2760.0 * t) * 0.22
	ring += sin(TAU * 4300.0 * t) * 0.14 + sin(TAU * 6100.0 * t) * 0.08
	var shards := _noise(t * SOUND_RATE) * exp(-t * 26.0) * 0.35
	return ring * exp(-t * 11.0) * 0.6 + shards


func thunk(pos: Vector3) -> AudioStreamPlayer3D:
	## Something wooden meeting the floor: a low knock with a short click on top.
	return _play(pos, _render("thunk", 0.16, _thunk_sample), 7.0, 45.0,
		SeedRNG.randf_range(0.9, 1.1))


func _thunk_sample(t: float, _length: float) -> float:
	var knock := sin(TAU * 110.0 * t) * 0.7 + sin(TAU * 165.0 * t) * 0.25
	return knock * exp(-t * 38.0) * 0.8 + _noise(t * SOUND_RATE) * exp(-t * 90.0) * 0.3


func rustle(pos: Vector3) -> AudioStreamPlayer3D:
	## Paper: a dry, crackly whisper with no tone in it at all.
	return _play(pos, _render("rustle", 0.4, _rustle_sample), 4.0, 25.0,
		SeedRNG.randf_range(0.94, 1.06))


func _rustle_sample(t: float, length: float) -> float:
	var k := t / length
	var dry := _noise(t * SOUND_RATE) * 0.5 + _noise(t * SOUND_RATE * 0.4) * 0.3
	var crackle := 0.55 + 0.45 * absf(sin(TAU * 47.0 * t))
	return dry * crackle * sin(PI * k) * 0.5


func croak(pos: Vector3) -> AudioStreamPlayer3D:
	## A toad's rattle: a low buzz pushed by a fast throat pulse.
	return _play(pos, _render("croak", 0.18, _croak_sample), 5.0, 30.0,
		SeedRNG.randf_range(0.9, 1.1))


func croak_alert(pos: Vector3) -> AudioStreamPlayer3D:
	## The long, loud croak of a toad that has seen the cat. Slower and further than a
	## hop croak, so the other toads hear it and the player hears the alarm.
	return _play(pos, _render("croak_alert", 0.5, _croak_alert_sample), 9.0, 40.0, 0.85)


func _croak_alert_sample(t: float, length: float) -> float:
	var k := t / length
	var pitch := 132.0 - 44.0 * k
	var buzz := sin(TAU * pitch * t) * 0.5 + sin(TAU * pitch * 2.0 * t) * 0.28
	buzz += sin(TAU * pitch * 3.0 * t) * 0.12
	var throat := 0.25 + 0.75 * absf(sin(TAU * 26.0 * t))
	# two calls: a short one, a breath, then a longer one
	var shape := sin(PI * clampf(k / 0.42, 0.0, 1.0))
	if k >= 0.5:
		shape = sin(PI * clampf((k - 0.5) / 0.5, 0.0, 1.0))
	return buzz * throat * shape * 0.6


func _croak_sample(t: float, length: float) -> float:
	var k := t / length
	var pitch := 165.0 - 35.0 * k
	var buzz := sin(TAU * pitch * t) * 0.55 + sin(TAU * pitch * 2.0 * t) * 0.25
	buzz += sin(TAU * pitch * 3.0 * t) * 0.1
	var throat := 0.35 + 0.65 * absf(sin(TAU * 32.0 * t))
	return buzz * throat * sin(PI * k) * 0.5


func meow(pos: Vector3) -> AudioStreamPlayer3D:
	## A short "mrrp" for the cat's hint: a soft tone that slides down, with a wobble
	## in it.
	return _play(pos, _meow_wave(), 8.0, 50.0)


func fly_snap(pos: Vector3) -> AudioStreamPlayer3D:
	## A toad taking a fly: one short, wet tick. It is kept quiet and close, because a
	## lawn of toads does this all the time.
	return _play(pos, _render("fly_snap", 0.09, _fly_snap_sample), 3.0, 12.0,
		SeedRNG.randf_range(0.9, 1.15), -5.0)


func _fly_snap_sample(t: float, _length: float) -> float:
	var tick := sin(TAU * 900.0 * t) * 0.3 + _noise(t * SOUND_RATE) * 0.4
	return tick * exp(-t * 90.0) * 0.7


func _meow_wave() -> AudioStreamWAV:
	if _meow_stream != null:
		return _meow_stream
	var rate := 22050
	var length := 0.42
	var frames := int(float(rate) * length)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in frames:
		var t := float(i) / float(rate)
		var k := t / length
		# up a little, then down and away: the "mrr" and the "ow" of it
		var pitch := 640.0 + 120.0 * sin(PI * minf(k * 2.5, 1.0)) - 260.0 * k
		pitch += sin(TAU * 24.0 * t) * 16.0
		phase += TAU * pitch / float(rate)
		var tone := sin(phase) * 0.6 + sin(phase * 2.0) * 0.2 + sin(phase * 3.0) * 0.08
		var env := sin(PI * clampf(k, 0.0, 1.0))
		data.encode_s16(i * 2, int(clampf(tone * env * 0.45, -1.0, 1.0) * 32767.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.stereo = false
	wave.data = data
	_meow_stream = wave
	return wave


func spawn_zap(from: Vector3, to: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mi.mesh = mesh
	mi.material_override = Grey.mat(Color(1.0, 0.92, 0.4), true, 2.0)
	_vfx_root.add_child(mi)
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mi.material_override)
	var steps := 6
	for i in steps:
		var a := from.lerp(to, float(i) / float(steps))
		var b := from.lerp(to, float(i + 1) / float(steps))
		a += Vector3(SeedRNG.randf_range(-0.12, 0.12), SeedRNG.randf_range(-0.12, 0.12), SeedRNG.randf_range(-0.12, 0.12))
		b += Vector3(SeedRNG.randf_range(-0.12, 0.12), SeedRNG.randf_range(-0.12, 0.12), SeedRNG.randf_range(-0.12, 0.12))
		mesh.surface_add_vertex(a)
		mesh.surface_add_vertex(b)
	mesh.surface_end()
	var tween := mi.create_tween()
	tween.tween_property(mi, "transparency", 1.0, 0.16)
	tween.tween_callback(mi.queue_free)
	zap(from)


func drop_loot(pos: Vector3, material: int, from_cat: bool = false) -> void:
	## §5.5/§6.2: every break pays a small jar of glitter. A 10% chance throws out a
	## random spell sticker, and a separate 25% chance drops a heart sticker or torn
	## piece. All of them are physical drops and have to be fetched; nothing is credited
	## at the break itself.
	if SeedRNG.chance(HEART_DROP_CHANCE):
		spawn_heart_drop(pos + Vector3.UP * 0.2, _heart_pieces())

	var amount := 1
	match material:
		SpellSpec.PropMaterial.STONE:
			amount = 2
		SpellSpec.PropMaterial.CURSED:
			amount = 3
	# Every colour she has found, Silver included, has the same chance.
	spawn_glitter_drop(pos + Vector3.UP * 0.2, GlitterPouch.loot_colour(), amount)

	if SeedRNG.chance(STICKER_DROP_CHANCE):
		spawn_sticker_drop(pos + Vector3.UP * 0.35, true)

	spawn_flash(pos + Vector3.UP * 0.2, Color(0.98, 0.86, 0.45), 0.16)


## ---------------------------------------------------------------- the rest of the game
## Every other event in the chapter gets its own voice here. The wave is made once and
## kept, so the second goblin costs nothing.

func cast_spell(pos: Vector3, element: int) -> AudioStreamPlayer3D:
	## The wand. Every colour is the same small "poof": a soft puff with no whistle in
	## it, because a ringing tone wears thin on a spell the player fires all the time.
	## The colour moves the pitch, so each potion still sounds different.
	var pitch: float = CAST_PITCH[clampi(element, 0, CAST_PITCH.size() - 1)]
	return _play(pos, _render("poof", 0.15, _poof_sample), 6.0, 34.0,
		pitch * SeedRNG.randf_range(0.97, 1.03), -3.0)


func _poof_sample(t: float, length: float) -> float:
	## A puff of dust: nearby noise samples averaged, so the air has no bright hiss,
	## then a quick soft attack and a short fall. No rising tone at all.
	var k := t / length
	var x := t * float(SOUND_RATE)
	var air := 0.0
	for o in range(-3, 4):
		air += _noise(x + float(o))
	air /= 7.0
	var swell := minf(t * 70.0, 1.0) * exp(-t * 19.0)
	var body := sin(TAU * (140.0 - 60.0 * k) * t) * 0.22 * exp(-t * 24.0)
	return (air * 0.62 + body) * swell * 0.62


func spell_hit(pos: Vector3) -> AudioStreamPlayer3D:
	## A spell meeting something. It sits low, so a volley is not a drum roll.
	return _play(pos, _render("spell_hit", 0.16, _spell_hit_sample), 6.0, 32.0,
		SeedRNG.randf_range(0.9, 1.12), -1.5)


func _spell_hit_sample(t: float, length: float) -> float:
	var k := t / length
	var thump := sin(TAU * (210.0 - 90.0 * k) * t) * 0.55
	return (thump + _noise(t * SOUND_RATE) * 0.3) * exp(-t * 26.0) * 0.8


func monster_hit(pos: Vector3, heavy: bool = false) -> AudioStreamPlayer3D:
	## A hit on a monster is a soft "boop", lower for a big one. Nothing dies in this game,
	## so nothing is allowed to sound like it hurts.
	return _play(pos, _render("monster_hit", 0.15, _monster_hit_sample), 6.0, 34.0,
		0.66 if heavy else 1.0, -0.5)


func _monster_hit_sample(t: float, length: float) -> float:
	var k := t / length
	var f := 260.0 - 80.0 * k
	var tone := sin(TAU * f * t) * 0.6 + sin(TAU * f * 1.5 * t) * 0.2
	return tone * exp(-t * 30.0) * 0.9


func swing(pos: Vector3) -> AudioStreamPlayer3D:
	## The rake through the air. It is quiet: a miss must not shout.
	return _play(pos, _render("swing", 0.18, _swing_sample), 4.0, 20.0,
		SeedRNG.randf_range(0.95, 1.08), -2.0)


func _swing_sample(t: float, length: float) -> float:
	var k := t / length
	var band := 0.5 + 0.5 * sin(TAU * (900.0 - 620.0 * k) * t)
	return _noise(t * SOUND_RATE) * band * sin(PI * k) * 0.55


func hurt(pos: Vector3) -> AudioStreamPlayer3D:
	## She takes a hit: a short falling note with a wobble in it.
	return _play(pos, _render("hurt", 0.4, _hurt_sample), 6.0, 30.0,
		SeedRNG.randf_range(0.96, 1.04))


func _hurt_sample(t: float, length: float) -> float:
	var k := t / length
	var f := 520.0 - 300.0 * k + sin(TAU * 9.0 * t) * 14.0
	var phase := TAU * f * t
	var tone := sin(phase) * 0.5 + sin(phase * 2.0) * 0.15
	return tone * sin(PI * k) * 0.8


func faint(pos: Vector3) -> AudioStreamPlayer3D:
	## Zero hearts. She does not die, so this falls and fades rather than stings.
	return _play(pos, _render("faint", 0.9, _faint_sample), 8.0, 40.0)


func _faint_sample(t: float, length: float) -> float:
	var k := t / length
	var phase := TAU * (620.0 - 520.0 * k) * t
	var tone := sin(phase) * 0.45 + sin(phase * 1.5) * 0.15
	return tone * sin(PI * k) * 0.7


func land(pos: Vector3) -> AudioStreamPlayer3D:
	## Her feet meet the floor after a fall.
	return _play(pos, _render("land", 0.12, _land_sample), 4.0, 18.0,
		SeedRNG.randf_range(0.94, 1.06), -2.0)


func _land_sample(t: float, _length: float) -> float:
	var thud := sin(TAU * 120.0 * t) * exp(-t * 42.0)
	return (thud * 0.6 + _noise(t * SOUND_RATE) * exp(-t * 60.0) * 0.25) * 0.8


func footstep(pos: Vector3) -> AudioStreamPlayer3D:
	## One step. Kept well under everything else, so it is felt more than heard.
	return _play(pos, _render("step", 0.07, _step_sample), 3.0, 12.0,
		SeedRNG.randf_range(0.9, 1.12), -9.0)


func _step_sample(t: float, _length: float) -> float:
	var thud := sin(TAU * 150.0 * t) * exp(-t * 58.0)
	return (thud * 0.6 + _noise(t * SOUND_RATE) * exp(-t * 45.0) * 0.25) * 0.7


func dash(pos: Vector3) -> AudioStreamPlayer3D:
	## The dash: one short puff of air.
	return _play(pos, _render("dash", 0.22, _dash_sample), 5.0, 22.0, 1.0, -1.5)


func _dash_sample(t: float, length: float) -> float:
	var k := t / length
	var band := 0.5 + 0.5 * sin(TAU * (1400.0 - 1100.0 * k) * t)
	return _noise(t * SOUND_RATE) * band * sin(PI * k) * 0.5


func pickup_sound(pos: Vector3, kind: String) -> AudioStreamPlayer3D:
	## One call from every pickup, so a new kind of drop only needs a name here.
	match kind:
		"sticker":
			return sticker_pickup(pos)
		"jar":
			return jar_pickup(pos)
		"potion":
			return potion_pickup(pos)
		"heart":
			return heart_pickup(pos)
		"big_heart":
			return big_heart_pickup(pos)
		_:
			return pickup_chime(pos)


func pickup_chime(pos: Vector3) -> AudioStreamPlayer3D:
	return _play(pos, _render("pickup", 0.26, _pickup_sample), 6.0, 28.0)


func _pickup_sample(t: float, _length: float) -> float:
	var f := 880.0 if t < 0.1 else 1320.0
	var tone := sin(TAU * f * t) * 0.42 + sin(TAU * f * 2.0 * t) * 0.12
	return tone * exp(-t * 10.0) * 0.85


func sticker_pickup(pos: Vector3) -> AudioStreamPlayer3D:
	## A sticker: paper, then a small chime.
	return _play(pos, _render("sticker", 0.3, _sticker_sample), 6.0, 30.0)


func _sticker_sample(t: float, length: float) -> float:
	var k := t / length
	var paper := _noise(t * SOUND_RATE) * exp(-t * 16.0) * 0.22
	var chime := (sin(TAU * 1046.0 * t) * 0.28 + sin(TAU * 1568.0 * t) * 0.16) * exp(-t * 7.0)
	return (paper + chime) * sin(PI * k) * 0.85


func jar_pickup(pos: Vector3) -> AudioStreamPlayer3D:
	## A jar of glitter lands in her pocket: glass and grit.
	return _play(pos, _render("jar", 0.22, _jar_sample), 6.0, 26.0)


func _jar_sample(t: float, _length: float) -> float:
	var ring := sin(TAU * 2200.0 * t) * 0.28 + sin(TAU * 3300.0 * t) * 0.16
	ring += sin(TAU * 4100.0 * t) * 0.08
	var grit := _noise(t * SOUND_RATE) * exp(-t * 24.0) * 0.22
	return (ring * exp(-t * 15.0) + grit) * 0.85


func potion_pickup(pos: Vector3) -> AudioStreamPlayer3D:
	## A potion bottle: a wet little glug.
	return _play(pos, _render("potion", 0.34, _potion_sample), 6.0, 26.0)


func _potion_sample(t: float, length: float) -> float:
	var k := t / length
	var phase := TAU * (240.0 + 60.0 * sin(TAU * 3.0 * t)) * t
	var glug := sin(phase) * (0.5 + 0.5 * sin(TAU * 7.0 * t))
	return glug * sin(PI * k) * 0.6


func heart_pickup(pos: Vector3) -> AudioStreamPlayer3D:
	## A torn piece of a heart sticker, worth one, two or three pieces: three notes up.
	return _play(pos, _render("heart", 0.45, _heart_sample), 7.0, 30.0)


func _heart_sample(t: float, length: float) -> float:
	var step := length / 3.0
	var index := clampi(int(t / step), 0, 2)
	var local := t - float(index) * step
	var notes := [523.0, 659.0, 784.0]
	var f: float = notes[index]
	var tone := sin(TAU * f * t) * 0.34 + sin(TAU * f * 2.0 * t) * 0.1
	return tone * exp(-local * 7.0) * 0.85


func big_heart_pickup(pos: Vector3) -> AudioStreamPlayer3D:
	## A whole heart container: five notes, the longest tune in the world.
	return _play(pos, _render("big_heart", 0.85, _big_heart_sample), 8.0, 36.0)


func _big_heart_sample(t: float, length: float) -> float:
	var step := length / 5.0
	var index := clampi(int(t / step), 0, 4)
	var local := t - float(index) * step
	var notes := [523.0, 659.0, 784.0, 1046.0, 1318.0]
	var f: float = notes[index]
	var tone := sin(TAU * f * t) * 0.3 + sin(TAU * f * 2.0 * t) * 0.08
	return tone * exp(-local * 5.0) * 0.85


func uncursed(pos: Vector3) -> AudioStreamPlayer3D:
	## He turns back into a person: a warm note that rises and lets go.
	return _play(pos, _render("uncursed", 0.5, _uncursed_sample), 6.0, 30.0)


func _uncursed_sample(t: float, length: float) -> float:
	var k := t / length
	var phase := TAU * (330.0 + 260.0 * k) * t
	var tone := sin(phase) * 0.3 + sin(phase * 2.0) * 0.08
	return tone * sin(PI * k) * 0.8


func throw_stone(pos: Vector3) -> AudioStreamPlayer3D:
	## A stone off a slingshot: a short twang.
	return _play(pos, _render("throw", 0.18, _throw_sample), 5.0, 24.0,
		SeedRNG.randf_range(0.92, 1.08), -1.0)


func _throw_sample(t: float, length: float) -> float:
	var k := t / length
	var phase := TAU * (340.0 - 180.0 * k) * t
	return (sin(phase) * 0.5 + _noise(t * SOUND_RATE) * 0.12) * exp(-t * 14.0) * 0.8


func hurl(pos: Vector3) -> AudioStreamPlayer3D:
	## The ogre's rock: a low grunt of air.
	return _play(pos, _render("hurl", 0.35, _hurl_sample), 7.0, 34.0, 0.9, -1.0)


func _hurl_sample(t: float, length: float) -> float:
	var k := t / length
	var band := 0.5 + 0.5 * sin(TAU * (420.0 - 300.0 * k) * t)
	return (_noise(t * SOUND_RATE) * band * 0.4 + sin(TAU * 90.0 * t) * 0.12) * sin(PI * k) * 0.9


func club_swing(pos: Vector3) -> AudioStreamPlayer3D:
	## The ogre's club through the air: slower and wider than her rake.
	return _play(pos, _render("club", 0.28, _club_sample), 6.0, 26.0, 0.8, -0.5)


func _club_sample(t: float, length: float) -> float:
	var k := t / length
	var band := 0.5 + 0.5 * sin(TAU * (520.0 - 380.0 * k) * t)
	return _noise(t * SOUND_RATE) * band * sin(PI * k) * 0.6


func bounce(pos: Vector3) -> AudioStreamPlayer3D:
	## A shot off a wall: one bright ping.
	return _play(pos, _render("bounce", 0.12, _bounce_sample), 5.0, 22.0,
		SeedRNG.randf_range(0.95, 1.15), -2.0)


func _bounce_sample(t: float, _length: float) -> float:
	var ping := sin(TAU * 1400.0 * t) * 0.4 + sin(TAU * 2100.0 * t) * 0.18
	return ping * exp(-t * 48.0) * 0.85


func zap(pos: Vector3) -> AudioStreamPlayer3D:
	## A Chain jump: a crackle with a hum under it.
	return _play(pos, _render("zap", 0.25, _zap_sample), 6.0, 30.0, 1.0, -1.0)


func _zap_sample(t: float, length: float) -> float:
	var k := t / length
	var gate := 1.0 if sin(TAU * 70.0 * t) > 0.2 else 0.15
	var snap := _noise(t * SOUND_RATE) * gate * 0.45
	var hum := sin(TAU * 120.0 * t) * 0.1
	return (snap + hum) * sin(PI * k) * 0.85


func burn(pos: Vector3) -> AudioStreamPlayer3D:
	## Something catches: a roar with a crackle on top.
	return _play(pos, _render("burn", 0.7, _burn_sample), 5.0, 26.0, 1.0, -2.0)


func _burn_sample(t: float, length: float) -> float:
	var k := t / length
	var roar := _noise(t * SOUND_RATE) * (0.5 + 0.5 * sin(TAU * 9.0 * t))
	var crackle := _noise(t * SOUND_RATE * 0.5) * (1.0 if sin(TAU * 23.0 * t) > 0.6 else 0.2)
	return (roar * 0.35 + crackle * 0.2) * sin(PI * k) * 0.85


func sticky(pos: Vector3) -> AudioStreamPlayer3D:
	## A Sticky patch landing: one wet squelch.
	return _play(pos, _render("sticky", 0.3, _sticky_sample), 5.0, 22.0, 1.0, -1.0)


func _sticky_sample(t: float, length: float) -> float:
	var k := t / length
	var phase := TAU * (180.0 - 120.0 * k) * t
	return (sin(phase) * 0.35 + _noise(t * SOUND_RATE) * 0.2) * sin(PI * k) * 0.7


func celebrate(pos: Vector3) -> AudioStreamPlayer3D:
	## The piñata: six notes racing up, with paper and glitter under them.
	return _play(pos, _render("celebrate", 1.4, _celebrate_sample), 10.0, 60.0)


func _celebrate_sample(t: float, length: float) -> float:
	var step := length / 6.0
	var index := clampi(int(t / step), 0, 5)
	var local := t - float(index) * step
	var notes := [523.0, 659.0, 784.0, 880.0, 1046.0, 1318.0]
	var f: float = notes[index]
	var tone := sin(TAU * f * t) * 0.28 + sin(TAU * f * 2.0 * t) * 0.08
	var sparkle := _noise(t * SOUND_RATE) * exp(-t * 2.5) * 0.12
	return (tone * exp(-local * 6.0) + sparkle) * 0.9


func empty_cast(pos: Vector3) -> AudioStreamPlayer3D:
	## The jars are dry: one dry click, never silence, so the click reads as a refusal.
	return _play(pos, _render("empty", 0.07, _empty_sample), 4.0, 16.0, 1.0, -1.0)


func _empty_sample(t: float, _length: float) -> float:
	return (sin(TAU * 900.0 * t) * 0.2 + _noise(t * SOUND_RATE) * 0.3) * exp(-t * 70.0)


func glass_break(pos: Vector3) -> AudioStreamPlayer3D:
	## Glass: a high tinkle under a spray of shards.
	return _play(pos, _render("glass", 0.35, _glass_sample), 7.0, 42.0,
		SeedRNG.randf_range(0.94, 1.08))


func _glass_sample(t: float, _length: float) -> float:
	var ring := sin(TAU * 2600.0 * t) * 0.22 + sin(TAU * 3900.0 * t) * 0.14
	ring += sin(TAU * 5100.0 * t) * 0.07
	var shards := _noise(t * SOUND_RATE) * exp(-t * 30.0) * 0.3
	return (ring * exp(-t * 9.0) + shards) * 0.8


func clank(pos: Vector3) -> AudioStreamPlayer3D:
	## Metal: a dull clang with a tick at the front.
	return _play(pos, _render("clank", 0.4, _clank_sample), 7.0, 42.0,
		SeedRNG.randf_range(0.9, 1.08))


func _clank_sample(t: float, _length: float) -> float:
	var ring := sin(TAU * 620.0 * t) * 0.3 + sin(TAU * 1230.0 * t) * 0.2
	ring += sin(TAU * 1770.0 * t) * 0.12
	return ring * exp(-t * 9.0) * 0.8 + _noise(t * SOUND_RATE) * exp(-t * 90.0) * 0.2


func crumble(pos: Vector3) -> AudioStreamPlayer3D:
	## Stone: a low rumble that falls apart.
	return _play(pos, _render("crumble", 0.45, _crumble_sample), 8.0, 38.0, 1.0, -0.5)


func _crumble_sample(t: float, length: float) -> float:
	var k := t / length
	var rumble := sin(TAU * 68.0 * t) * 0.4 + _noise(t * SOUND_RATE) * 0.35
	return rumble * exp(-t * 5.0) * sin(PI * k) * 0.8


func curse(pos: Vector3) -> AudioStreamPlayer3D:
	## A cursed prop: two notes a tritone apart, sliding down.
	return _play(pos, _render("curse", 0.8, _curse_sample), 7.0, 34.0)


func _curse_sample(t: float, length: float) -> float:
	var k := t / length
	var phase := TAU * (420.0 - 300.0 * k) * t
	var tone := sin(phase) * 0.3 + sin(phase * 1.414) * 0.18
	return tone * sin(PI * k) * 0.8


func bell(pos: Vector3) -> AudioStreamPlayer3D:
	## The school bell, and the end of the chapter: a real ring, two and a half seconds long.
	return _play(pos, _render("bell", 2.6, _bell_sample), 12.0, 90.0)


func _bell_sample(t: float, _length: float) -> float:
	var ring := sin(TAU * 523.0 * t) * 0.34 + sin(TAU * 1318.0 * t) * 0.2
	ring += sin(TAU * 2088.0 * t) * 0.12 + sin(TAU * 2810.0 * t) * 0.06
	# a second strike, slightly out of tune, is what makes a bell beat
	ring += sin(TAU * 529.0 * t) * 0.16
	return ring * exp(-t * 2.0) * 0.7


func door(pos: Vector3) -> AudioStreamPlayer3D:
	## A door: a hinge creak and the latch.
	return _play(pos, _render("door", 0.6, _door_sample), 6.0, 26.0, 1.0, -2.0)


func _door_sample(t: float, length: float) -> float:
	var k := t / length
	var creak := sin(TAU * (180.0 + 90.0 * k) * t + sin(TAU * 6.0 * t) * 3.0) * 0.12
	var scrape := _noise(t * SOUND_RATE) * 0.18
	var latch := sin(TAU * 150.0 * t) * exp(-t * 18.0) * 0.4
	return (creak + scrape) * sin(PI * k) * 0.6 + latch


func checkpoint(pos: Vector3) -> AudioStreamPlayer3D:
	## A lamp post lights: one soft, warm ping that rings on.
	return _play(pos, _render("checkpoint", 0.9, _checkpoint_sample), 8.0, 40.0, 1.0, -1.0)


func _checkpoint_sample(t: float, _length: float) -> float:
	var tone := sin(TAU * 784.0 * t) * 0.3 + sin(TAU * 1176.0 * t) * 0.16
	return tone * exp(-t * 5.0) * 0.85


func book_open() -> AudioStreamPlayer:
	## The notebook opens: paper and a soft cover.
	return _ui(_render("book_open", 0.5, _book_open_sample), -2.0)


func _book_open_sample(t: float, length: float) -> float:
	var k := t / length
	var paper := _noise(t * SOUND_RATE) * (0.5 + 0.5 * sin(TAU * 30.0 * t)) * 0.28
	var cover := sin(TAU * 90.0 * t) * exp(-t * 22.0) * 0.3
	return (paper * sin(PI * k) + cover) * 0.75


func book_close() -> AudioStreamPlayer:
	## The notebook shuts: a lower cover and one page settling.
	return _ui(_render("book_close", 0.4, _book_close_sample), -2.0)


func _book_close_sample(t: float, length: float) -> float:
	var k := t / length
	var cover := sin(TAU * 70.0 * t) * exp(-t * 18.0) * 0.4
	var paper := _noise(t * SOUND_RATE) * exp(-t * 26.0) * 0.18
	return (cover + paper) * sin(PI * k) * 0.8


func page_turn() -> AudioStreamPlayer:
	## One page of the book.
	return _ui(_render("page", 0.26, _page_sample), -4.0)


func _page_sample(t: float, length: float) -> float:
	var k := t / length
	return _noise(t * SOUND_RATE) * (0.5 + 0.5 * sin(TAU * 26.0 * t)) * sin(PI * k) * 0.35


func sticker_place() -> AudioStreamPlayer:
	## A sticker pressed onto a potion page: one soft press with a sparkle.
	return _ui(_render("sticker_place", 0.22, _sticker_place_sample), -3.0)


func _sticker_place_sample(t: float, length: float) -> float:
	var k := t / length
	var press := sin(TAU * 210.0 * t) * exp(-t * 30.0) * 0.35
	var sparkle := sin(TAU * 1568.0 * t) * exp(-t * 12.0) * 0.12
	return (press + sparkle) * sin(PI * k) * 0.85


func dialog_tick() -> AudioStreamPlayer:
	## One line of dialog. It is a tick, not a voice.
	return _ui(_render("dialog_tick", 0.05, _dialog_tick_sample), -6.0)


func _dialog_tick_sample(t: float, _length: float) -> float:
	return _noise(t * SOUND_RATE) * exp(-t * 90.0) * 0.3 + sin(TAU * 1200.0 * t) * exp(-t * 80.0) * 0.12


func fanfare() -> AudioStreamPlayer:
	## The rank page: four notes up, the chapter's last sound.
	return _ui(_render("fanfare", 1.2, _fanfare_sample), -2.0)


func _fanfare_sample(t: float, length: float) -> float:
	var step := length / 4.0
	var index := clampi(int(t / step), 0, 3)
	var local := t - float(index) * step
	var notes := [523.0, 659.0, 784.0, 1046.0]
	var f: float = notes[index]
	var tone := sin(TAU * f * t) * 0.3 + sin(TAU * f * 2.0 * t) * 0.08
	return tone * exp(-local * 4.0) * 0.85
