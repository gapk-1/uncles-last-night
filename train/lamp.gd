extends Node3D

@export var flicker = 0.0

var on = 1.0
var bright = 1.0


func _process(delta):
	var want = on
	if flicker > 0 and on > 0 and randf() < flicker * delta:
		bright = randf_range(0.0, 0.3)
	bright = move_toward(bright, want, delta * 5)
	$Light.light_energy = bright * 1.6
	$Tube.material_override.emission_energy_multiplier = 0.05 + bright * 1.4


func turn(to, after = 0.0):
	create_tween().tween_property(self, "on", to, 0.05).set_delay(after)
