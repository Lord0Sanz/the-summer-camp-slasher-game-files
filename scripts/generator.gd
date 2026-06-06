extends InteractableObject

@onready var game_manager: GameManager = get_node("/root/GameManager")
@onready var player_dialogue: Label = $"../../UI/MarginContainer/VBoxContainer/player_dialogue"
@onready var prompt: Label = $"../../UI/MarginContainer2/VBoxContainer/prompt"
@onready var ui: Control = $"../../UI"
@onready var generator_audio: AudioStreamPlayer3D = $"../../generator"

func _on_interacted() -> void:
	# Hide prompt
	prompt.visible = false
	prompt.text = ""
	
	# Check if notice has been seen
	if not game_manager.notice_seen:
		player_dialogue.show()
		player_dialogue.text = "The generator seems a bit rusty."
		
		await get_tree().create_timer(2.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
	
	elif not game_manager.gasoline_collected:
		player_dialogue.show()
		player_dialogue.text = "I should fetch gasoline before the night,\nelse I might be lost in the dark."
		
		await get_tree().create_timer(3.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
	
	else:
		player_dialogue.show()
		player_dialogue.text = "This gasoline should be enough..."
		generator_audio.play()
		await get_tree().create_timer(2.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
		
		# Set generator enabled
		game_manager.generator_enabled = true
		
		# Call night transition
		ui.transition_to_night()
		
		queue_free()
