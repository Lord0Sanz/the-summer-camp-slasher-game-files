extends Control

@onready var fps_counter: Label = $fps_counter
@onready var world_environment: WorldEnvironment = $"../WorldEnvironment"
@onready var pause_menu: ColorRect = $PauseMenu
@onready var player: CharacterBody3D = $"../Player"
@onready var start_red: ColorRect = $start_transition
@onready var start_transition_animation_player: AnimationPlayer = $start_transition/AnimationPlayer
@onready var context: ColorRect = $Context
@onready var context_label: Label = $Context/MarginContainer/VBoxContainer/context_label
@onready var context_animation_player: AnimationPlayer = $Context/AnimationPlayer

# UI elements
@onready var objective: Label = $objective
@onready var player_dialogue: Label = $MarginContainer/VBoxContainer/player_dialogue

# Notes manager
@onready var notes_main: ColorRect = $Notes
@onready var note_0: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_0
@onready var note_1: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_1
@onready var note_2: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_2
@onready var note_3: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_3
@onready var note_4: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_4
@onready var note_5: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_5
@onready var note_6: TextureRect = $Notes/MarginContainer/VBoxContainer/HBoxContainer/note_6
@onready var note_explanation: Label = $Notes/MarginContainer/VBoxContainer/HBoxContainer/NoteExplanation

@onready var light: Node3D = $"../light"
@onready var slasher_anim: AnimationPlayer = $"../ending/slasher_anim/AnimationPlayer"
@onready var ending_anim: AnimationPlayer = $"../ending/ending_anim"
@onready var ending_cam: Camera3D = $"../ending/ending_cam"

const SUNSET = preload("uid://wcqi0iqtm24b")
const NIGHT = preload("uid://yn7tl627c6t3")

#gate animation
@onready var gate_anim: AnimationPlayer = $"../Items/gate_doors/AnimationPlayer"

#game over retry
@onready var captured: TextureRect = $GameOver/captured
@onready var injured_overlay: TextureRect = $GameOver/injured_overlay

#slasher
@onready var slasher: CharacterBody3D = $"../Slasher"

#sfx
@onready var camp_evening_ambience: AudioStreamPlayer = $"../Camp_evening_ambience"
@onready var camp_night_ambience: AudioStreamPlayer = $"../Camp_night_ambience"
@onready var click_ui: AudioStreamPlayer = $"../ClickUi"

@onready var volume_control: HSlider = $PauseMenu/MarginContainer/VBoxContainer/volume
@onready var fps_button: Button = $PauseMenu/MarginContainer/VBoxContainer/fps

var game_manager: GameManager
var intro_active: bool = true
var notes_open: bool = false
var current_note_index: int = 0
var unlocked_notes_list: Array = []
var waiting_for_input: bool = false
var is_game_over: bool = false
var fps_visible: bool = false

# Slasher spawn positions
var slasher_sleep_position: Vector3 = Vector3(230, 0, 163)
var slasher_wake_position: Vector3 = Vector3(220, 0, 166)

# Note contents
var note_contents = {
	0: "SUMMER CAMP PROPERTY SALE\nPurchased by:\nNEWMAN GROUPS LTD.\nDate: June 2, 1974\n\nAttached note:\nWelcome back, Sam.\nThe camp hasn't had power in years.\nThere's a backup gasoline\ncan near the tool shed.\nFill the DGC generator and\nturn the lights on.\nIt wouldn't be right to spend our\nlast evening together in the dark.\nYours Truly",
	
	1: "June 9, 1964\nAlice sat with me during lunch today.\nShe might be the only person here\nwho doesn't think I'm weird.\n\nJune 11, 1964\nJack dumped my camera into the trash.\nEveryone laughed.\nEven Sam.",
	
	2: "June 15, 1964\nRyan keeps saying nobody would\nnotice if I disappeared.\nMaybe he's right.\n\nJune 18, 1964\nThey're meeting by the camp 3 tonight.\nI don't think they want me there.\nI don't think I want to be here anymore.",
	
	3: "Ten years ago they\ncalled it a tragedy.\nFunny.\nNobody used that word when\nthey laughed at my son.\nI kept this place exactly as\nthey left it.\nWaiting.\nThe hammer will help you leave later.\nIf you survive long enough.\n— J.N.",
	
	4: "Alice was first.\nShe never stopped feeling guilty.\nShe cried when she realized\nwhy I invited her here.\nShe died asking me to forgive her.\nI couldn't.\n— J.N.",
	
	5: "Jack.\nRyan.\nEmma.\nOlivia.\nDaniel.\nThey all came back eventually.\nSome for money.\nSome for answers.\nSome because they thought\nthe letter was real.\nNone of them left.\n— J.N.",
	
	6: "I spent ten years\npreparing this place.\nTen years reading old reports.\nTen years listening to lies.\nTim was forgotten.\nYou all moved on.\nCareers.\nFamilies.\nHappy little lives.\nMy son stayed eighteen forever.\nTonight the story ends.\n— Joseph Newman"
}

