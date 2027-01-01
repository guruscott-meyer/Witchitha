class_name Night extends RefCounted
## Night lighting helpers. The world is dark; warm streetlamps and room lamps carry the
## light, and a faint cold moon overhead keeps shapes readable in the shadows.

const LAMP_COLOUR := Color(1.0, 0.78, 0.45)
const BULB_COLOUR := Color(1.0, 0.86, 0.55)
const MOON_COLOUR := Color(0.55, 0.66, 0.95)
## A streetlamp throws a wide warm pool, brighter than any moon.
const LAMP_ENERGY := 5.5
const LAMP_RANGE := 16.0
## A lit lamp glows a little stronger, so waking at one reads.
const LIT_BOOST := 1.3
## A room lamp is a gentle warm pool in the dark.
const ROOM_ENERGY := 1.4
const ROOM_RANGE := 13.0


static func street_lamp(parent: Node3D, pos: Vector3, energy: float = LAMP_ENERGY,
		reach: float = LAMP_RANGE) -> OmniLight3D:
	## A warm lamp with shadows and a slow distance fade, so a street of them stays
	## cheap. `pos` is local to `parent`.
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = LAMP_COLOUR
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.15
	light.light_specular = 0.6
	light.shadow_enabled = true
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.shadow_bias = 0.05
	light.distance_fade_enabled = true
	light.distance_fade_begin = 42.0
	light.distance_fade_length = 12.0
	parent.add_child(light)
	return light


static func room_lamp(parent: Node3D, pos: Vector3, colour: Color = BULB_COLOUR,
		energy: float = ROOM_ENERGY, reach: float = ROOM_RANGE,
		shadows: bool = false) -> OmniLight3D:
	## A lamp inside a room. It adds a small glowing bulb at the light, so the light
	## has a source the player can see. `pos` is local to `parent`.
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.0
	light.shadow_enabled = shadows
	if shadows:
		light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	parent.add_child(light)
	bulb(parent, pos, colour)
	return light


static func bulb(parent: Node3D, pos: Vector3, colour: Color = BULB_COLOUR) -> MeshInstance3D:
	## A small glowing bulb, so a light has a source the eye can find.
	var globe := Grey.mesh_sphere(parent, pos, 0.1, colour)
	globe.material_override = Grey.mat(colour, false, 3.0)
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return globe
