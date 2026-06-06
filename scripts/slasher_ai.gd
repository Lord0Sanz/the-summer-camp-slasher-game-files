extends CharacterBody3D

@onready var navigation_agent_3d: NavigationAgent3D = $NavigationAgent3D
@onready var anim_tree: AnimationTree = $AnimationTree
@onready var detection_range: Area3D = $detection_range

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 10.0
@export var patrol_wait_time: float = 2.0
@export var panting_time: float = 2.0
@export var attack_cooldown: float = 1.5
@export var attack_range: float = 5.0

#sounds
@onready var footstep: AudioStreamPlayer3D = $footstep
@onready var chase: AudioStreamPlayer3D = $chase
@onready var slash: AudioStreamPlayer3D = $slash
@onready var swing: AudioStreamPlayer3D = $swing

# Waypoints
var waypoints: Array = []
var current_waypoint_index: int = 0
var is_waiting: bool = false
var is_chasing: bool = false
var is_sprinting: bool = false
var is_panting: bool = false
var is_attacking: bool = false
var can_attack: bool = true
var last_known_position: Vector3
var previous_waypoint_index: int = 0
var footstep_timer: float = 0.0
var footstep_interval: float = 0.5

var player: CharacterBody3D
var is_awake: bool = false
var sleep_position: Vector3 = Vector3(230, 0, 163)
var wake_position: Vector3 = Vector3(220, 0, 166)

var idle_2_walk_val: float = 0.0
var walk_2_sprint_val: float = 0.0
var sprint_2_panting_val: float = 0.0

func update_tree():
	anim_tree["parameters/idle_2_walk/blend_amount"] = idle_2_walk_val
	anim_tree["parameters/walk_2_sprint/blend_amount"] = walk_2_sprint_val
	anim_tree["parameters/sprint_2_panting/blend_amount"] = sprint_2_panting_val

func _ready() -> void:
	_collect_waypoints()
	
	await get_tree().create_timer(1.0).timeout
	player = get_tree().get_first_node_in_group("player")
	
	# Start in sleep mode
	_go_to_sleep()
	
	await get_tree().physics_frame
	set_physics_process(true)

func _go_to_sleep() -> void:
	is_awake = false
	global_position = sleep_position
	
	# Disable navigation and detection
	set_physics_process(false)
	navigation_agent_3d.set_process(false)
	detection_range.monitoring = false
	
	# Stop all sounds
	_stop_all_sounds()
	
	# Set idle animation
	idle_2_walk_val = 0.0
	walk_2_sprint_val = 0.0
	sprint_2_panting_val = 0.0
	update_tree()
	
	velocity = Vector3.ZERO

func _wake_up() -> void:
	if is_awake:
		return
	
	is_awake = true
	
	# Teleport to wake position
	global_position = wake_position
	
	# Enable navigation and detection
	set_physics_process(true)
	navigation_agent_3d.set_process(true)
	detection_range.monitoring = true
	
	# Start patrolling
	_go_to_next_waypoint()

func _stop_all_sounds() -> void:
	if chase.playing:
		chase.stop()
	if footstep.playing:
		footstep.stop()

func _play_footstep() -> void:
	if footstep and not footstep.playing and is_awake and not is_panting:
		footstep.play()

func _collect_waypoints() -> void:
	for i in range(1, 21):
		var waypoint_path = "../waypoints/waypoints_" + str(i)
		var waypoint = get_node_or_null(waypoint_path)
		if waypoint:
			waypoints.append(waypoint)

func _go_to_next_waypoint() -> void:
	if not is_awake:
		return
	
	if waypoints.is_empty():
		return
	
	current_waypoint_index = (current_waypoint_index + 1) % waypoints.size()
	var target = waypoints[current_waypoint_index].global_position
	navigation_agent_3d.target_position = target

func _return_to_previous_waypoint() -> void:
	if not is_awake:
		return
	
	if waypoints.is_empty():
		return
	
	var target = waypoints[previous_waypoint_index].global_position
	navigation_agent_3d.target_position = target

