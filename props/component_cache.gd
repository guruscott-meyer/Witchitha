class_name ComponentCache extends Pickup
## A placed cache of stickers — a party bag, a tin of salt, a tissue of eggs.
## It gives its stickers every time. A cache found again pays a duplicate copy that
## can be stuck over an old sticker.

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
	var names: Array[String] = []
	var fresh_count := 0
	if carrier >= 0:
		if ComponentPocket.add_sticker(ComponentPocket.KIND_CARRIER, carrier):
			fresh_count += 1
			GameState.new_sticker_found.emit(ComponentPocket.KIND_CARRIER, carrier)
		names.append(SpellSpec.carrier_name(carrier))
	if twist != SpellSpec.Twist.NONE:
		if ComponentPocket.add_sticker(ComponentPocket.KIND_TWIST, twist):
			fresh_count += 1
			GameState.new_sticker_found.emit(ComponentPocket.KIND_TWIST, twist)
		names.append(SpellSpec.twist_name(twist) + " twist")
	if names.is_empty():
		return ""
	if names.size() == 1:
		if fresh_count == 1:
			return "Found a sticker: %s" % names[0]
		return "Another %s sticker" % names[0]
	if fresh_count == names.size():
		return "Found %d stickers: %s" % [names.size(), " and ".join(names)]
	return "%d stickers: %s" % [names.size(), " and ".join(names)]


func _sound_kind() -> String:
	return "sticker"


func _flash_colour() -> Color:
	return Color(1.0, 0.95, 0.7)
