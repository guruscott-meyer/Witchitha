class_name WitchBody extends Node3D
## Her body: a small skeleton of hip, knee, shoulder and elbow joints, so the walk,
## the jump and the cast come from the joints and not from a bobbing box.
##
## The rig faces +Z. The hips sit at HIP_Y, the legs hang under them, and the torso
## carries the arms, the head and the hat. The look lives in scenes/witch/: `witch.tscn`
## holds the rig, the boots, the cape, the rake and the clips for idling, walking, the
## air, casting and swinging; each skin, face, dress, hat and hairstyle is its own .tscn
## and is dropped onto its joints here. Her skin and her face come from Wardrobe too.
## The rake she calls her wand sits in the right hand and lifts when she casts.

## What she wears lives in the scene for each piece, under scenes/witch/.
const RIG_SCENE := preload("res://scenes/witch/witch.tscn")
const SKIN_SCENES := {
	"pale": preload("res://scenes/witch/skins/skin_pale.tscn"),
	"peach": preload("res://scenes/witch/skins/skin_peach.tscn"),
	"rosy": preload("res://scenes/witch/skins/skin_rosy.tscn"),
	"honey": preload("res://scenes/witch/skins/skin_honey.tscn"),
	"brown": preload("res://scenes/witch/skins/skin_brown.tscn"),
	"deep": preload("res://scenes/witch/skins/skin_deep.tscn"),
	"green": preload("res://scenes/witch/skins/skin_green.tscn"),
}
const FACE_SCENES := {
	"pale|round": preload("res://scenes/witch/faces/face_pale_round.tscn"),
	"pale|bright": preload("res://scenes/witch/faces/face_pale_bright.tscn"),
	"pale|sleepy": preload("res://scenes/witch/faces/face_pale_sleepy.tscn"),
	"pale|fierce": preload("res://scenes/witch/faces/face_pale_fierce.tscn"),
	"peach|round": preload("res://scenes/witch/faces/face_peach_round.tscn"),
	"peach|bright": preload("res://scenes/witch/faces/face_peach_bright.tscn"),
	"peach|sleepy": preload("res://scenes/witch/faces/face_peach_sleepy.tscn"),
	"peach|fierce": preload("res://scenes/witch/faces/face_peach_fierce.tscn"),
	"rosy|round": preload("res://scenes/witch/faces/face_rosy_round.tscn"),
	"rosy|bright": preload("res://scenes/witch/faces/face_rosy_bright.tscn"),
	"rosy|sleepy": preload("res://scenes/witch/faces/face_rosy_sleepy.tscn"),
	"rosy|fierce": preload("res://scenes/witch/faces/face_rosy_fierce.tscn"),
	"honey|round": preload("res://scenes/witch/faces/face_honey_round.tscn"),
	"honey|bright": preload("res://scenes/witch/faces/face_honey_bright.tscn"),
	"honey|sleepy": preload("res://scenes/witch/faces/face_honey_sleepy.tscn"),
	"honey|fierce": preload("res://scenes/witch/faces/face_honey_fierce.tscn"),
	"brown|round": preload("res://scenes/witch/faces/face_brown_round.tscn"),
	"brown|bright": preload("res://scenes/witch/faces/face_brown_bright.tscn"),
	"brown|sleepy": preload("res://scenes/witch/faces/face_brown_sleepy.tscn"),
	"brown|fierce": preload("res://scenes/witch/faces/face_brown_fierce.tscn"),
	"deep|round": preload("res://scenes/witch/faces/face_deep_round.tscn"),
	"deep|bright": preload("res://scenes/witch/faces/face_deep_bright.tscn"),
	"deep|sleepy": preload("res://scenes/witch/faces/face_deep_sleepy.tscn"),
	"deep|fierce": preload("res://scenes/witch/faces/face_deep_fierce.tscn"),
	"green|round": preload("res://scenes/witch/faces/face_green_round.tscn"),
	"green|bright": preload("res://scenes/witch/faces/face_green_bright.tscn"),
	"green|sleepy": preload("res://scenes/witch/faces/face_green_sleepy.tscn"),
	"green|fierce": preload("res://scenes/witch/faces/face_green_fierce.tscn"),
}
const DRESS_SCENES := {
	"everyday": preload("res://scenes/witch/dresses/dress_everyday.tscn"),
	"soot": preload("res://scenes/witch/dresses/dress_soot.tscn"),
	"moss": preload("res://scenes/witch/dresses/dress_moss.tscn"),
	"lantern": preload("res://scenes/witch/dresses/dress_lantern.tscn"),
	"moth": preload("res://scenes/witch/dresses/dress_moth.tscn"),
}
const HAT_SCENES := {
	"pointed": preload("res://scenes/witch/hats/hat_pointed.tscn"),
	"greycap": preload("res://scenes/witch/hats/hat_greycap.tscn"),
	"strawbonnet": preload("res://scenes/witch/hats/hat_strawbonnet.tscn"),
	"sunhat": preload("res://scenes/witch/hats/hat_sunhat.tscn"),
	"star": preload("res://scenes/witch/hats/hat_star.tscn"),
}
const HAIR_SCENES := {
	"loose": preload("res://scenes/witch/hair/hair_loose.tscn"),
	"braids": preload("res://scenes/witch/hair/hair_braids.tscn"),
	"bun": preload("res://scenes/witch/hair/hair_bun.tscn"),
	"crop": preload("res://scenes/witch/hair/hair_crop.tscn"),
}

