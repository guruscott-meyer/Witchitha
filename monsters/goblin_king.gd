class_name GoblinKing extends Goblin
## The playground bully, and the last goblin in the yard. He only comes out when every
## other goblin is vanquished, and he brings a standard group of goblins with him. More
## goblins run out whenever his group is gone and he still stands.
##
## He fights with three attacks:
## - a pogo leap that flies further and higher than a pogo kid's hop, and steers to
##   land on her head;
## - the skipping rope, spun with a longer reach than the other rope kids;
## - a slingshot that fires three stones in a spread.
##
## He never runs from a toaded neighbour. When he falls, the playground is won.

signal defeated

const SCENE := preload("res://scenes/creatures/goblin_king.tscn")

const KING_HP := 180.0
const KING_SPEED := 2.5
const KING_KEEP_RANGE := 5.0
## The pogo leap: a long jump aimed at her head. POGO_AIR is the flight time in seconds.
const POGO_AIR := 1.15
const POGO_RANGE := 18.0
const POGO_HIT_RADIUS := 1.7
const POGO_COOLDOWN := 3.6
## A small bounce between attacks, so he never stands flat-footed.
const POGO_HOP := 6.0
## The big rope: the pivot's rope is 3.1 m long and the sweep reaches past a skipper's.
const KING_ROPE_RANGE := 4.2
const KING_ROPE_TIME := 1.2
const KING_ROPE_HITS := [0.15, 0.5, 0.85]
const KING_ROPE_SPIN := 10.5
const KING_ROPE_COOLDOWN := 4.8
## The slingshot: three stones, the middle one on her and one on either side. It
## reaches as far as her spells do (SpellCaster.AIM_RANGE).
const KING_SLING_RANGE := SpellCaster.AIM_RANGE
const KING_SLING_SPEED := 20.0
const KING_SLING_SPREAD := 0.24
const KING_SLING_COOLDOWN := 3.8
## Where the stones leave his hand, above his feet, and how far he looks for a clear
## spot when a wall or prop is right there.
const SLING_ORIGIN_HEIGHT := 0.8
const SLING_CLEAR_RADIUS := 0.35
const SLING_CLEAR_STEP := 0.2
const SLING_CLEAR_STEPS := 8
const ATTACK_GAP := 0.55

## The HUD shows a boss battle bar while he is alive, like the chapter bosses.
var display_name := "Goblin King"
var bar_colour := Color(0.95, 0.72, 0.18)

var _attack_wait := 0.8
var _pogo_wait := 0.0
var _sling_wait := 0.0
var _pogo_air := false
var _pogo_time := 0.0


func _init() -> void:
    kind = Kind.THROWER
    wears_overalls = true
    affinity_chance = AFFINITY_CHANCE


func _ready() -> void:
    kind = Kind.THROWER
    super._ready()
    max_hp = KING_HP
    hp = KING_HP
    move_speed = KING_SPEED
    preferred_range = KING_KEEP_RANGE
    tags = ["goblin", "king"]
    add_to_group("goblin_king")
    add_to_group("boss")


func _look_scene() -> PackedScene:
    return SCENE


func _think(delta: float) -> void:
    if player == null or not is_instance_valid(player):
        return
    _tick_rope(delta)
    _rope_wait = maxf(_rope_wait - delta, 0.0)
    _pogo_wait = maxf(_pogo_wait - delta, 0.0)
    _sling_wait = maxf(_sling_wait - delta, 0.0)
    _attack_wait = maxf(_attack_wait - delta, 0.0)
    scared_timer = 0.0

    var to_player := player.global_position - global_position
    var flat := Vector3(to_player.x, 0.0, to_player.z)
    var dist := flat.length()
    var dir := flat.normalized()

    if _pogo_air:
        _pogo_time += delta
        # steer in the air, so the leap comes down on her head
        var remaining := maxf(POGO_AIR - _pogo_time, 0.18)
        velocity.x = lerpf(velocity.x, flat.x / remaining, clampf(delta * 2.6, 0.0, 1.0))
        velocity.z = lerpf(velocity.z, flat.z / remaining, clampf(delta * 2.6, 0.0, 1.0))
        rotation.y = atan2(dir.x, dir.z)
        _move_intent = Vector3(velocity.x, 0.0, velocity.z)
        if _pogo_time > 0.15 and is_on_floor():
            _land_pogo()
        return

    if _rope_swing > 0.0:
        # he plants his feet and swings the big rope round
        velocity.x = 0.0
        velocity.z = 0.0
        rotation.y = atan2(dir.x, dir.z)
        return

    if _attack_wait <= 0.0:
        if _rope_wait <= 0.0 and dist <= KING_ROPE_RANGE - 0.2:
            _begin_rope()
            return
        if _pogo_wait <= 0.0 and is_on_floor() and dist > 2.0 and dist <= POGO_RANGE:
            _start_pogo()
            return
        if _sling_wait <= 0.0 and dist > 3.0 and dist <= KING_SLING_RANGE and has_line_of_sight():
            _fire_slingshot()
            _sling_wait = KING_SLING_COOLDOWN
            _attack_wait = ATTACK_GAP
            velocity.x = 0.0
            velocity.z = 0.0
            rotation.y = atan2(dir.x, dir.z)
            return

    if _corner_wait > 0.0:
        # Cornered: he stops pushing at the wall and goes back to his attacks.
        velocity.x = 0.0
        velocity.z = 0.0
        rotation.y = atan2(dir.x, dir.z)
        return

    # keep his distance and face her: he is far too big to run from anyone
    var approach := 0.0
    if dist < preferred_range - 1.0:
        approach = -0.8
    elif dist > preferred_range + 1.5:
        approach = 1.0
    var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * 0.45
    _wobble += delta * 1.5
    velocity.x = (dir.x * approach + strafe.x) * move_speed
    velocity.z = (dir.z * approach + strafe.z) * move_speed
    _move_intent = Vector3(velocity.x, 0.0, velocity.z)
    rotation.y = atan2(dir.x, dir.z)
    if is_on_floor():
        velocity.y = POGO_HOP


