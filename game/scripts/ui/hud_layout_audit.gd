extends RefCounted

## Automated HUD and Menu bounding-box audit at canonical 960x540 viewport (Issue #24).
## Detects clipped controls and pairwise overlaps across solo, co-op, boss, paused,
## and Scrap Shop UI configurations before visual review.


static func rect_fits_viewport(r: Rect2, vp_size: Vector2 = Vector2(960.0, 540.0)) -> bool:
	return (
		r.size.x > 0.0
		and r.size.y > 0.0
		and r.position.x >= -0.5
		and r.position.y >= -0.5
		and r.end.x <= vp_size.x + 0.5
		and r.end.y <= vp_size.y + 0.5
	)


static func rects_disjoint(a: Rect2, b: Rect2) -> bool:
	return not a.intersects(b, false)


static func _collect_hud_rects(hud: CanvasLayer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var candidates: Array[Dictionary] = []
	var remake := hud.find_child("RemakeModeBadge", true, false)
	if remake != null and remake.get_parent() is Control:
		candidates.append({"name": "RemakeBadgeBox", "node": remake.get_parent()})
	var mute: Variant = hud.get("_mute_badge")
	if mute is Control:
		candidates.append({"name": "MuteBadge", "node": mute})
	var boss: Variant = hud.get("_boss_panel")
	if boss is Control:
		candidates.append({"name": "BossPanel", "node": boss})
	var lore: Variant = hud.get("_lore_toast")
	if lore is Control:
		candidates.append({"name": "LoreToast", "node": lore})
	var combo: Variant = hud.get("_combo_lbl")
	if combo is Control:
		candidates.append({"name": "ComboBadge", "node": combo})
	var go_arr: Variant = hud.get("_go_arrow")
	if go_arr is Control:
		candidates.append({"name": "GoRightBanner", "node": go_arr})
	var regroup: Variant = hud.get("_regroup")
	if regroup is Control:
		candidates.append({"name": "RegroupBanner", "node": regroup})
	for child in hud.get_children():
		if child is PanelContainer and child != boss and child != lore and child != mute and not seen.has(child):
			candidates.append({"name": "BottomBar", "node": child})
	for item in candidates:
		var ctrl := item["node"] as Control
		if ctrl == null or seen.has(ctrl) or not ctrl.is_visible_in_tree():
			continue
		var r := ctrl.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		seen[ctrl] = true
		out.append({"name": str(item["name"]), "rect": r})
	return out


static func _check_pair_and_bounds(items: Array[Dictionary], vp_size: Vector2) -> Dictionary:
	var errors: Array[String] = []
	for item in items:
		var r: Rect2 = item["rect"]
		if not rect_fits_viewport(r, vp_size):
			errors.append("%s outside viewport %s: %s" % [str(item["name"]), str(vp_size), str(r)])
	for i in range(items.size()):
		for j in range(i + 1, items.size()):
			var a: Rect2 = items[i]["rect"]
			var b: Rect2 = items[j]["rect"]
			if not rects_disjoint(a, b):
				errors.append("%s %s overlaps %s %s" % [str(items[i]["name"]), str(a), str(items[j]["name"]), str(b)])
	return {"ok": errors.is_empty(), "errors": errors, "checked": items.size()}


static func audit_hud(hud: CanvasLayer, vp_size: Vector2 = Vector2(960.0, 540.0)) -> Dictionary:
	return _check_pair_and_bounds(_collect_hud_rects(hud), vp_size)


static func _collect_buttons(root_ctrl: Node, out: Array[Dictionary]) -> void:
	for child in root_ctrl.get_children():
		if child is Button and (child as Control).is_visible_in_tree():
			var b := child as Button
			var r := b.get_global_rect()
			if r.size.x > 0.0 and r.size.y > 0.0:
				out.append({"name": b.name, "rect": r})
		_collect_buttons(child, out)


static func audit_menu_panel(panel: Control, vp_size: Vector2 = Vector2(960.0, 540.0)) -> Dictionary:
	var items: Array[Dictionary] = []
	_collect_buttons(panel, items)
	return _check_pair_and_bounds(items, vp_size)


static func audit_compact_readability(
	panel: Control,
	target_vp: Vector2 = Vector2(640.0, 360.0),
	base_vp: Vector2 = Vector2(960.0, 540.0),
	min_btn_h: float = 16.0
) -> Dictionary:
	var items: Array[Dictionary] = []
	_collect_buttons(panel, items)
	var base := _check_pair_and_bounds(items, base_vp)
	var errors: Array[String] = []
	for err in base["errors"]:
		errors.append(str(err))
	var scale := minf(target_vp.x / base_vp.x, target_vp.y / base_vp.y)
	for item in items:
		var r: Rect2 = item["rect"]
		var scaled_h := r.size.y * scale
		var scaled_w := r.size.x * scale
		if scaled_h < min_btn_h:
			errors.append("%s too short at %s: %.1fpx < %.1fpx" % [str(item["name"]), str(target_vp), scaled_h, min_btn_h])
		if scaled_w < 40.0:
			errors.append("%s too narrow at %s: %.1fpx < 40.0px" % [str(item["name"]), str(target_vp), scaled_w])
	return {"ok": errors.is_empty(), "errors": errors, "checked": items.size(), "scale": scale}
