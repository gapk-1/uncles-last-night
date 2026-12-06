extends Node3D

@export var train: Node3D

var travelled = 0.0
var to_station = 2000.0


func _process(delta):
	var step = train.speed * delta
	travelled += step
	to_station -= step
	$Near.position.z = fposmod(travelled, 84.0)
	$Far.position.z = fposmod(travelled * 0.35, 336.0)
	$Tunnel/Bricks.position.z = fposmod(travelled, 84.0)
	$Tunnel/Sweep.position.z = fposmod(travelled, 28.0)
	$Platform.position.z = -17.72 - to_station
	$Platform.visible = absf(to_station) < 160


func station(title, metres):
	$Platform/Board/Name.text = title
	to_station = metres


func tunnel(on):
	var ahead = -260.0 if train.speed >= 0 else 260.0
	var tween = create_tween()
	if on:
		$Tunnel.position.z = ahead
		$Tunnel.show()
		tween.tween_property($Tunnel, "position:z", 0.0, 3.0)
	else:
		tween.tween_property($Tunnel, "position:z", -ahead, 3.0)
		tween.tween_callback($Tunnel.hide)
