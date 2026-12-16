class_name DamageInfo extends RefCounted
## §14.3: the one tiny contract every hittable thing implements.

var amount: float = 0.0
var element: int = SpellSpec.Glitter.SILVER
var impulse: Vector3 = Vector3.ZERO
var point: Vector3 = Vector3.ZERO
## The way the hit travels, from the shot to the target. A shield reads it.
var direction: Vector3 = Vector3.ZERO
var source: Node = null
var spell: SpellData = null
var toad: bool = false
var from_cat: bool = false
var status: Dictionary = {}


static func make(p_amount: float, p_element: int, p_point: Vector3, p_source: Node = null, p_spell: SpellData = null) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = p_amount
	info.element = p_element
	info.point = p_point
	info.source = p_source
	info.spell = p_spell
	if p_spell != null:
		info.toad = p_spell.toad
		info.status = ReactionTable.monster_status(p_element)
	return info
