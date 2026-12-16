extends "res://scripts/entities/player.gd"

## Keep the wheelchair controls. A return is made by contact, so a player's
## fire input only calls for the opening serve and never changes their ammo.

var roll := 0.0
var wants_serve := false


func _update_aim_and_fire(input: Dictionary) -> void:
	roll = input.move_x
	facing = 1.0 if player_id == 0 else -1.0
	wants_serve = absf(roll) > 0.1 or input.jump_just or input.dash_just or input.fire_held
	if player_id == 1:
		wants_serve = wants_serve or input.kb_fire
	else:
		wants_serve = wants_serve or Input.is_action_pressed("shoot_right")
		wants_serve = wants_serve or Input.is_action_pressed("shoot_left")
		wants_serve = wants_serve or Input.is_action_pressed("shoot_up")
		wants_serve = wants_serve or Input.is_action_pressed("shoot_down")
