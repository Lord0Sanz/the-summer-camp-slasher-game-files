extends InteractableObject

@export var note_id: int = 0  # 0 to 6

@onready var game_manager: GameManager = get_node("/root/GameManager")
@onready var player_dialogue: Label = $"../../UI/MarginContainer/VBoxContainer/player_dialogue"
@onready var prompt: Label = $"../../UI/MarginContainer2/VBoxContainer/prompt"
@onready var objective: Label = $"../../UI/objective"
@onready var pickup_item: AudioStreamPlayer = $"../../PickupItem"

func _on_interacted() -> void:
	# Hide prompt
	prompt.visible = false
	prompt.text = ""
	
	# Unlock the note
	game_manager.unlock_note(note_id)
	pickup_item.play()
	
	# Update task if this is note 0 (the signboard/notice)
	if note_id == 0:
		game_manager.notice_seen = true
		objective.text = "Task\nCollect the gasoline\nfrom the tool shed"
	
	# Show dialogue with note preview
	player_dialogue.show()
	player_dialogue.text = "Note discovered!\nPress 'Q' to read your collection."
	
	# Wait 3 seconds
	await get_tree().create_timer(1.5).timeout
	
	# Clear and hide dialogue
	player_dialogue.text = ""
	player_dialogue.hide()
	
	queue_free()
