extends Node3D

@onready var animation_player: AnimationPlayer = $vhs_case/AnimationPlayer
@onready var blood: TextureRect = $UI/blood
@onready var click_ui: AudioStreamPlayer = $ClickUi
@onready var splash_sound: AudioStreamPlayer = $SplashSound

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	animation_player.play("spin")
	
	# Initialize blood position off-screen
	blood.position.y = -720

func _on_play_pressed() -> void:
	click_ui.play()
	splash_sound.play()
	await move_blood_to_zero()
	get_tree().change_scene_to_file("res://scenes/main_world.tscn")

func _on_exit_pressed() -> void:
	click_ui.play()
	splash_sound.play()
	await move_blood_to_zero()
	get_tree().quit()

func move_blood_to_zero() -> void:
	var tween = create_tween()
	tween.tween_property(blood, "position:y", 0, 3.0)
	await tween.finished