func _ready() -> void:
	# Get game manager
	game_manager = get_node("/root/GameManager")
	
	# Connect signal
	game_manager.notes_updated.connect(_update_notes_display)
	
	objective.text = "Task "
	start_red.show()
	start_transition_animation_player.play("transition")
	
	# Hide FPS counter initially
	fps_counter.visible = false
	fps_visible = false
	
	# Setup volume slider
	if volume_control:
		volume_control.value = 55
		_update_volume(55)
		volume_control.value_changed.connect(_on_volume_changed)
	
	# Start evening ambience
	if camp_evening_ambience:
		camp_evening_ambience.play()
	
	# Hide light at start
	if light:
		light.visible = false
	
	# Hide dialogue and notes at start
	player_dialogue.hide()
	notes_main.hide()
	
	# Hide all note icons initially
	_hide_all_notes()
	
	# Set initial note explanation
	note_explanation.text = "No notes discovered yet..."
	
	# Setup captured position off-screen
	if captured:
		captured.position.y = -720
		captured.visible = false
	
	# Reset slasher to sleep position at start
	_reset_slasher_to_sleep()
	
	# Pause player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.hide()
	
	# Wait 2 seconds then show prologue
	await get_tree().create_timer(2.0).timeout
	_show_prologue()

func _update_volume(value: float) -> void:
	var volume_db = linear_to_db(value / 100.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), volume_db)

func _on_volume_changed(value: float) -> void:
	_update_volume(value)

func _play_click() -> void:
	if click_ui:
		click_ui.play()

func _reset_slasher_to_sleep() -> void:
	if slasher:
		slasher.global_position = slasher_sleep_position
		slasher.is_chasing = false
		slasher.is_sprinting = false
		slasher.is_panting = false
		slasher.is_attacking = false
		slasher.can_attack = true
		slasher.is_awake = false
		slasher.set_physics_process(false)
		if slasher.navigation_agent_3d:
			slasher.navigation_agent_3d.set_process(false)
		if slasher.detection_range:
			slasher.detection_range.monitoring = false
		slasher.idle_2_walk_val = 0.0
		slasher.walk_2_sprint_val = 0.0
		slasher.sprint_2_panting_val = 0.0
		slasher.update_tree()
		slasher.velocity = Vector3.ZERO
		slasher.visible = true

func _wake_slasher() -> void:
	if slasher and not slasher.is_awake:
		slasher.global_position = slasher_wake_position
		slasher.set_physics_process(true)
		if slasher.navigation_agent_3d:
			slasher.navigation_agent_3d.set_process(true)
		if slasher.detection_range:
			slasher.detection_range.monitoring = true
		slasher.is_awake = true
		slasher.visible = true
		slasher._go_to_next_waypoint()

func _hide_all_notes() -> void:
	note_0.hide()
	note_1.hide()
	note_2.hide()
	note_3.hide()
	note_4.hide()
	note_5.hide()
	note_6.hide()

func _update_unlocked_notes_list() -> void:
	unlocked_notes_list.clear()
	for i in range(7):
		match i:
			0:
				if game_manager.note_page_1_unlocked:
					unlocked_notes_list.append(i)
			1:
				if game_manager.note_page_2_unlocked:
					unlocked_notes_list.append(i)
			2:
				if game_manager.note_page_3_unlocked:
					unlocked_notes_list.append(i)
			3:
				if game_manager.note_page_4_unlocked:
					unlocked_notes_list.append(i)
			4:
				if game_manager.note_page_5_unlocked:
					unlocked_notes_list.append(i)
			5:
				if game_manager.note_page_6_unlocked:
					unlocked_notes_list.append(i)
			6:
				if game_manager.note_page_7_unlocked:
					unlocked_notes_list.append(i)

