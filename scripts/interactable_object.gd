class_name InteractableObject
extends Node3D

signal interacted

@export var prompt_message: String = "Press E to interact"

func on_focused() -> void:
	pass

func on_unfocused() -> void:
	pass

func interact() -> void:
	interacted.emit()
	_on_interact()

func _on_interact() -> void:
	pass
