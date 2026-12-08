extends Node2D

## Plays the iconic July 2000 6-frame monkey death animation (mdeath.png):
## Tongue out -> Neon-green alien brains burst -> Evaporates in ghostly blue flames!

var facing_right: bool = false
var _sprite: Sprite2D
var _frame: int = 0
var _timer: float = 0.0
const FRAME_TIME := 0.075


func _ready() -> void:
	z_index = 25
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/mdeath.png")
	_sprite.region_enabled = true
	_update_region()
	add_child(_sprite)


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= FRAME_TIME:
		_timer -= FRAME_TIME
		_frame += 1
		if _frame >= 6:
			queue_free()
			return
		_update_region()


func _update_region() -> void:
	# Fixed the original 2000 off-by-one bug! Left = frames 0..5, Right = frames 6..11
	var sheet_idx := _frame + (6 if facing_right else 0)
	_sprite.region_rect = Rect2(0, sheet_idx * 91, 55, 91)
