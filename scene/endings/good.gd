extends Control

signal reveal_finished

@export var box: WinBox
@export var prize: WinPrize
@export var confetti: ConfettiBurst
@export var reveal_delay: float = 1.0

var _prize_done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if box == null:
		push_error("Good Ending: Box not assigned.")
		return

	if prize != null:
		box.lid_opened.connect(prize.reveal)
		prize.reveal_finished.connect(func(): _prize_done = true)
	else:
		push_warning("Good Ending: Prize not assigned, playing box only.")

	if confetti != null:
		box.lid_opened.connect(func(): confetti.burst())

	await get_tree().create_timer(reveal_delay).timeout

	await box.open_box()

	if prize != null and not _prize_done:
		await prize.reveal_finished

	reveal_finished.emit()
