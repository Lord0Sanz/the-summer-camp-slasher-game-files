extends Node

# Signal MUST be declared at the top
signal notes_updated

# Main progression bools
var notice_seen: bool = false
var gasoline_collected: bool = false
var generator_enabled: bool = false
var gate_unlocked: bool = false
var hammer_collected: bool = false
var lock_interacted: bool = false  # New variable to track if player tried the lock first
var completed: bool = false

# Note lore bools (7 notes)
var note_page_1_unlocked: bool = false
var note_page_2_unlocked: bool = false
var note_page_3_unlocked: bool = false
var note_page_4_unlocked: bool = false
var note_page_5_unlocked: bool = false
var note_page_6_unlocked: bool = false
var note_page_7_unlocked: bool = false

# Game state
var is_game_over: bool = false
var is_night_mode: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func unlock_note(note_id: int) -> void:
	match note_id:
		0:
			note_page_1_unlocked = true
		1:
			note_page_2_unlocked = true
		2:
			note_page_3_unlocked = true
		3:
			note_page_4_unlocked = true
		4:
			note_page_5_unlocked = true
		5:
			note_page_6_unlocked = true
		6:
			note_page_7_unlocked = true
	
	notes_updated.emit()

func reset_game() -> void:
	notice_seen = false
	gasoline_collected = false
	generator_enabled = false
	gate_unlocked = false
	hammer_collected = false
	lock_interacted = false
	completed = false
	
	note_page_1_unlocked = false
	note_page_2_unlocked = false
	note_page_3_unlocked = false
	note_page_4_unlocked = false
	note_page_5_unlocked = false
	note_page_6_unlocked = false
	note_page_7_unlocked = false
	
	is_game_over = false
	is_night_mode = false
	
	notes_updated.emit()
