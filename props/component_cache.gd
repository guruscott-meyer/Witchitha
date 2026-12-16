class_name ComponentCache extends Pickup
## A placed cache of stickers — a party bag, a tin of salt, a tissue of eggs.
## It teaches its stickers once. After that the cache pays glitter for a spare.

var carrier := SpellSpec.Carrier.PINCH
var twist := SpellSpec.Twist.NONE


static func make(parent: Node, pos: Vector3, p_carrier: int, p_twist: int = SpellSpec.Twist.NONE) -> ComponentCache:
	var cache := ComponentCache.new()
	cache.carrier = p_carrier
	cache.twist = p_twist
	parent.add_child(cache)
	cache.global_position = pos
	return cache


func _build_visual() -> void:
	var colour := SpellSpec.glitter_colour(SpellSpec.Glitter.SILVER)
	Grey.mesh_box(self, Vector3.ZERO, Vector3(0.3, 0.22, 0.3), Color(0.92, 0.88, 0.75))
	Grey.mesh_box(self, Vector3(0, 0.16, 0), Vector3(0.12, 0.12, 0.12), colour)
	var label_text: String = SpellSpec.CARRIER_SHORT[clampi(carrier, 0, 5)]
	if twist != SpellSpec.Twist.NONE:
		label_text = SpellSpec.twist_name(twist)
	var l := Grey.label(self, label_text, Vector3(0, 0.55, 0), 32, Color(1, 0.96, 0.85))
	l.no_depth_test = false


func _grant() -> String:
	var found: Array[String] = []
	var spare := 0
	if carrier >= 0:
		if ComponentPocket.find_sticker(ComponentPocket.KIND_CARRIER, carrier):
			found.append(SpellSpec.carrier_name(carrier))
			GameState.new_sticker_found.emit(ComponentPocket.KIND_CARRIER, carrier)
		else:
			spare += 2
	if twist != SpellSpec.Twist.NONE:
		if ComponentPocket.find_sticker(ComponentPocket.KIND_TWIST, twist):
			found.append(SpellSpec.twist_name(twist) + " twist")
			GameState.new_sticker_found.emit(ComponentPocket.KIND_TWIST, twist)
		else:
			spare += 2

	var text := ""
	if found.size() == 1:
		text = "Found a sticker: %s" % found[0]
	elif found.size() == 2:
		text = "Found 2 stickers: %s and %s" % [found[0], found[1]]
	if spare > 0:
		var spare_colour := GlitterPouch.loot_colour()
		GlitterPouch.add(spare_colour, spare)
		var payout := "%d %s" % [spare, SpellSpec.glitter_name(spare_colour)]
		if text == "":
			text = "A spare sticker — %s instead" % payout
		else:
			text += " (+%s)" % payout
	return text


func _sound_kind() -> String:
	return "sticker"


func _flash_colour() -> Color:
	return Color(1.0, 0.95, 0.7)
