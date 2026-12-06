extends CharacterBody3D

signal looked_at(words)

@export var walk_speed = 2.4
@export var run_speed = 3.6
@export var mouse = 0.0021
@export var bob = 0.018

var walked = 0.0
var held = null
var _looking = null

@onready var camera = $Head/Camera


func _ready():
	$Head/Camera/Torch.hide()


func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		$Head.rotate_y(-event.relative.x * mouse)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * mouse, -1.3, 1.3)
	elif event.is_action_pressed(&"torch"):
		$Head/Camera/Torch.visible = not $Head/Camera/Torch.visible
		$Click.play()
	elif event.is_action_pressed(&"use") and _looking and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_looking.tap()
	elif event.is_action_pressed(&"tip") and held:
		drop()


func _physics_process(delta):
	var input = Input.get_vector(&"left", &"right", &"forward", &"back")
	var speed = run_speed if Input.is_action_pressed(&"run") else walk_speed
	var want = $Head.basis * Vector3(input.x, 0, input.y) * speed
	velocity = velocity.lerp(want, 1 - exp(-delta * 10))
	move_and_slide()
	position.y = 0
	var step = velocity.length() * delta
	if int(walked / 0.8) != int((walked + step) / 0.8):
		$Step.pitch_scale = randf_range(0.9, 1.1)
		$Step.play()
	walked += step
	_look()


func _process(delta):
	camera.position.y = lerpf(camera.position.y, 1.58 + sin(walked * 7.8) * bob, 1 - exp(-delta * 20))


func _look():
	var found = null
	if $Head/Camera/Reach.is_colliding():
		found = $Head/Camera/Reach.get_collider().owner
	if found != _looking:
		if _looking:
			_looking.leave()
		_looking = found
	if _looking:
		_looking.use(Input.is_action_pressed(&"use"))
		looked_at.emit(_looking.prompt())
	else:
		looked_at.emit("")


func take(glass):
	held = glass
	glass.reparent($Head/Camera/Hand)
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(glass, "transform", Transform3D.IDENTITY, 0.35)
	$Clink.play()


func give():
	var glass = held
	held = null
	return glass


func drop():
	give().queue_free()
	$Splash.play()


func shake(strength):
	var tween = create_tween()
	for i in 6:
		var off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * (1 - i / 6.0)
		tween.tween_property(camera, "h_offset", off.x, 0.05)
		tween.parallel().tween_property(camera, "v_offset", off.y, 0.05)
	tween.tween_property(camera, "h_offset", 0.0, 0.1)
	tween.parallel().tween_property(camera, "v_offset", 0.0, 0.1)
