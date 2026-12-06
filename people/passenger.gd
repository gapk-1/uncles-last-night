extends Node3D

signal arrived_with_glass(who)
signal asked(who)

@export var walk_speed = 1.2
@export_enum("m_sit_chair_idle_neutral_01", "m_sit_chair_breathe_01", "m_sit_chair_idle_relaxed_01", "m_sit_chair_idle_look_around") var sitting = "m_sit_chair_idle_neutral_01"
@export var shirt = Color.WHITE
@export var body: PackedScene
@export var start: Marker3D
@export_enum("plain", "sugar", "ginger", "milk") var wants = "plain"
@export_multiline var note = ""
@export var talk = "hm"
@export var thanks = "oh thats good"
@export var wrong = "i didnt ask for this"

var words = ""
var seat
var glass
var walking = false
var last_step = 0.0
var last_spot: Vector3

@onready var moves = $AnimationPlayer


func _ready():
	var model = body.instantiate()
	model.name = "Model"
	add_child(model)
	$Hand.external_skeleton = ^"../Model/RootNode/Bip01/Skeleton3D"
	if start:
		sit(start)
	else:
		moves.play("m_idle_breathe_01")
	last_spot = global_position
	for mesh in $Model.find_children("*", "MeshInstance3D"):
		for i in mesh.mesh.get_surface_count():
			var material = mesh.mesh.surface_get_material(i)
			if material.resource_name == "body":
				material = material.duplicate()
				material.albedo_color = shirt
				mesh.set_surface_override_material(i, material)


func _process(_delta):
	last_step += global_position.distance_to(last_spot)
	last_spot = global_position
	if walking and last_step > 0.7:
		last_step = 0.0
		$Step.pitch_scale = randf_range(0.9, 1.1)
		$Step.play()


func sit(marker):
	seat = marker
	global_position = marker.global_position
	rotation.y = 0.0
	moves.play(sitting)
	moves.seek(randf() * moves.current_animation_length)


func get_up():
	moves.play("m_sit_stand_up_chair_01", 0.2)
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position:z", seat.global_position.z + 0.42, 1.9).set_delay(0.3)
	await moves.animation_finished
	await walk(Vector3(signf(global_position.x) * 0.2, 0, global_position.z))


func sit_down():
	await walk(Vector3(global_position.x, 0, seat.global_position.z + 0.46))
	await walk(Vector3(seat.global_position.x, 0, seat.global_position.z + 0.46))
	await face(0.0)
	moves.play("m_sit_down_chair_01", 0.2)
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position:z", seat.global_position.z, 2.4)
	await moves.animation_finished
	moves.play(sitting, 0.4)


func walk(to, backwards = false):
	var way = to - global_position
	if way.length() < 0.02:
		return
	await face(atan2(way.x, way.z) + (PI if backwards else 0.0))
	walking = true
	if backwards:
		moves.play("m_walk_neutral", 0.25, -walk_speed / 1.4, true)
	else:
		moves.play("m_walk_neutral", 0.25, walk_speed / 1.4)
	var tween = create_tween()
	tween.tween_property(self, "global_position", to, way.length() / walk_speed)
	await tween.finished
	walking = false
	moves.play("m_idle_breathe_01", 0.3)


func face(angle):
	var turn = angle_difference(rotation.y, angle)
	if absf(turn) < 0.05:
		return
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation:y", rotation.y + turn, absf(turn) / 3.2)
	await tween.finished


func bring_back(spot):
	var home = seat
	await get_up()
	await walk(Vector3(0.2, 0, spot.z))
	await face(0.0)
	arrived_with_glass.emit(self)
	await get_tree().create_timer(4.0).timeout
	glass.queue_free()
	seat = home
	await walk(Vector3(-0.2, 0, seat.global_position.z + 0.46))
	await sit_down()


func leave_train(door):
	await get_up()
	await walk(Vector3(0.2, 0, door.z))
	await walk(door)
	hide()


func come_back(door):
	show()
	await walk(Vector3(0.2, 0, door.z), true)
	await walk(Vector3(0.2, 0, seat.global_position.z + 0.46), true)
	await sit_down()


func hold(cup):
	glass = cup
	cup.reparent($Hand/Glass)
	create_tween().tween_property(cup, "transform", Transform3D.IDENTITY, 0.25)


func look(at):
	var way = at.global_position - global_position
	var turn = clampf(angle_difference(rotation.y, atan2(way.x, way.z)), -1.1, 1.1)
	var skeleton = $Hand.get_node($Hand.external_skeleton)
	var head = skeleton.find_bone("Bip01 Head")
	create_tween().tween_method(func(k): skeleton.set_bone_pose_rotation(head, skeleton.get_bone_rest(head).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, turn * k)), 0.0, 1.0, 0.4)


func prompt():
	return words


func use(_down):
	pass


func tap():
	asked.emit(self)


func leave():
	pass
