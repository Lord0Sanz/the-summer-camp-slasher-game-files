extends InteractableObject

@onready var game_manager: GameManager = get_node("/root/GameManager")
@onready var player_dialogue: Label = $"../../UI/MarginContainer/VBoxContainer/player_dialogue"
@onready var prompt: Label = $"../../UI/MarginContainer2/VBoxContainer/prompt"
@onready var objective: Label = $"../../UI/objective"
@onready var ui: Control = $"../../UI"

func _on_interacted() -> void:
	# Hide prompt
	prompt.visible = false
	prompt.text = ""
	
	# Check if player has hammer
	if game_manager.hammer_collected:
		# Tell UI to handle ending
		ui._on_lock_ending()
		queue_free()
	
	elif game_manager.lock_interacted:
		player_dialogue.show()
		player_dialogue.text = "I still need something to break this lock.\nThe hammer from the tool shed might work."
		
		await get_tree().create_timer(3.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
	
	else:
		game_manager.lock_interacted = true
		
		# Awaken the slasher through UI
		if ui and ui.has_method("_wake_slasher"):
			ui._wake_slasher()
		
		player_dialogue.show()
		player_dialogue.text = "Oh no! Someone wants to kill me!\nI need to escape out of here!\nThis lock is too strong... I need something to break it."
		
		await get_tree().create_timer(4.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
		
		objective.text = "Task \nFind the hammer in the tool shed\nto break the lock"
