extends CharacterBody2D

#Movement
var base_speed : float = 1000
var jump_force : float = 1500
var accel : float = 100
var deccel : float = 100
var control_dead_zone : float = 0.15
var base_coyote_time : float = 0.2
var coyote_left : float = 0.2
var buffering_time : float = 0.15
var ceiling_correction_margin : int = 60
var wall_correction_margin : int = 96
var bonk_speed_multiplier : float = 0.3
var bonk_stun_time : float = 1
var stun_time : float = 0

#States
var slashing : bool = false
var jumping : bool = false
var sliding : bool = false

#Sword
var aim : Vector2 = Vector2(1,0)
var slash_base_duration : float = 0.25
var slash_duration : float = 0
var recoil_strength : float = 1500
var recoil_velocity_multiplier : float = 0.5
var hitbox_growth_multiplier : float = 0.0005

#Sprite
var eye_offset : float = 12
var speed_scale_factor : float = 0.1
var tail_length : float = 30
@onready var playback : AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/playback")


func launch(force,direction,velocity_multiplier = recoil_velocity_multiplier):
	velocity = (abs(velocity.length()*velocity_multiplier)+force)*direction.normalized() * Vector2(1,0.6)
	sliding = false


func _physics_process(delta: float) -> void:
	#movement
	var direction : float = Input.get_axis(
		"move left",
		"move right")
	
	$Line2D.add_point(global_position)
	if $Line2D.points.size() > 90:
		$Line2D.remove_point(0)
	if stun_time <= 0:
		if (abs(velocity.x) <= abs(direction*base_speed) or sign(direction) != sign(velocity.x) or is_on_floor())  and  !sliding:
			direction = sign(direction)
			if abs(direction) > control_dead_zone:
				velocity.x = move_toward(velocity.x,direction*base_speed,accel)
			else:
				velocity.x = move_toward(velocity.x,0,deccel)
	else:
		stun_time -= delta
	if !is_on_floor():
		if coyote_left == -1:
			coyote_left = calculate_coyote_time()
		if coyote_left > 0:
			coyote_left -= delta
		velocity.y += get_gravity().y*delta
		if sliding:
			sliding = false
			playback.travel('idle')
		
	else:
		if coyote_left != -1:
			coyote_left = -1
		if Input.is_action_pressed("move down") and !sliding:
			sliding = true
			playback.travel('crouch')
		if Input.is_action_just_released("move down"):
			sliding = false
			playback.travel('idle')
	
	
	
	#sword rotation
	var vector = Input.get_vector("move left","move right",'move up','move down')
	$SlashHitbox.scale = lerp($SlashHitbox.scale,Vector2.ONE * max(1,velocity.length()*hitbox_growth_multiplier),delta*5)
	
	if vector.length() > control_dead_zone and !slashing:
		aim = vector
		$SlashHitbox.rotation = vector.angle()
	
	if Input.is_action_just_pressed("attack") and !slashing:
		attack()
	test_correction(delta)
	
	
	#Sprites
	$Sprites/Eye.position = lerp($Sprites/Eye.position,aim*12,delta*7)
	if aim.x != 0:
		$Sprites/Body.scale.x = sign(aim.x)*3
	$Tail.add_point(global_position+velocity*delta+Vector2(0,30))
	$Tail/TailOutline.add_point(global_position+velocity*delta+Vector2(0,30))
	if $Tail.get_point_count() > tail_length:
		$Tail.remove_point(0)
		$Tail/TailOutline.remove_point(0)
	
	move_and_slide()


func bonk():
	if stun_time <= 0:
		await get_tree().physics_frame 
		print('BONK!')
		stun_time = bonk_stun_time
		velocity = -velocity*bonk_speed_multiplier


func test_correction(delta):
	delta *= 2
	if velocity.y < 0:
		if test_move(global_transform,Vector2(0,velocity.y*delta)):
			for i in range(0.5,ceiling_correction_margin):
				for j in [1,-1]:
					if !test_move(global_transform.translated(Vector2(i*j,0)),Vector2(0,velocity.y*delta)):
						translate(Vector2(i*j,0))
						if sign(velocity.x) != j:
							velocity.x = 0
						return
	elif !is_on_floor():
		if test_move(global_transform,Vector2(velocity.x*delta,0)):
			for i in range(0.5,wall_correction_margin):
				i *= -1
				if !test_move(global_transform.translated(Vector2(0,i)),Vector2(velocity.x*delta,0)):
					translate(Vector2(0,i))
					velocity.y = 0
					return
			if abs(velocity.x) > base_speed:
				bonk()
func calculate_coyote_time() -> float:
	var coyote = base_coyote_time
	return coyote
	


func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed('jump'):
		var event_buffering_left : float = buffering_time
		while event_buffering_left > 0:
			if (coyote_left > 0 or coyote_left == -1):
				jump()
			event_buffering_left -= get_process_delta_time()
			await get_tree().process_frame


func attack():
	slash_duration = slash_base_duration
	$SlashHitbox/CollisionShape2D.debug_color = Color("ff00006b")
	slashing = true
	
	while slash_duration > 0 and slashing:
		slash_duration -= get_process_delta_time()
		if !$SlashHitbox.get_overlapping_areas().is_empty():
			launch(recoil_strength,-aim)
			for areas in $SlashHitbox.get_overlapping_areas():
				pass
			break
		await get_tree().process_frame
	
	$SlashHitbox/CollisionShape2D.debug_color = Color("0099b36b")
	slashing = false
	


func jump():
	jumping = true
	sliding = false
	velocity.y = -jump_force
	await get_tree().process_frame
	coyote_left = 0 
	while Input.is_action_pressed("jump") and velocity.y <= 0 and !is_on_floor():
		await get_tree().process_frame
	if jumping:
		velocity.y *= 0.5
	jumping = false
