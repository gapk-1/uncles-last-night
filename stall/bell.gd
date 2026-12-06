extends Node3D

signal rang

@export var press_time := 0.06
@export var return_time := 0.18

var motion: Tween


func prompt() -> String:
	return "ring the bell"


func use(_down: bool) -> void:
	pass


func tap() -> void:
	if motion and motion.is_running():
		motion.kill()
	motion = create_tween()
	motion.tween_property($Button, "position:y", -0.013, press_time)
	motion.tween_callback(_ring)
	motion.tween_property($Button, "position:y", 0.0, return_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func leave() -> void:
	pass


func _ring() -> void:
	$Ring.play()
	rang.emit()