func _update_notes_display() -> void:
	_update_unlocked_notes_list()
	
	note_0.hide()
	note_1.hide()
	note_2.hide()
	note_3.hide()
	note_4.hide()
	note_5.hide()
	note_6.hide()
	
	if unlocked_notes_list.size() > 0:
		var current_id = unlocked_notes_list[current_note_index]
		match current_id:
			0:
				note_0.show()
			1:
				note_1.show()
			2:
				note_2.show()
			3:
				note_3.show()
			4:
				note_4.show()
			5:
				note_5.show()
			6:
				note_6.show()
		
		note_explanation.text = note_contents[current_id]
	
	if notes_open:
		_update_note_explanation()

func _update_note_explanation() -> void:
	_update_unlocked_notes_list()
	
	if unlocked_notes_list.size() > 0:
		if current_note_index >= unlocked_notes_list.size():
			current_note_index = 0
		var note_id = unlocked_notes_list[current_note_index]
		note_explanation.text = note_contents[note_id]
		
		_hide_all_notes()
		match note_id:
			0:
				note_0.show()
			1:
				note_1.show()
			2:
				note_2.show()
			3:
				note_3.show()
			4:
				note_4.show()
			5:
				note_5.show()
			6:
				note_6.show()
	else:
		note_explanation.text = "No notes discovered yet..."

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and intro_active:
		_close_prologue()
	
	if event.is_action_pressed("ui_accept") and waiting_for_input:
		_finish_night_transition()
	
	if event.is_action_pressed("notes"):
		_toggle_notes()

func _toggle_notes() -> void:
	if notes_open:
		notes_main.hide()
		notes_open = false
		current_note_index = 0
		_capture_mouse()
	else:
		_update_notes_display()
		notes_main.show()
		notes_open = true
		_update_note_explanation()
		_free_mouse()

func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _free_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _show_prologue() -> void:
	var intro_text = "The characters depicted in this story are fictional\nand the game is inspired by classic slasher story...\n\nInspired by true events...\n\nYou are Sam, a freelance photographer.\n\nYou receive a letter from your friend Alice,\n\nwhom you haven't seen in 10 years since\n\nthe graduation party at summer camp.\n\nYou still don't talk about what happened there.\n\nYou decide to go to camp to meet your friend.\n\nYou book a motel nearby and arrive a day early.\n\nYou decide to surprise your friend Alice at the camp...\n\nPRESS 'SPACE' TO BEGIN"
	
	context_label.text = intro_text
	context.show()

func _close_prologue() -> void:
	intro_active = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.show()
	context_animation_player.play("context_animation")
	await context_animation_player.animation_finished
	context.hide()
	
	await get_tree().create_timer(1.0).timeout
	_show_dialogue_no_pause("Ahh... the summer evening brings back those days...\n")

func _show_dialogue_no_pause(text: String) -> void:
	player_dialogue.show()
	player_dialogue.text = text
	await get_tree().create_timer(3.0).timeout
	player_dialogue.text = ""
	player_dialogue.hide()
	objective.text = "Task \nCheck the SignBoard"

func transition_to_night() -> void:
	# Stop evening ambience and start night ambience
	if camp_evening_ambience:
		camp_evening_ambience.stop()
	if camp_night_ambience:
		camp_night_ambience.play()
	
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.hide()
	
	if gate_anim:
		gate_anim.play("gate_locked")
	
	context_label.text = "Sam refilled the generator and started the lights.\nThe sun went down and it was already 9.\nIt was time for Sam to head back to the motel...\nThe camp was giving an eerie vibe with all those weird notes.\n\nPRESS 'SPACE' TO CONTINUE"
	
	context.show()
	context_animation_player.play("context_animation_2")
	await context_animation_player.animation_finished
	
	var current_sky_material = PanoramaSkyMaterial.new()
	current_sky_material.panorama = NIGHT
	var sky = Sky.new()
	sky.sky_material = current_sky_material
	world_environment.environment.sky = sky
	
	if light:
		light.visible = true
	
	waiting_for_input = true

func _finish_night_transition() -> void:
	waiting_for_input = false
	context_animation_player.play("context_animation")
	await context_animation_player.animation_finished
	context.hide()
	objective.text = "Task \nFind a way out of the camp"
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.show()
	game_manager.is_night_mode = true
	game_manager.gate_unlocked = false

