extends InteractableObject

@onready var game_manager: GameManager = get_node("/root/GameManager")
@onready var player_dialogue: Label = $"../../UI/MarginContainer/VBoxContainer/player_dialogue"
@onready var prompt: Label = $"../../UI/MarginContainer2/VBoxContainer/prompt"
@onready var objective: Label = $"../../UI/objective"
@onready var pickup_item: AudioStreamPlayer = $"../../PickupItem"

func _on_interacted() -> void:
	# Hide prompt
	prompt.visible = false
	prompt.text = ""
	
	# Check if player has interacted with lock first
	if game_manager.lock_interacted:
		# Can pick up hammer
		game_manager.hammer_collected = true
		pickup_item.play()
		player_dialogue.show()
		player_dialogue.text = "Got the hammer!\nThis should break that lock."
		
		await get_tree().create_timer(3.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
		
		# Update task to go back to gate
		objective.text = "Task \nGo back to the gate\nand break the lock"
		
		queue_free()
	
	else:
		# Haven't tried the lock yet
		player_dialogue.show()
		player_dialogue.text = "A hammer... but I have no use for this right now."
		
		await get_tree().create_timer(2.0).timeout
		
		player_dialogue.text = ""
		player_dialogue.hide()