func _begin_rope() -> void:
    _start_rope()
    _rope_wait = KING_ROPE_COOLDOWN
    _attack_wait = KING_ROPE_TIME + ATTACK_GAP
    velocity.x = 0.0
    velocity.z = 0.0


func rope_range() -> float:
    return KING_ROPE_RANGE


func rope_time() -> float:
    return KING_ROPE_TIME


func rope_hit_times() -> Array:
    return KING_ROPE_HITS


func rope_spin_speed() -> float:
    return KING_ROPE_SPIN


func _start_pogo() -> void:
    ## A long leap that tries to come down on her head.
    _pogo_air = true
    _pogo_time = 0.0
    _pogo_wait = POGO_COOLDOWN
    _attack_wait = POGO_AIR + ATTACK_GAP
    if player == null or not is_instance_valid(player):
        return
    var to_player := player.global_position - global_position
    to_player.y = 0.0
    velocity = Vector3(to_player.x / POGO_AIR, GRAVITY * POGO_AIR * 0.5, to_player.z / POGO_AIR)
    rotation.y = atan2(to_player.x, to_player.z)
    DestructionManager.spawn_flash(global_position + Vector3.UP * 0.1, Color(0.95, 0.88, 0.6), 0.25)


func _land_pogo() -> void:
    _pogo_air = false
    _pogo_time = 0.0
    velocity.x = 0.0
    velocity.z = 0.0
    DestructionManager.thunk(global_position)
    DestructionManager.spawn_flash(global_position + Vector3.UP * 0.1, Color(0.85, 0.72, 0.4), 0.35)
    if player != null and is_instance_valid(player):
        var gap := Vector2(player.global_position.x - global_position.x,
            player.global_position.z - global_position.z).length()
        if gap <= POGO_HIT_RADIUS and absf(player.global_position.y - global_position.y) < 1.6:
            # A landing on her head carries his affinity's status, or stuns her when he has none.
            var landing_status := attack_status(ReactionTable.monster_status(SpellSpec.Glitter.YELLOW))
            var landing_element := SpellSpec.Glitter.YELLOW
            if affinity != ReactionTable.AFFINITY_NONE:
                landing_element = affinity
            player.take_damage(GameState.PIECE_HP, landing_status, landing_element)
    _pogo_wait = POGO_COOLDOWN
    _attack_wait = ATTACK_GAP


func _fire_slingshot() -> void:
    ## Three stones: one at her, one on each side of the fan. The middle stone leaves
    ## on the arc that lands on her, however far, so the extra reach still hits.
    if player == null or not is_instance_valid(player):
        return
    var target := player.global_position + Vector3.UP * 0.35
    var origin := _sling_origin(target)
    var lob := SpellResolver.lob_velocity(origin, target, Gravel.GRAVITY, KING_SLING_SPEED)
    for angle in [-KING_SLING_SPREAD, 0.0, KING_SLING_SPREAD]:
        var shot: Vector3 = lob.rotated(Vector3.UP, float(angle))
        Gravel.spawn(get_parent(), origin, shot, player, 0.1, 0.0, attack_status(), attack_element())
    DestructionManager.throw_stone(origin)
    _hit_flash = 0.06


func _sling_origin(target: Vector3) -> Vector3:
    ## Move the launch point toward her until it is clear of any wall or prop, so the
    ## first stone does not break on geometry beside him.
    var origin := global_position + Vector3.UP * SLING_ORIGIN_HEIGHT
    var space := get_world_3d().direct_space_state
    if space == null:
        return origin
    var toward := target - origin
    toward.y = 0.0
    var dir := toward.normalized() if toward.length() > 0.01 else Vector3.ZERO
    var shape := SphereShape3D.new()
    shape.radius = SLING_CLEAR_RADIUS
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = Grey.LAYER_WORLD
    for i in SLING_CLEAR_STEPS + 1:
        query.transform = Transform3D(Basis.IDENTITY, origin)
        if space.intersect_shape(query, 1).is_empty():
            return origin
        origin += dir * SLING_CLEAR_STEP
    return origin


func scare() -> void:
    ## The king does not run when a neighbour is toaded.
    pass


func _defeat(info: DamageInfo) -> void:
    if dead:
        return
    defeated.emit()
    super._defeat(info)