func _process(delta: float) -> void:
	if fps_visible:
		var current_fps = Engine.get_frames_per_second()
		fps_counter.text = "FPS: " + str(current_fps)
		
		if current_fps >= 60:
			fps_counter.add_theme_color_override("font_color", Color.GREEN)
		elif current_fps >= 30:
			fps_counter.add_theme_color_override("font_color", Color.YELLOW)
		else:
			fps_counter.add_theme_color_override("font_color", Color.RED)

func show_game_over() -> void:
	if is_game_over:
		return
	
	is_game_over = true
	captured.visible = true
	
	var tween = create_tween()
	tween.tween_property(captured, "position:y", 0, 0.8)
	await tween.finished
	
	_free_mouse()
	get_tree().paused = true

func _on_retry_pressed() -> void:
	_play_click()
	
	if player and player.has_method("take_damage"):
		player.current_health = 100.0
		player._update_injured_overlay()
	
	player.global_position = Vector3(21, 0, 25)
	player.show()
	player.set_process(true)
	player.set_physics_process(true)
	
	if slasher:
		slasher.global_position = slasher_wake_position
		slasher.is_chasing = false
		slasher.is_sprinting = false
		slasher.is_panting = false
		slasher.is_attacking = false
		slasher.can_attack = true
		
		if not slasher.is_awake:
			slasher.is_awake = true
			slasher.set_physics_process(true)
			if slasher.navigation_agent_3d:
				slasher.navigation_agent_3d.set_process(true)
			if slasher.detection_range:
				slasher.detection_range.monitoring = true
		
		slasher.set_process(true)
		slasher.set_physics_process(true)
		slasher.velocity = Vector3.ZERO
		slasher.visible = true
		slasher._go_to_next_waypoint()
	
	game_manager.lock_interacted = false
	objective.text = "Task \nFind a way out of the camp"
	
	if injured_overlay:
		injured_overlay.modulate.a = 0
	
	captured.visible = false
	captured.position.y = -720
	
	get_tree().paused = false
	_capture_mouse()
	is_game_over = false

func _on_resume_pressed() -> void:
	_play_click()
	pause_menu.hide()
	player.resume_game()

func _on_restart_pressed() -> void:
	_play_click()
	player.resume_game()
	get_tree().reload_current_scene()

func _on_mainmenu_pressed() -> void:
	_play_click()
	player.resume_game()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_prev_note_pressed() -> void:
	_play_click()
	_update_unlocked_notes_list()
	
	if unlocked_notes_list.size() > 0:
		current_note_index = (current_note_index - 1 + unlocked_notes_list.size()) % unlocked_notes_list.size()
		var note_id = unlocked_notes_list[current_note_index]
		note_explanation.text = note_contents[note_id]
		
		_hide_all_notes()
		match note_id:
			0:
				note_0.show()
			1:
				note_1.show()
			2:
				note_2.show()
			3:
				note_3.show()
			4:
				note_4.show()
			5:
				note_5.show()
			6:
				note_6.show()

func _on_next_note_pressed() -> void:
	_play_click()
	_update_unlocked_notes_list()
	
	if unlocked_notes_list.size() > 0:
		current_note_index = (current_note_index + 1) % unlocked_notes_list.size()
		var note_id = unlocked_notes_list[current_note_index]
		note_explanation.text = note_contents[note_id]
		
		_hide_all_notes()
		match note_id:
			0:
				note_0.show()
			1:
				note_1.show()
			2:
				note_2.show()
			3:
				note_3.show()
			4:
				note_4.show()
			5:
				note_5.show()
			6:
				note_6.show()

func _on_lock_ending() -> void:
	if slasher:
		slasher.set_process(false)
		slasher.set_physics_process(false)
		if slasher.detection_range:
			slasher.detection_range.monitoring = false
		slasher.visible = false
	
	game_manager.completed = true
	player_dialogue.hide()
	objective.text = ""
	player.set_process(false)
	player.set_physics_process(false)
	player.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if ending_cam:
		ending_cam.current = true
	if ending_anim:
		ending_anim.play("ending")
	
	await get_tree().create_timer(1.5).timeout
	
	if slasher_anim:
		slasher_anim.play("attack")
	
	await get_tree().create_timer(3.0).timeout
	await get_tree().create_timer(12.0).timeout
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _on_fps_pressed() -> void:
	_play_click()
	fps_visible = !fps_visible
	fps_counter.visible = fps_visible
