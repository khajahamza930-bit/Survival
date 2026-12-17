extends CanvasLayer

@onready var fade_overlay: ColorRect = $FadeOverlay

var active_tween: Tween


func _ready() -> void:
	fade_overlay.modulate.a = 0.0


func fade(to_alpha: float, duration: float = 1.5) -> void:
	if fade_overlay == null:
		push_error("FadeOverlay node not found!")
		return

	if active_tween != null and active_tween.is_valid():
		active_tween.kill()

	var target_alpha := clampf(to_alpha, 0.0, 1.0)

	active_tween = create_tween()
	active_tween.tween_property(
		fade_overlay,
		"modulate:a",
		target_alpha,
		duration
	)

	await active_tween.finished
