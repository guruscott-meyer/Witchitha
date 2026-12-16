class_name GlitterCache extends Pickup
## A jar of colour left somewhere for her to find. Ceramic pays colour; this is the
## deliberate version of the same drop.

var colour: int = SpellSpec.Glitter.SILVER
var amount := 6


func _ready() -> void:
	add_to_group("glitter_drop")
	super._ready()


static func make(parent: Node, pos: Vector3, p_colour: int, p_amount: int = 6) -> GlitterCache:
	var cache := GlitterCache.new()
	cache.colour = p_colour
	cache.amount = p_amount
	parent.add_child(cache)
	cache.global_position = pos
	return cache


func _build_visual() -> void:
	var tint := SpellSpec.glitter_colour(colour)
	Grey.mesh_cylinder(self, Vector3.ZERO, 0.14, 0.3, Color(0.85, 0.9, 0.85))
	Grey.mesh_cylinder(self, Vector3(0, 0.05, 0), 0.12, 0.22, tint)
	Grey.label(self, SpellSpec.glitter_name(colour), Vector3(0, 0.5, 0), 28, Color(1, 0.96, 0.85))
	# A small cloud of the jar's own colour round the mouth, so a jar reads as glitter
	# and not as a painted tin. It follows the jar, so it is there when she picks it up.
	var cloud := Grey.glitter_cloud(self, tint, 18, 0.17, 0.03, 1.3, true)
	cloud.position = Vector3(0, 0.22, 0)


func _grant() -> String:
	## Take what fits. While she needs Silver, overflow spills into Silver. Whatever
	## still does not fit stays in the jar on the floor, and when she has Silver enough
	## the whole overflow stays in the jar.
	var label := SpellSpec.glitter_name(colour)
	var gained := amount - GlitterPouch.add(colour, amount)
	var spilled := amount - gained
	var as_silver := 0
	if spilled > 0 and GlitterPouch.needs_silver():
		as_silver = spilled - GlitterPouch.add(SpellSpec.Glitter.SILVER, spilled)
	var left := spilled - as_silver
	amount = left
	_refuse = left > 0
	var parts: Array[String] = []
	if gained > 0:
		parts.append("+%d %s glitter" % [gained, label])
	if as_silver > 0:
		parts.append("+%d Silver" % as_silver)
	if left > 0:
		if parts.is_empty():
			return "%s jar is full — cast a spell to make room" % label
		parts.append("%d %s left in the jar" % [left, label])
	return ", ".join(parts)


func _sound_kind() -> String:
	return "jar"


func _flash_colour() -> Color:
	return SpellSpec.glitter_colour(colour)
