extends Node3D

@export var stops: Array[String]
@export var kms: Array[float]
@export var orders: Array[NodePath]

var at = 0
var km = 341.0
var waiting = false
var bounced = false
var arriving = false

@onready var train = $Train
@onready var outside = $Outside
@onready var player = $Player


func _ready():
	for who in $People.get_children():
		who.asked.connect(_on_asked)
		who.arrived_with_glass.connect(_on_brought_back)
	outside.station(stops[0], 0.0)
	train.doors(true)
	player.set_physics_process(false)


func _process(delta):
	if waiting:
		km -= train.speed * delta * 0.06
	$Wall/Km.text = "%d km" % roundi(km)
	if arriving and outside.to_station < train.speed * train.speed / (2 * train.brake):
		arriving = false
		arrive()


func _input(event):
	if not $Hud/Title.visible and event.is_action_pressed(&"free_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not $Hud/Title.visible and event.is_action_released(&"free_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Input.is_action_pressed(&"free_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if $Hud/Title.visible:
			start()


func start():
	$Hud/Title.hide()
	player.camera.make_current()
	player.set_physics_process(true)
	await say($People/Regular, "evening, you must be the nephew or the niece or whatever")
	await say($People/Regular, "my brothers sat down there in a brown coat, can you take him one. the one whos awake")
	ask()
	$People/Regular.seat = $Train/Seats/Seat3R
	$People/Regular.sit_down()
	$People/Leaver.leave_train(Vector3(2.6, 0, -17.72))
	await get_tree().create_timer(9.0).timeout
	depart()


func wanted():
	return get_node(orders[at])


func ask():
	waiting = true
	$Stall/Slip.write(wanted().note)
	$Paper.play()


func depart():
	$Whistle.play()
	train.doors(false)
	await get_tree().create_timer(2.0).timeout
	train.go()


func say(who, words):
	$Hud/Words.text = words
	who.look(player)
	await get_tree().create_timer(1.0 + words.length() * 0.05).timeout
	if $Hud/Words.text == words:
		$Hud/Words.text = ""


func _on_player_looked_at(words):
	$Hud/Prompt.text = words


func _on_counter_taken(glass):
	player.take(glass)


func _on_asked(who):
	if not player.held or not waiting:
		say(who, who.talk)
		return
	$Stall.held = null
	var glass = player.give()
	who.hold(glass)
	if who == wanted() and glass.extra == who.wants and glass.heat > 0.15:
		right(who)
	else:
		bounce(who)


func right(who):
	waiting = false
	say(who, who.thanks)
	await get_tree().create_timer(1.5).timeout
	if bounced:
		bounced = false
		$Whistle.play()
		train.hurry()
	outside.station(stops[at + 1], 700.0)
	arriving = true
	create_tween().tween_property(self, "km", kms[at + 1], 700.0 / train.target)


func arrive():
	train.stop()
	at += 1
	await get_tree().create_timer(4.0).timeout
	train.doors(true)
	if at == orders.size():
		return
	await get_tree().create_timer(6.0).timeout
	ask()
	depart()


func bounce(who):
	waiting = false
	bounced = true
	say(who, who.wrong)
	await get_tree().create_timer(1.6).timeout
	player.shake(0.06)
	train.bounce()
	await train.stopped
	outside.station(stops[at], -113.0)
	create_tween().tween_property(self, "km", kms[at], 10.0)
	outside.tunnel(true)
	swap_seats(who)
	who.bring_back($Train/CounterSpot.global_position)
	if not $People/Leaver.visible:
		$People/Leaver.come_back(Vector3(2.6, 0, -17.72))
	await train.rolled_back
	outside.tunnel(false)
	create_tween().tween_property(outside, "to_station", 0.0, 0.8)
	train.lights(true)
	train.doors(true)
	await get_tree().create_timer(4.0).timeout
	ask()
	depart()


func swap_seats(but):
	var sitting = $People.get_children().filter(func(p): return p.seat and p != but and p.visible)
	var one = wanted()
	if one == but:
		one = sitting.pick_random()
	var other = sitting.pick_random()
	var seat = one.seat
	one.sit(other.seat)
	other.sit(seat)


func _on_brought_back(who):
	say(who, "this one isnt mine")
