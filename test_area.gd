extends Node2D

@onready var player = $Player

var time_for_debug_update : float

func _on_area_2d_body_entered(body: Node2D) -> void:
	body.launch(2000,$Area2D/CollisionShape2D.global_position.direction_to(body.global_position))

func _process(delta: float) -> void:
	time_for_debug_update -= delta
	if time_for_debug_update <= 0:
		debug_stats_update()
		time_for_debug_update = 0.1
	

func debug_stats_update():
	$TestStats/VBoxContainer/Speed.text = str('Current speed: ', round(player.velocity.length()),'p/s')
	$TestStats/VBoxContainer/CoyoteTimeLeft.text = str('Coyote time left: ',$Player.coyote_left, 's')
	$TestStats/VBoxContainer/FPS.text = str('FPS: %2.f'%(1/get_process_delta_time()))
