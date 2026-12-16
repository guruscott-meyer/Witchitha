class_name Interact extends Node3D
## Something in a room she can activate with Space: a door, her wardrobe, the chalk circle.
## The main scene finds the nearest one in reach and puts its line on the screen, so a
## room only has to place one and connect `used`.

signal used

var text := ""
var reach := 1.9
var enabled := true


func _ready() -> void:
	add_to_group("interact")


func prompt_text() -> String:
	if not enabled or text.is_empty():
		return ""
	return "Space: " + text


func interact(_player: Node3D) -> void:
	if enabled:
		used.emit()
