extends Node3D

signal heat_changed(heat: float)

@export_range(0.0, 1.0) var level := 0.0:
	set(value):
		level = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_show_tea()
@export var extra := "plain"
@export_range(0.0, 1.0) var heat := 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if heat != value:
			heat = value
			heat_changed.emit(heat)
@export var cool_time := 60.0

@export var cools := true


func _ready() -> void:
	_show_tea()


func _physics_process(delta: float) -> void:
	if cools and level > 0.0 and heat > 0.0:
		heat -= delta / cool_time


func _show_tea() -> void:
	$Tea.visible = level > 0.0
	$Tea.position.y = 0.017 + level * 0.037
	var width := lerpf(0.83, 1.0, level)
	$Tea.scale = Vector3(width, maxf(level, 0.001), width)
