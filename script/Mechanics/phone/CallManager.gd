class_name CallManager
extends PanelContainer

signal incoming_call(call_data: CallData)

@export_category("Call Data")
@export var call_pool: Array[CallData] = []

@export_category("Timers")
@export var minimum_call_delay: float = 10.0
@export var maximum_call_delay: float = 30.0
@onready var timer: Timer = get_node_or_null("RandomCallTime") as Timer

@onready var off_screen: ColorRect = get_node_or_null("OffScreen") as ColorRect
@onready var phone_display: TextureRect = get_node_or_null("PhoneCall") as TextureRect
@onready var call_audio_player: AudioStreamPlayer2D = get_node_or_null("CallAudio") as AudioStreamPlayer2D

var current_call: CallData

func _ready() -> void:
    if timer == null or off_screen == null or phone_display == null or call_audio_player == null:
        push_error("CallManager requires RandomCallTime, OffScreen, PhoneCall, and CallAudio child nodes.")
        return
    
    timer.one_shot = true
    timer.wait_time = _get_random_call_time()
    timer.start()

func _get_random_call_time() -> float:
    return randf_range(minimum_call_delay, maximum_call_delay)

func _end_call() -> void:
    call_audio_player.stop()
    current_call = null
    off_screen.visible = true
    timer.wait_time = _get_random_call_time()
    timer.start()

func _start_call(call_data: CallData) -> void:
    if call_data.caller_imgae_active != null:
        phone_display.texture = call_data.caller_imgae_active
    else:
        phone_display.texture = call_data.caller_image

    if call_data.call_audio != null:
        call_audio_player.stream = call_data.call_audio
        call_audio_player.play()
    else:
        push_error("CallData has no call_audio assigned.")

# Signals -------------------------------
func _on_random_call_time_timeout() -> void:
    if call_pool.is_empty():
        push_error("CallManager has no CallData in its call_pool.")
        return

    var random_index: int = randi() % call_pool.size()
    current_call = call_pool[random_index]
    if current_call.caller_image == null:
        push_error("CallData has no caller_image assigned.")
        current_call = null
        return
    
    phone_display.texture = current_call.caller_image
    off_screen.visible = false
    incoming_call.emit(current_call)

# Cancel Active call --------------------
func _on_cancel_active_pressed() -> void:
    _end_call()
# Cancel Incoming call ------------------
func _on_cancel_pressed() -> void:
    _end_call()

# Accept Incoming call ------------------
func _on_accept_pressed() -> void:
    print("Accepting call...")
    if current_call == null:
        push_error("Cannot accept a call when no call is incoming.")
        return

    _start_call(current_call)

