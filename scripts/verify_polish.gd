extends SceneTree

## Verify Plain Court comparison, sapling anticipation, Handoff belt grace,
## 999-Volt Rail banana parry, and Campaign Shop free repair + undo (0.10.0).

var _data: Node
var _main: Node
var _world: Node2D
var _failed := false
var _held := {}


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		printerr("[POLISH] Timed out")
		quit(2)
	)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("[POLISH] ", "PASS " if ok else "FAIL ", label)
	_failed = _failed or not ok


func _key(code: Key, down: bool) -> void:
	if _held.get(code, false) == down:
		return
	_held[code] = down
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await physics_frame
	_key(code, false)
	for _i in 3:
		await physics_frame


func _focus_option(target_name: String, max_steps := 14) -> bool:
	for _i in max_steps:
		var f := root.gui_get_focus_owner()
		if f and f.name == target_name:
			return true
		await _tap(KEY_DOWN)
	var final_f := root.gui_get_focus_owner()
	return final_f != null and final_f.name == target_name


func _open_trial_submenu(sub_btn: String, choice_btn: String) -> Node:
	_main._modes_btn.grab_focus()
	_main._open_arcade("TrialsBtn")
	await _tap(KEY_ENTER)
	if not await _focus_option(sub_btn, 14):
		return null
	await _tap(KEY_ENTER)
	if not await _focus_option(choice_btn, 8):
		return null
	await _tap(KEY_ENTER)
	for _i in 4:
		await process_frame
	return _main._active_scene


func _return_from_scene() -> void:
	await _tap(KEY_ESCAPE)
	await _tap(KEY_LEFT)
	await _tap(KEY_ENTER)
	for _i in 3:
		await process_frame


func _test_cup_comparison() -> void:
	var plain := await _open_trial_submenu("CupTrialBtn", "CupPlainSolo")
	if not plain:
		_check(false, "Launch decorative-tree Tree Cup from Field trials")
		return
	_check(
		plain.decorative_trees and not plain.coop_mode,
		"Plain court option sets decorative_trees without changing co-op"
	)
	# Score on stripe 0 (730) to plant a decorative tree, then drop onto that same x
	plain.state = plain.State.LIVE
	plain.ball = Vector2(730, 420)
	plain.velocity = Vector2(0, 220)
	for _i in 3:
		await physics_frame
	_check(plain.gardens.size() == 1 and plain.scores == [1, 0], "Decorative sapling planted on point")

	var garden: Vector2 = plain.gardens[0]
	plain.state = plain.State.LIVE
	plain.ball = Vector2(garden.x, plain.GROUND - 90.0)
	plain.velocity = Vector2(0, 120.0)
	var plain_bend: float = plain.sapling_bend(garden)
	_check(plain_bend == 0.0, "Decorative sapling stays rigid under approaching seed")

	plain.ball = Vector2(garden.x, 420.0)
	plain.velocity = Vector2(0, 220.0)
	for _i in 3:
		await physics_frame
	_check(
		plain.state == plain.State.POINT
		and plain.last_shot != "SPRING"
		and plain.velocity == Vector2.ZERO
		and plain.gardens.size() == 1,
		"Decorative tree never springs shots back"
	)
	await _return_from_scene()

	var spring := await _open_trial_submenu("CupTrialBtn", "CupSpringSolo")
	if not spring:
		_check(false, "Launch spring Tree Cup from Field trials")
		return
	_check(not spring.decorative_trees, "Spring court option keeps rebounding saplings")
	spring.state = spring.State.LIVE
	spring.ball = Vector2(730, 420)
	spring.velocity = Vector2(0, 220)
	for _i in 3:
		await physics_frame
	var s_garden: Vector2 = spring.gardens[0]
	spring.state = spring.State.LIVE
	spring.ball = Vector2(s_garden.x, spring.GROUND - 90.0)
	spring.velocity = Vector2(0, 120.0)
	var bend: float = spring.sapling_bend(s_garden)
	_check(bend > 0.2, "Spring sapling visually bends before ball contact")
	spring.ball = Vector2(s_garden.x, 420.0)
	spring.velocity = Vector2(0, 220.0)
	for _i in 2:
		await physics_frame
	_check(
		spring.last_shot == "SPRING" and spring.gardens.is_empty(),
		"Spring sapling returns the incoming shot once"
	)
	await _return_from_scene()


func _test_handoff_belt_grace() -> void:
	var room := await _open_trial_submenu("BayBtn", "BayHandoffSolo")
	if not room:
		_check(false, "Launch Handoff Line solo from Field trials")
		return
	room._belt_phase = 0.2
	var rider: CharacterBody2D = room.riders[0]
	rider.position = Vector2(380.0, room.DECK - 33.0)
	rider.velocity = Vector2.ZERO
	for _i in 4:
		await physics_frame
	var v_before_cutoff: float = rider.velocity.x
	_check(room._belt_active() and float(room._belt_grace[0]) > 0.05 and v_before_cutoff > 40.0, "Handoff belt charges carry grace")

	# Retract the belt suddenly and confirm 120 ms grace continues accelerating forward
	room._belt_phase = room.HANDOFF_ON + 0.05
	await physics_frame
	await physics_frame
	var v_during_grace: float = rider.velocity.x
	_check(
		not room._belt_active() and float(room._belt_grace[0]) > 0.0 and v_during_grace > v_before_cutoff,
		"120 ms belt-carry grace preserves momentum after cutoff"
	)
	for _i in 10:
		await physics_frame
	var v_post_grace: float = rider.velocity.x
	for _i in 4:
		await physics_frame
	_check(
		float(room._belt_grace[0]) == 0.0 and rider.velocity.x < v_post_grace,
		"Belt-carry grace expires cleanly"
	)
	await _return_from_scene()


