extends Control
class_name IntroScreen

const LOADING_SCENE: String = "res://LoadingScreen.tscn"

@onready var splash_image: TextureRect = $SplashImage
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var continue_hint: Label = $ContinueHint

var _transitioning: bool = false

func _enter_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	fade_overlay.color.a = 1.0

	# Fade in from black
	var entrance: Tween = create_tween()
	entrance.set_trans(Tween.TRANS_SINE)
	entrance.set_ease(Tween.EASE_IN_OUT)
	entrance.tween_property(fade_overlay, "color:a", 0.0, 1.0)

	# Gentle breathing scale pulse on the logo
	if splash_image != null:
		splash_image.pivot_offset = splash_image.size * 0.5
		var pulse: Tween = create_tween().set_loops()
		pulse.set_trans(Tween.TRANS_SINE)
		pulse.set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(splash_image, "scale", Vector2(1.03, 1.03), 2.2)
		pulse.tween_property(splash_image, "scale", Vector2(0.98, 0.98), 2.2)

	# Blinking hint
	if continue_hint != null:
		var blink: Tween = create_tween().set_loops()
		blink.set_trans(Tween.TRANS_SINE)
		blink.tween_property(continue_hint, "modulate:a", 0.35, 1.0)
		blink.tween_property(continue_hint, "modulate:a", 1.0, 1.0)

func _process(_delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_transition_to_loading()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_transition_to_loading()

func _transition_to_loading() -> void:
	if _transitioning:
		return
	_transitioning = true
	if fade_overlay != null:
		var transition: Tween = create_tween()
		transition.set_trans(Tween.TRANS_SINE)
		transition.set_ease(Tween.EASE_IN_OUT)
		transition.tween_property(fade_overlay, "color:a", 1.0, 0.7)
		transition.tween_callback(_open_loading)
	else:
		_open_loading()

func _open_loading() -> void:
	var error: Error = get_tree().change_scene_to_file(LOADING_SCENE)
	if error != OK:
		_transitioning = false
		push_error("Could not open the loading screen: %s" % error_string(error))
