extends StaticBody3D
class_name Dummy

## Stationary target for testing attacks and weapons.
@export var max_hp: float = 100.0
var current_hp: float = 100.0

@onready var health_label: Label3D = $HealthLabel
@onready var visual_root: Node3D = $VisualRoot

var _reset_tween: Tween

func _ready() -> void:
	add_to_group("enemies")
	current_hp = max_hp
	_update_label()

func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	current_hp = maxf(0.0, current_hp - amount)
	_update_label()

	# Hit wobble and flash
	if visual_root != null:
		var wobble: Tween = create_tween()
		wobble.tween_property(visual_root, "rotation:z", deg_to_rad(12.0 * (1.0 if randf() > 0.5 else -1.0)), 0.08)
		wobble.tween_property(visual_root, "rotation:z", 0.0, 0.12)

	# Health reset timer
	if _reset_tween != null and _reset_tween.is_running():
		_reset_tween.kill()
	_reset_tween = create_tween()
	_reset_tween.tween_interval(2.5)
	_reset_tween.tween_callback(func() -> void:
		current_hp = max_hp
		_update_label()
	)

func _update_label() -> void:
	if health_label != null:
		health_label.text = "Dummy: %d / %d HP" % [int(ceil(current_hp)), int(max_hp)]
		if current_hp <= 0.0:
			health_label.modulate = Color(1.0, 0.2, 0.2)
		else:
			health_label.modulate = Color(1.0, 0.85, 0.4)
