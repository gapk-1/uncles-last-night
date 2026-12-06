extends Node3D

signal taken(glass)

const GLASS = preload("res://stall/glass.tscn")

@export var take_level := 0.6
@export var spill_level := 1.12
@export var cold_heat := 0.15
@export var pull_time := 0.76
@export var release_from := 0.78
@export var release_grace := 0.18
@export var pull_height := 0.29
@export var pull_beats := 3
@export var settle_time := 0.22

var held
var amount := 0.0
var adding := false
var beats := 0
var elapsed := 0.0
var pulling := false
var waiting := false
var pull_level := 0.0
var held_visible := true
var returning := false
var settle: Tween

@onready var glass = $Spot/Glass
@onready var spare = $Spot/Spare
@onready var stream: MultiMesh = $Spot/Stream.multimesh


func _ready() -> void:
	$Kettle.aim($Spot/Rim.global_position)


func prompt() -> String:
	if is_instance_valid(held):
		return "pull it again to warm it" if can_pull() else "hands full"
	if amount < take_level or adding:
		return ""
	return "take the " + ("chai" if glass.extra == "plain" else glass.extra + " chai")


func use(down: bool) -> void:
	if not down:
		waiting = false
		if pulling:
			finish_beat(elapsed >= pull_time * release_from)
		return
	if waiting or not can_pull() or (settle and settle.is_running()):
		return
	if not pulling:
		start_beat()
	elapsed += get_physics_process_delta_time()
	show_beat(minf(elapsed / pull_time, 1.0))
	if elapsed > pull_time * (1.0 + release_grace):
		waiting = true
		finish_beat(false)


func tap() -> void:
	if is_instance_valid(held) or amount < take_level or adding:
		return
	$Kettle.stop()
	held = glass
	glass.reparent($Carry)
	replace_glass()
	taken.emit(held)


func leave() -> void:
	waiting = false
	if spare.visible and not returning:
		cancel_pull()


func can_pull() -> bool:
	return is_instance_valid(held) and held.heat <= cold_heat and amount == 0.0 and not adding and glass.extra == "plain"


func replace_glass() -> void:
	amount = 0.0
	glass = GLASS.instantiate()
	$Spot.add_child(glass, true)


func _on_poured(value: float) -> void:
	amount += value
	if amount > spill_level:
		$Kettle.blocked = true
		$Kettle.stop()
		$Hiss.play()
		glass.hide()
		glass.queue_free()
		replace_glass()
	else:
		glass.level = amount
		glass.heat = 1.0


func _on_jar_requested(jar) -> void:
	if adding or spare.visible:
		return
	adding = true
	$Kettle.stop()
	$Kettle.available = false
	jar.scoop($Spot/Rim.global_position)


func _on_extra_added(extra: String) -> void:
	glass.extra = extra
	adding = false
	$Kettle.available = true


func start_beat() -> void:
	if not spare.visible:
		held_visible = held.visible
		held.hide()
		pull_level = held.level
		glass.cools = false
		spare.show()
		$Kettle.available = false
	pulling = true
	elapsed = 0.0
	$Spot/Pour.play()


func finish_beat(good: bool) -> void:
	pulling = false
	var progress := minf(elapsed / pull_time, 1.0)
	settle = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	settle.tween_method(show_beat, progress, 1.0 if good else 0.0, settle_time)
	settle.tween_callback(end_beat.bind(good))


func end_beat(good: bool) -> void:
	$Spot/Pour.stop()
	if not good or not can_pull():
		return_glasses()
		return
	beats += 1
	if beats >= pull_beats:
		held.heat = 1.0
		$Spot/Steam.position = spare.position + $Spot/Rim.position if beats % 2 else glass.position + $Spot/Rim.position
		$Spot/Steam.restart()
		$Spot/Steam.emitting = true
		return_glasses()


func cancel_pull() -> void:
	if settle and settle.is_running():
		settle.kill()
	pulling = false
	$Spot/Pour.stop()
	return_glasses()


func return_glasses() -> void:
	returning = true
	$Spot/Stream.hide()
	settle = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	settle.tween_property(glass, "position", Vector3.ZERO, settle_time)
	settle.tween_property(glass, "rotation:z", 0.0, settle_time)
	settle.tween_property(glass, "level", 0.0, settle_time)
	settle.tween_property(spare, "position", Vector3(-0.0775, 0.0, -0.055), settle_time)
	settle.tween_property(spare, "rotation:z", 0.0, settle_time)
	settle.tween_property(spare, "level", 0.0, settle_time)
	settle.chain().tween_callback(reset_pull)


func reset_pull() -> void:
	returning = false
	beats = 0
	spare.hide()
	glass.position = Vector3.ZERO
	glass.level = 0.0
	glass.cools = true
	$Spot/Stream.hide()
	$Kettle.available = true
	if is_instance_valid(held):
		held.visible = held_visible


func show_beat(progress: float) -> void:
	var source = glass if beats % 2 == 0 else spare
	var target = spare if beats % 2 == 0 else glass
	var direction := -1.0 if beats % 2 == 0 else 1.0
	var lift := sin(progress * PI)
	var spread := smoothstep(0.0, 1.0, lift)
	var reach := 0.0775 + 0.035 * spread
	var source_rest := Vector3(-reach * direction, pull_height * spread, -0.055)
	source.position = Vector3.ZERO.lerp(source_rest, smoothstep(0.0, 0.18, progress)) if beats == 0 else source_rest
	target.position = Vector3(reach * direction, 0.035 * spread, -0.055)
	source.rotation.z = direction * -0.48 * spread
	target.rotation.z = 0.0
	var flow := smoothstep(0.12, 0.9, progress)
	source.level = pull_level * (1.0 - flow)
	target.level = pull_level * flow
	var from: Vector3 = source.position + $Spot/Rim.position.rotated(Vector3.BACK, source.rotation.z)
	var to: Vector3 = target.position + $Spot/Rim.position
	$Spot/Pour.position = from
	$Spot/Pour.pitch_scale = 0.85 + 0.65 * spread
	$Spot/Stream.visible = progress > 0.12 and progress < 0.95
	if not $Spot/Stream.visible:
		return
	var start := from
	for i in stream.instance_count:
		var fraction := float(i + 1) / stream.instance_count
		var end := from.lerp(to, fraction) + Vector3.UP * (0.12 * spread * sin(fraction * PI))
		var axis := (end - start).normalized()
		var basis := Basis.looking_at(Vector3.FORWARD, axis)
		basis.y = axis * start.distance_to(end) * 1.05
		stream.set_instance_transform(i, Transform3D(basis, (start + end) * 0.5))
		start = end
