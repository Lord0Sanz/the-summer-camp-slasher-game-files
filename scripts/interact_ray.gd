extends RayCast3D

@onready var prompt: Label = $"../../../UI/MarginContainer2/VBoxContainer/prompt"

var current_target: InteractableObject = null

func _ready() -> void:
	enabled = true
	prompt.visible = false

func _process(delta: float) -> void:
	force_raycast_update()
	
	if is_colliding():
		var collider = get_collider()
		
		if collider is InteractableObject:
			if current_target != collider:
				_focus_new_target(collider)
		else:
			_clear_focus()
	else:
		_clear_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and current_target != null:
		current_target.interact()

func _focus_new_target(target: InteractableObject) -> void:
	if current_target:
		current_target.on_unfocused()
	
	current_target = target
	current_target.on_focused()
	
	prompt.text = current_target.prompt_message
	prompt.visible = true

func _clear_focus() -> void:
	if current_target:
		current_target.on_unfocused()
		current_target = null
	
	prompt.visible = false
