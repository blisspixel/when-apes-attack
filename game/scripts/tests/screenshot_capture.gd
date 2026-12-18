extends Node


func run(main: Node) -> void:
	var out_dir := ProjectSettings.globalize_path("res://../docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 1. Title Menu
	for _i in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("01-title-menu.png"))

	# 2. Act 1: Monkey Jungle gameplay
	main._start_deluxe(0, false)
	var g1: Node = main._active_scene
	g1.get("_hud").get("_intro_panel").visible = false
	g1.call("_spawn_enemy", Vector2(480, 350))
	g1.call("_spawn_enemy", Vector2(640, 290))
	for _i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("02-act1-jungle.png"))

	# 3. Act 4: Inside the Banana Plant (Bananalator 336!)
	main._show_menu()
	main._start_deluxe(3, false)
	var g4: Node = main._active_scene
	g4.get("_hud").get("_intro_panel").visible = false
	GameData.unlock_all_weapons()
	GameData.select_weapon("lasergun")
	var p4: Node2D = g4.get("_player")
	p4.global_position = Vector2(1040, 360)
	g4.get("_camera").global_position = Vector2(1200, 270)
	g4.get("_camera").reset_smoothing()
	g4.call("_spawn_enemy", Vector2(1420, 350))
	g4.call("_spawn_enemy", Vector2(1540, 340))
	for _i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("03-act4-banana-plant.png"))

	# 4. Final Act: Space Banana Citadel Boss (KING BANANALATOR!)
	main._show_menu()
	main._start_deluxe(5, false, false)
	var g5: Node = main._active_scene
	g5.get("_hud").get("_intro_panel").visible = false
	var p5: Node2D = g5.get("_player")
	p5.global_position = Vector2(360, 355)
	var boss_nodes := get_tree().get_nodes_in_group("boss")
	if not boss_nodes.is_empty():
		(boss_nodes[0] as Node2D).global_position = Vector2(820, 310)
	g5.get("_camera").global_position = Vector2(590, 270)
	g5.get("_camera").reset_smoothing()
	for _i in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("04-act5-boss.png"))

	# 5. Local 2-Player Couch Co-Op vs Cyber-Ape Hover-Tank Mid-Boss!
	main._show_menu()
	main._start_deluxe(2, false, true)
	var gc: Node = main._active_scene
	gc.get("_hud").get("_intro_panel").visible = false
	GameData.unlock_all_weapons()
	GameData.select_weapon("minigun")
	var cp1: Node2D = gc.get("_player")
	var cp2: Node2D = gc.get("_player2")
	cp1.global_position = Vector2(360, 355)
	if cp2 != null:
		cp2.global_position = Vector2(455, 290)
	gc.call("_spawn_mid_boss", "cyber_tank")
	gc.get("_camera").global_position = Vector2(520, 270)
	gc.get("_camera").reset_smoothing()
	for _i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("06-coop-midboss.png"))

	# 6. July 2000 Original Mode
	main._show_menu()
	main._start_museum()
	var m: Node = main._active_scene
	m.set("_mode", 2)
	m.set("_new_guy", 25)
	for _i in range(8):
		m.call("_step_2000_frame")
	m.queue_redraw()
	for _i in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("05-og-2000-mode.png"))

	print("[SHOTS] Captured 6 screenshots to ", out_dir)
	get_tree().quit(0)
