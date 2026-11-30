extends Control
class_name LoadingScreen

@onready var progress_bar: ProgressBar = $CenterPanel/ProgressBar
@onready var progress_label: Label = $CenterPanel/ProgressLabel
@onready var fade_overlay: ColorRect = $FadeOverlay

func _enter_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	progress_bar.value = 0.0
	progress_label.text = "Loading maze... 0%"
	fade_overlay.color.a = 1.0
	var entrance_tween: Tween = create_tween()
	entrance_tween.set_trans(Tween.TRANS_SINE)
	entrance_tween.set_ease(Tween.EASE_IN_OUT)
	entrance_tween.tween_property(fade_overlay, "color:a", 0.0, 0.7)
	var progress_tween: Tween = create_tween()
	progress_tween.set_trans(Tween.TRANS_SINE)
	progress_tween.set_ease(Tween.EASE_IN_OUT)
	progress_tween.tween_method(_update_progress, 0.0, 100.0, 2.0)
	progress_tween.tween_callback(_fade_and_open_menu)

func _process(_delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _update_progress(value: float) -> void:
	if progress_bar == null:
		progress_bar = get_node_or_null("CenterPanel/ProgressBar") as ProgressBar
	if progress_label == null:
		progress_label = get_node_or_null("CenterPanel/ProgressLabel") as Label
	if progress_bar != null:
		progress_bar.value = value
	if progress_label != null:
		progress_label.text = "Loading maze... %d%%" % int(round(value))

func _fade_and_open_menu() -> void:
	var fade_tween: Tween = create_tween()
	fade_tween.set_trans(Tween.TRANS_SINE)
	fade_tween.set_ease(Tween.EASE_IN_OUT)
	fade_tween.tween_property(fade_overlay, "color:a", 1.0, 0.65)
	fade_tween.tween_callback(_open_menu)

func _open_menu() -> void:
	var error: Error = get_tree().change_scene_to_file("res://MainMenu.tscn")
	if error != OK:
		push_error("Could not open the main menu: %s" % error_string(error))