func _physics_process(delta: float) -> void:
	if not is_awake:
		return
	
	if not player:
		return
	
	# Handle chase music
	if is_chasing and not chase.playing:
		chase.play()
	elif not is_chasing and chase.playing:
		chase.stop()
	
	# Handle footstep sounds
	if velocity.length() > 0.5 and not is_attacking and not is_panting:
		footstep_timer += delta
		if footstep_timer >= footstep_interval:
			footstep_timer = 0.0
			_play_footstep()
	else:
		footstep_timer = 0.0
	
	# Check for attack if chasing and player in range and not already attacking
	if is_chasing and can_attack and not is_attacking:
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= attack_range:
			_attack_player()
			return
	
	# If chasing player (only if not attacking)
	if is_chasing and not is_attacking:
		if player and detection_range and detection_range.has_overlapping_bodies():
			last_known_position = player.global_position
			navigation_agent_3d.target_position = player.global_position
		else:
			navigation_agent_3d.target_position = last_known_position
		
		if (detection_range and not detection_range.has_overlapping_bodies()) and global_position.distance_to(last_known_position) < 2.0:
			is_chasing = false
			is_sprinting = false
			_start_panting()
	
	# Get next path position
	var next_position = navigation_agent_3d.get_next_path_position()
	var direction = (next_position - global_position).normalized()
	
	# Check if target reached for patrol
	if not is_chasing and not is_waiting and not is_panting and not is_attacking:
		var distance_to_target = global_position.distance_to(navigation_agent_3d.target_position)
		if distance_to_target < 1.0:
			is_waiting = true
			velocity = Vector3.ZERO
			await get_tree().create_timer(patrol_wait_time).timeout
			is_waiting = false
			_go_to_next_waypoint()
	
	# Movement (only if not attacking)
	if not is_attacking:
		if direction.length() > 0.1 and not is_panting:
			var current_speed = sprint_speed if is_sprinting else walk_speed
			velocity = direction * current_speed
			look_at(global_position + direction, Vector3.UP)
		else:
			velocity = velocity.move_toward(Vector3.ZERO, walk_speed * 2)
	else:
		velocity = Vector3.ZERO
	
	# Update animation blend values
	if is_panting:
		idle_2_walk_val = 0.0
		walk_2_sprint_val = 0.0
		sprint_2_panting_val = 1.0
	elif is_attacking:
		pass
	elif is_chasing:
		idle_2_walk_val = 1.0
		walk_2_sprint_val = 1.0
		sprint_2_panting_val = 0.0
	elif velocity.length() > 0.5:
		idle_2_walk_val = 1.0
		walk_2_sprint_val = 0.0
		sprint_2_panting_val = 0.0
	else:
		idle_2_walk_val = 0.0
		walk_2_sprint_val = 0.0
		sprint_2_panting_val = 0.0
	
	update_tree()
	move_and_slide()

func _attack_player() -> void:
	can_attack = false
	is_attacking = true
	
	velocity = Vector3.ZERO
	
	# Play swing sound when attack starts
	if swing:
		swing.play()
	
	if anim_tree:
		anim_tree.set("parameters/attack_player/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	
	# Wait 0.8 seconds before dealing damage (sync with attack animation impact)
	await get_tree().create_timer(0.8).timeout
	
	# Check if player is still in range before dealing damage
	if player and is_chasing:
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= attack_range:
			# Deal damage to player - play slash sound
			if slash:
				slash.play()
			if player.has_method("take_damage"):
				player.take_damage(25.0)
	
	# Wait for remaining attack animation to finish
	await get_tree().create_timer(0.2).timeout
	
	# Resume movement
	is_attacking = false
	
	# Wait for cooldown
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true

func _start_panting() -> void:
	is_panting = true
	velocity = Vector3.ZERO
	
	# Stop chase music and footstep when panting
	if chase.playing:
		chase.stop()
	if footstep.playing:
		footstep.stop()
	
	await get_tree().create_timer(panting_time).timeout
	
	is_panting = false
	_return_to_previous_waypoint()

func _on_detection_range_body_entered(body: Node3D) -> void:
	if not is_awake:
		return
	if body == player:
		is_chasing = true
		is_sprinting = true
		is_panting = false
		can_attack = true
		is_attacking = false
		last_known_position = player.global_position
		previous_waypoint_index = current_waypoint_index

func _on_detection_range_body_exited(body: Node3D) -> void:
	if not is_awake:
		return
	if body == player:
		last_known_position = player.global_position

func _on_navigation_agent_3d_target_reached() -> void:
	if not is_awake:
		return
	if is_chasing and detection_range and not detection_range.has_overlapping_bodies():
		is_chasing = false
		is_sprinting = false
		_start_panting()
