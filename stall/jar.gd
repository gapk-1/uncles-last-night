extends Node3D

signal requested(jar)
signal added(extra: String)

@export_enum("sugar", "ginger", "milk") var extra := "sugar"
@export var scoop_time := 0.28
@export var carry_time := 0.42
@export var return_time := 0.34

var scooping := false

@onready var rest: Vector3 = $Spoon.position


func _ready() -> void:
	$Label.text = extra


func prompt() -> String:
	return "add " + extra if not scooping else ""


func use(_down: bool) -> void:
	pass


func tap() -> void:
	if not scooping:
		requested.emit(self)


func leave() -> void:
	pass


func scoop(rim: Vector3) -> void:
	scooping = true
	var tip := to_local(rim) + Vector3(0.035, 0.075, 0.0)
	var motion := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property($Spoon, "position", Vector3(0.03, 0.079, 0.0), scoop_time * 0.45)
	motion.parallel().tween_property($Spoon, "rotation:z", 0.0, scoop_time * 0.45)
	motion.tween_property($Spoon, "position", Vector3(0.03, 0.17, 0.0), scoop_time * 0.55)
	motion.tween_property($Spoon, "position", tip, carry_time)
	motion.tween_property($Spoon, "rotation:z", deg_to_rad(-42.0), scoop_time * 0.6)
	motion.tween_callback(_drop)
	motion.tween_property($Spoon, "position", rest, return_time)
	motion.parallel().tween_property($Spoon, "rotation:z", deg_to_rad(-25.0), return_time)
	motion.tween_callback(func(): scooping = false)


func _drop() -> void:
	$Stir.play()
	added.emit(extra)
