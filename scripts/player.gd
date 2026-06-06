extends CharacterBody3D

const SPEED = 5.0
const SPRINT_SPEED = 9.0
const MOUSE_SENSITIVITY = 0.002
const MAX_HEALTH = 100.0
const MIN_FOV = 20.0
const MAX_FOV = 75.0
const ZOOM_SPEED = 5.0

@onready var camera_3d: Camera3D = $Camera3D
@onready var pause_menu: ColorRect = $"../UI/PauseMenu"
@onready var injured_overlay: TextureRect = $"../UI/GameOver/injured_overlay"
@onready var captured: TextureRect = $"../UI/GameOver/captured"
@onready var game_over: Control = $"../UI/GameOver"

# sfx
@onready var footstep: AudioStreamPlayer3D = $footstep
@onready var hurt: AudioStreamPlayer3D = $hurt
@onready var game_over_voice: AudioStreamPlayer3D = $game_over_voice

var mouse_captured: bool = false
var is_paused: bool = false
var current_health: float = MAX_HEALTH
var footstep_timer: float = 0.0
var footstep_interval: float = 0.4
var target_fov: float = 75.0

func _ready() -> void:
	capture_mouse()
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Ensure audio players also process when paused
	if game_over_voice:
		game_over_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	if hurt:
		hurt.process_mode = Node.PROCESS_MODE_ALWAYS
	if footstep:
		footstep.process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Set initial FOV
	if camera_3d:
		camera_3d.fov = MAX_FOV
		target_fov = MAX_FOV
	
	_update_injured_overlay()

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		if is_paused:
			resume_game()
		else:
			pause_game()
	
	if event is InputEventMouseMotion and mouse_captured and not is_paused:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_3d.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera_3d.rotation.x = clamp(camera_3d.rotation.x, -1.57, 1.57)
	
	# Handle zoom with mouse scroll wheel
	if event is InputEventMouseButton and mouse_captured and not is_paused:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_fov -= ZOOM_SPEED
			target_fov = clamp(target_fov, MIN_FOV, MAX_FOV)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_fov += ZOOM_SPEED
			target_fov = clamp(target_fov, MIN_FOV, MAX_FOV)

func _process(delta: float) -> void:
	# Smoothly interpolate FOV
	if camera_3d and not is_paused:
		camera_3d.fov = lerp(camera_3d.fov, target_fov, 0.2)

func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mouse_captured = true

func release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mouse_captured = false

func pause_game() -> void:
	is_paused = true
	release_mouse()
	get_tree().paused = true
	pause_menu.show()

func resume_game() -> void:
	is_paused = false
	capture_mouse()
	get_tree().paused = false
	pause_menu.hide()

func take_damage(amount: float) -> void:
	current_health -= amount
	current_health = clamp(current_health, 0, MAX_HEALTH)
	_update_injured_overlay()
	
	if current_health <= 0:
		_die()
	else:
		# Play hurt sound only if not dead
		if hurt:
			hurt.play()

func _update_injured_overlay() -> void:
	if injured_overlay:
		var health_percent = current_health / MAX_HEALTH
		var alpha = 1.0 - health_percent
		injured_overlay.modulate.a = alpha

func _die() -> void:
	# Play game over voice (will play even when paused due to process_mode)
	if game_over_voice:
		game_over_voice.play()
	
	# Find UI and call game over
	var ui = get_node("../UI")
	if ui and ui.has_method("show_game_over"):
		ui.show_game_over()
	
	# Disable player
	set_process(false)
	set_physics_process(false)

func heal(amount: float) -> void:
	current_health += amount
	current_health = clamp(current_health, 0, MAX_HEALTH)
	_update_injured_overlay()

func _physics_process(delta: float) -> void:
	if is_paused or current_health <= 0:
		return
	
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		var current_speed = SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		
		# Play footstep sounds when moving
		footstep_timer += delta
		if footstep_timer >= footstep_interval:
			footstep_timer = 0.0
			if footstep and not footstep.playing:
				footstep.play()
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
		footstep_timer = 0.0
	
	move_and_slide()

func get_health() -> float:
	return current_health

func get_health_percent() -> float:
	return current_health / MAX_HEALTH
