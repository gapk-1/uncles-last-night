extends Node3D

signal stopped
signal rolled_back

@export var full_speed = 22.0
@export var pull = 3.0
@export var brake = 9.0

var speed = 0.0
var target = 0.0


func _process(delta):
	var rate = pull if absf(target) > absf(speed) else brake
	speed = move_toward(speed, target, rate * delta)
	var fast = absf(speed) / full_speed
	$Sound/Wheels.pitch_scale = 0.6 + fast * 0.4
	$Sound/Wheels.volume_db = linear_to_db(0.001 + fast * 0.6)
	var lamps = $Lamps.get_children()
	RenderingServer.global_shader_parameter_set(&"lamps", Vector4(lamps[0].bright, lamps[1].bright, lamps[2].bright, lamps[3].bright))
	RenderingServer.global_shader_parameter_set(&"van_lamp", lamps[4].bright)
	RenderingServer.global_shader_parameter_set(&"stall_lamp", $StallLamp.light_energy)


func go():
	target = full_speed


func hurry():
	target = full_speed * 1.5
	lights(true)


func stop():
	target = 0.0
	$Sound/Brakes.play()


func lights(on):
	var i = 0
	for lamp in $Lamps.get_children():
		lamp.turn(1.0 if on else 0.0, i * 0.35 if on else i * 0.09)
		i += 1


func doors(open):
	$Doors/Noise.play()
	create_tween().set_trans(Tween.TRANS_SINE).tween_property($Doors/Right, "position:z", -19.02 if open else -17.72, 1.1)


func bounce():
	stop()
	$Sound/Spark.play()
	lights(false)
	await get_tree().create_timer(2.6).timeout
	stopped.emit()
	await get_tree().create_timer(1.1).timeout
	target = -full_speed * 0.6
	$Sound/Tunnel.play()
	await get_tree().create_timer(10.0).timeout
	stop()
	await get_tree().create_timer(1.6).timeout
	rolled_back.emit()