## How far a hip swings per metre walked: the walk clip runs at this pace.
const STRIDE := 1.35
## The cape flare clip starts wide and settles over this many seconds.
const FLARE_MAX := 1.8
const FLARE_FADE := 2.2
const FLARE_TIME := (FLARE_MAX - 1.0) / FLARE_FADE

## The joints an option scene can hang its parts on, by the name they carry inside the
## option scene. "Head" is on the face, the hat and the hair; each goes under the same
## joint on a name of its own.
var _joints: Dictionary = {}
## What is worn in each slot now, so a change can take the old pieces off.
var _worn: Dictionary = {}
var _look: Node3D
var _anim: AnimationPlayer
var _cape_anim: AnimationPlayer

## The skin and face she was last dressed with.
var _skin_id := ""
var _face_id := ""

## The clip running now, the action clip over it (cast or swing), and the move she is in.
var _clip := ""
var _action_clip := ""
var _speed := 0.0
var _on_floor := true
var _gliding := false


func _ready() -> void:
	_look = RIG_SCENE.instantiate() as Node3D
	_look.name = "Look"
	add_child(_look)
	for joint_name in ["Hips", "Torso", "Head", "LegLeft", "LegRight", "KneeLeft", "KneeRight",
			"ArmLeft", "ArmRight", "ElbowLeft", "ElbowRight", "HandLeft", "HandRight"]:
		_joints[joint_name] = _look.find_child(joint_name, true, false) as Node3D
	_anim = _look.get_node("AnimationPlayer") as AnimationPlayer
	_cape_anim = _look.get_node("CapePlayer") as AnimationPlayer
	_anim.animation_finished.connect(_on_anim_finished)
	_anim.play("idle")
	_clip = "idle"
	Wardrobe.changed.connect(_on_wardrobe_changed)
	rebuild_body()


func _on_wardrobe_changed() -> void:
	## A new skin or face changes the body and the head, so both are dressed again.
	## Anything else is cloth.
	if Wardrobe.skin_id() != _skin_id or Wardrobe.face_id() != _face_id:
		rebuild_body()
	else:
		rebuild_outfit()


func rebuild_body() -> void:
	## Her skin and her face, then what she wears. Her place in the room stays put:
	## this node does not move.
	_skin_id = Wardrobe.skin_id()
	_face_id = Wardrobe.face_id()
	_wear("skin", SKIN_SCENES.get(_skin_id))
	_wear("face", FACE_SCENES.get("%s|%s" % [_skin_id, _face_id]))
	rebuild_outfit()


func rebuild_outfit() -> void:
	## A new dress, hat and hairstyle, with the old ones taken off. The rig and the
	## clips stay put, so the player never loses her place.
	_wear("dress", DRESS_SCENES.get(Wardrobe.dress_id()))
	_wear("hat", HAT_SCENES.get(Wardrobe.hat_id()))
	_wear("hair", HAIR_SCENES.get(Wardrobe.hair_id()))


func _wear(slot: String, scene: PackedScene) -> void:
	## Drop the option scene's pieces onto the rig joints named in it. Each part is
	## moved under its joint and named for its slot, so two slots never clash.
	_take_off(slot)
	if scene == null:
		return
	var holder := scene.instantiate() as Node3D
	var parts: Array[Node3D] = []
	for child in holder.get_children():
		var part := child as Node3D
		if part == null:
			continue
		var joint: Node3D = _joints.get(String(part.name))
		if joint == null:
			continue
		holder.remove_child(part)
		part.name = "%s_%s" % [slot, String(part.name)]
		joint.add_child(part)
		parts.append(part)
	holder.free()
	_worn[slot] = parts


func _take_off(slot: String) -> void:
	for node in _worn.get(slot, []):
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
	_worn[slot] = []


## ------------------------------------------------------------------ movement

func animate(_delta: float, speed: float, on_floor: bool, gliding: bool) -> void:
	## One call each frame: the speed picks the walk clip and its pace, the floor picks
	## the air, and a cast or a swing plays its own clip over everything else.
	_speed = speed
	_on_floor = on_floor
	_gliding = gliding
	_update_clip()


func _update_clip() -> void:
	if _anim == null or _action_clip != "":
		return
	var want := "idle"
	if not _on_floor:
		want = "glide" if _gliding else "air"
	elif _speed > 0.05:
		want = "walk"
	if want != _clip:
		_anim.play(want, 0.15)
		_clip = want
	if want == "walk":
		_anim.speed_scale = clampf(_speed * STRIDE / TAU, 0.05, 10.0)
	else:
		_anim.speed_scale = 1.0


func _on_anim_finished(clip: StringName) -> void:
	if String(clip) != _action_clip:
		return
	_action_clip = ""
	_clip = ""
	_update_clip()


func raise_wand() -> void:
	## A cast: the arm lifts and the rake is shown forward.
	_action_clip = "cast"
	if _anim != null:
		_anim.speed_scale = 1.0
		_anim.play("cast", 0.08)


func swing_rake() -> void:
	## A hit: the arm and the rake sweep down across her for a quarter of a second.
	_action_clip = "swing"
	if _anim != null:
		_anim.speed_scale = 1.0
		_anim.play("swing", 0.05)


func flare(amount: float) -> void:
	## The cape billows on a dash or a flutter jump. The flare clip starts as wide as
	## the amount asks and settles back to rest.
	if _cape_anim == null:
		return
	var start := clampf((FLARE_MAX - amount) / FLARE_FADE, 0.0, FLARE_TIME)
	_cape_anim.play("flare")
	_cape_anim.seek(start, true)
