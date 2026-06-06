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
	
	# Check if notice has been seen
	if game_manager.notice_seen:
		# Collect gasoline
		game_manager.gasoline_collected = true
		pickup_item.play()
		# Show dialogue
		player_dialogue.show()
		player_dialogue.text = "Got the gasoline!\nThis should power the generator."
		
		# Wait 3 seconds
		await get_tree().create_timer(3.0).timeout
		
		# Clear and hide dialogue
		player_dialogue.text = ""
		player_dialogue.hide()
		
		# Update task
		objective.text = "Task\nFill the generator"
		
		# Remove the canister
		queue_free()
	else:
		# Notice not seen yet
		player_dialogue.show()
		player_dialogue.text = "I have no use for this gasoline canister right now."
		
		# Wait 2 seconds
		await get_tree().create_timer(2.0).timeout
		
		# Clear and hide dialogue
		player_dialogue.text = ""
		player_dialogue.hide()
