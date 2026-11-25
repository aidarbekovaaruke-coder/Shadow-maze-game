extends CPUParticles2D
class_name PetalParticles

## Adds a subtle drift and slow rotation to falling petals.
func _process(delta: float) -> void:
	rotation += delta * 0.025