func _test_rail_banana_parry() -> void:
	_main._show_menu()
	await process_frame
	_data.reset_run(0, false, false)
	_data.grant_weapon("lasergun", 50)
	_data.select_weapon("lasergun")

	_world = Node2D.new()
	root.add_child(_world)
	var floor_body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1280, 80)
	col.shape = rect
	floor_body.position = Vector2(640, 460)
	floor_body.add_child(col)
	_world.add_child(floor_body)

	var p: CharacterBody2D = load("res://scripts/entities/player.gd").new()
	p.player_id = 0
	p.position = Vector2(200, 387)
	p.aim_dir = Vector2.RIGHT
	_world.add_child(p)

	var banana := Area2D.new()
	banana.set_script(load("res://scripts/entities/banana_projectile.gd"))
	banana.global_position = Vector2(380, 375)
	banana.set("velocity", Vector2.LEFT * 100.0)
	banana.set("fall_gravity", 0.0)
	_world.add_child(banana)
	await physics_frame

	p._fire_laser_beam(Vector2(226, 375), 28.0, Color.CYAN)
	var parried: bool = bool(banana.get("parried"))
	_check(parried, "999-Volt Rail deflects thrown bananas mid-air")
	_world.free()
	_world = null


func _card_ids(cards: HBoxContainer) -> Array[String]:
	var ids: Array[String] = []
	for card in cards.get_children():
		var btn: Button = card.find_child("ShopBuyBtn_*", true, false) as Button
		if btn:
			ids.append(str(btn.name).trim_prefix("ShopBuyBtn_"))
	return ids


func _test_shop_free_repair_and_undo() -> void:
	_main._start_deluxe(0, false, false)
	await process_frame
	var scene: Node = _main._active_scene
	scene._hud.hide_stage_intro()
	_data.health = 40
	_data.bananas = 30
	scene._complete_stage()
	await process_frame
	await process_frame

	var hud: Node = scene._hud
	var heal_btn: Button = hud._heal_btn
	var undo_btn: Button = hud._undo_btn
	var initial_offers := _card_ids(hud._shop_cards)
	_check(
		initial_offers.size() == 3 and heal_btn.text.begins_with("FREE REPAIR") and not heal_btn.disabled,
		"Shop offers 3 upgrades and one free repair per visit"
	)

	heal_btn.emit_signal("pressed")
	await process_frame
	_check(
		_data.health == 80
		and _data.bananas == 30
		and heal_btn.text.contains("3 BANANAS")
		and _card_ids(hud._shop_cards) == initial_offers,
		"Free repair restores +40 HP at zero cost without rerolling shop"
	)

	heal_btn.emit_signal("pressed")
	await process_frame
	_check(_data.health == 100 and _data.bananas == 27, "Second repair in same visit charges 3 bananas")

	var first_uid: String = initial_offers[0]
	var buy_btn: Button = hud._shop_cards.find_child("ShopBuyBtn_%s" % first_uid, true, false) as Button
	buy_btn.emit_signal("pressed")
	await process_frame
	var expected_remaining := initial_offers.slice(1)
	_check(
		_data.has_upgrade(first_uid)
		and _card_ids(hud._shop_cards) == expected_remaining
		and undo_btn.visible
		and not undo_btn.disabled,
		"Buying an upgrade preserves remaining cards and unlocks Undo"
	)

	undo_btn.emit_signal("pressed")
	await process_frame
	_check(
		not _data.has_upgrade(first_uid)
		and _data.bananas == 27
		and _card_ids(hud._shop_cards) == initial_offers
		and not undo_btn.visible,
		"Undoing refunds bananas, restores card, and hides Undo"
	)

	# Verify kevlar_chair max_health revert on refund_upgrade
	_data.health = 55
	var b_before: int = _data.bananas
	_check(_data.buy_upgrade("kevlar_chair") and _data.max_health == 140 and _data.health == 140, "Titanium chassis raises max HP")
	_check(
		_data.refund_upgrade("kevlar_chair", 55, 100)
		and _data.max_health == 100
		and _data.health == 55
		and _data.bananas == b_before,
		"Undoing Titanium chassis restores max HP, prior HP, and bananas"
	)

	_main._show_menu()
	await process_frame


func _run() -> void:
	_data = root.get_node("GameData")
	if _data.is_player_save() or FileAccess.file_exists(_data.save_path):
		printerr("[POLISH] Supply a scratch --save-path")
		quit(2)
		return
	var before: Dictionary = _data.snapshot_modern_campaign_progress()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	await _test_cup_comparison()
	if not _failed:
		await _test_handoff_belt_grace()
	_check(
		before == _data.snapshot_modern_campaign_progress()
		and not FileAccess.file_exists(_data.save_path),
		"Field trials never write campaign state"
	)
	await _test_rail_banana_parry()
	await _test_shop_free_repair_and_undo()

	_main.free()
	if not _failed:
		print("[POLISH] ALL CHECKS PASSED")
	quit(1 if _failed else 0)
