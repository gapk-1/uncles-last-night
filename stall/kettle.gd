extends Node3D

signal poured(amount: float)

@export var fill_time := 3.0
@export var lift_time := 0.36
@export var lower_time := 0.3
@export var tilt := 40.0
@export var pour_height := 0.24

var available := true
var blocked := false
var lifted := false
var flowing := false
var motion: Tween
var rim: Vector3

@onready var lip: Vector3 = $Pot/Lip.position


func _physics_process(delta: float) -> void:
	if flowing:
		poured.emit(delta / fill_time)


func aim(point: Vector3) -> void:
	rim = to_local(point)


func prompt() -> String:
	return "hold to pour" if available and not blocked else ""


func use(down: bool) -> void:
	if not down:
		leave()
	elif available and not blocked and not lifted:
		lifted = true
		var angle := deg_to_rad(tilt)
		var tip := rim + Vector3.UP * pour_height
		move(tip - lip.rotated(Vector3.BACK, angle), angle, lift_time)
		motion.tween_callback(_start_flow)


func tap() -> void:
	pass


func leave() -> void:
	blocked = false
	stop()


func stop() -> void:
	if not lifted:
		return
	lifted = false
	flowing = false
	$Stream.hide()
	$Pour.stop()
	move(Vector3.ZERO, 0.0, lower_time)


func move(point: Vector3, angle: float, time: float) -> void:
	if motion and motion.is_running():
		motion.kill()
	motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property($Pot, "position", point, time)
	motion.parallel().tween_property($Pot, "rotation:z", angle, time)


func _start_flow() -> void:
	flowing = true
	$Stream.position = rim + Vector3.UP * (pour_height * 0.5)
	$Stream.scale.y = pour_height
	$Stream.show()
	$Pour.position = rim
	$Pour.play()
