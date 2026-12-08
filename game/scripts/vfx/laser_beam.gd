extends Node2D

## Neon-cyan 999-Volt Rail Lasergun beam VFX with glowing core & fade-out.

var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2(200, 0)
var beam_color: Color = Color(0.0, 0.96, 1.0)
var _life: float = 0.16
var _max_life: float = 0.16


func setup(from_pt: Vector2, to_pt: Vector2, col: Color = Color(0.0, 0.96, 1.0)) -> void:
	start_pos = from_pt
	end_pos = to_pt
	beam_color = col
	z_index = 45
	queue_redraw()


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _life / _max_life
	draw_line(start_pos, end_pos, Color(beam_color.r, beam_color.g, beam_color.b, t * 0.35), 22.0 * t, true)
	draw_line(start_pos, end_pos, Color(beam_color.r, beam_color.g, beam_color.b, t * 0.85), 10.0 * t, true)
	draw_line(start_pos, end_pos, Color(1.0, 1.0, 1.0, t), 4.0 * t, true)
	draw_circle(start_pos, 10.0 * t, Color(1.0, 1.0, 1.0, t))
	draw_circle(end_pos, 14.0 * t, Color(beam_color.r, beam_color.g, beam_color.b, t * 0.8))
