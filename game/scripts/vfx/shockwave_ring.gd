extends Node2D

var max_radius: float = 95.0
var ring_color: Color = Color(0.0, 0.95, 1.0)
var _progress: float = 0.0
var _duration: float = 0.28


func _process(delta: float) -> void:
	_progress += delta / _duration
	if _progress >= 1.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var ease_t := 1.0 - pow(1.0 - _progress, 3.0)
	var radius := max_radius * ease_t
	var alpha := (1.0 - _progress) * 0.9
	var width := lerpf(7.0, 1.5, _progress)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(ring_color.r, ring_color.g, ring_color.b, alpha), width)
	draw_arc(Vector2.ZERO, radius * 0.72, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, alpha * 0.6), width * 0.5)
