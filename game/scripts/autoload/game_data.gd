extends Node

## Central game state, weapon definitions (from Nick Seal's July 2000 weapons.cpp),
## 6-Act Alien Monkey Planet campaign data, upgrades, and persistent high scores.

signal stats_changed
signal weapon_changed(weapon_id: String)
signal combo_changed(combo: int, rank: String)
signal andrew_mode_triggered
signal settings_changed
signal input_device_changed(is_gamepad: bool)

const WEAPON_ORDER: Array[String] = ["pistol", "shotgun", "minigun", "lasergun"]

const WEAPONS: Dictionary = {
	"pistol": {
		"id": "pistol",
		"key": 1,
		"name": "PISTOL '101'",
		"desc": "Nick's trusty sidearm. Infinite ammo, crisp shots, deflects enemy bananas.",
		"damage": 16.0,
		"max_ammo": 101,
		"infinite": true,
		"cooldown": 0.19,
		"speed": 920.0,
		"pellets": 1,
		"spread": 0.02,
		"recoil": 55.0,
		"shake": 0.14,
		"color": Color(1.0, 0.92, 0.2),
		"piercing": false,
		"is_beam": false,
	},
	"shotgun": {
		"id": "shotgun",
		"key": 2,
		"name": "APE-SHREDDER",
		"desc": "6-pellet spread! Sends apes flying & boosts Frodo skyward when fired down.",
		"damage": 12.0,
		"max_ammo": 50,
		"infinite": false,
		"cooldown": 0.52,
		"speed": 820.0,
		"pellets": 6,
		"spread": 0.28,
		"recoil": 330.0,
		"shake": 0.42,
		"color": Color(1.0, 0.45, 0.1),
		"piercing": false,
		"is_beam": false,
	},
	"minigun": {
		"id": "minigun",
		"key": 3,
		"name": "BANANAGUN",
		"desc": "300-round bullet hose! Insane DPS + wheelchair reverse propulsion.",
		"damage": 8.5,
		"max_ammo": 300,
		"infinite": false,
		"cooldown": 0.065,
		"speed": 1040.0,
		"pellets": 1,
		"spread": 0.11,
		"recoil": 95.0,
		"shake": 0.16,
		"color": Color(1.0, 0.96, 0.45),
		"piercing": false,
		"is_beam": false,
	},
	"lasergun": {
		"id": "lasergun",
		"key": 4,
		"name": "999-VOLT RAIL",
		"desc": "Piercing neon-cyan beam that slices through entire squads of alien apes.",
		"damage": 28.0,
		"max_ammo": 999,
		"infinite": false,
		"cooldown": 0.15,
		"speed": 1600.0,
		"pellets": 1,
		"spread": 0.0,
		"recoil": 120.0,
		"shake": 0.28,
		"color": Color(0.0, 0.96, 1.0),
		"piercing": true,
		"is_beam": true,
	},
}

const UPGRADES: Array[Dictionary] = [
	{
		"id": "twin_jet",
		"name": "TWIN JET-BOOSTERS",
		"desc": "+50% Jetpack fuel & faster air recharge",
		"cost": 6,
		"color": Color(0.0, 0.9, 1.0),
	},
	{
		"id": "explosive_brains",
		"name": "EXPLOSIVE GREEN BRAINS",
		"desc": "Ape head-pops trigger neon splash damage!",
		"cost": 8,
		"color": Color(0.25, 1.0, 0.2),
	},
	{
		"id": "ricochet",
		"name": "RICOCHET ROUNDS",
		"desc": "Bullets bounce off walls & floors once!",
		"cost": 7,
		"color": Color(1.0, 0.85, 0.1),
	},
	{
		"id": "turbo_tires",
		"name": "TURBO WHEELCHAIR TIRES",
		"desc": "+25% speed & 40% faster Wheelie Dash",
		"cost": 6,
		"color": Color(1.0, 0.35, 0.85),
	},
	{
		"id": "vampiric_spokes",
		"name": "VAMPIRIC SPOKES",
		"desc": "Wheelie-ramming apes restores +10 HP!",
		"cost": 7,
		"color": Color(1.0, 0.25, 0.3),
	},
	{
		"id": "overclock",
		"name": "OVERCLOCKED ARSENAL",
		"desc": "+22% fire rate & +20% damage on all guns",
		"cost": 9,
		"color": Color(1.0, 0.55, 0.0),
	},
	{
		"id": "kevlar_chair",
		"name": "TITANIUM CHASSIS",
		"desc": "+40 Max HP and instant full repair!",
		"cost": 6,
		"color": Color(0.45, 0.75, 1.0),
	},
	{
		"id": "air_slam",
		"name": "ORBITAL WHEEL-SLAM",
		"desc": "Hold S in mid-air to slam & shockwave apes!",
		"cost": 7,
		"color": Color(0.8, 0.4, 1.0),
	},
]

## 6-Act Alien Monkey Planet Campaign using EVERY original + cut 2000 background!
const STAGES: Array[Dictionary] = [
	{
		"index": 0,
		"code": "ACT 1",
		"name": "CRASH SITE: MONKEY JUNGLE",
		"lore": "Your escape pod crashed on Planet Simia-9. Your wheelchair jetpack still works. The locals are NOT friendly.",
		"bg": "res://assets/bg/jungle.png",
		"tile_bg": true,
		"width": 2240.0,
		"ground_y": 420.0,
		"gravity_scale": 1.0,
		"kills_goal": 16,
		"max_enemies": 6,
		"spawn_rate": 1.75,
		"enemies": ["runner", "runner", "bomber"],
		"unlock_weapon": "",
		"music": "jungle",
		"accent": Color(0.25, 1.0, 0.35),
		"has_sign": false,
		"has_bananalator": false,
		"is_boss": false,
		"mid_boss": "palm_gorilla",
		"lore_id": "lore_jungle",
		"platforms": [
			Rect2(280, 315, 210, 22),
			Rect2(620, 240, 230, 22),
			Rect2(980, 310, 220, 22),
			Rect2(1340, 230, 240, 22),
			Rect2(1700, 315, 240, 22),
		],
		"conveyors": [],
	},
	{
		"index": 1,
		"code": "ACT 2",
		"name": "THE DEEP ALIEN FOREST",
		"lore": "Cut 2000 Level Restored! Push deep into the towering canopy — Shotgun crate spotted ahead.",
		"bg": "res://assets/bg/forest.png",
		"tile_bg": false,
		"width": 3200.0,
		"ground_y": 420.0,
		"gravity_scale": 1.0,
		"kills_goal": 24,
		"max_enemies": 7,
		"spawn_rate": 1.45,
		"enemies": ["runner", "bomber", "runner", "cyber"],
		"unlock_weapon": "shotgun",
		"music": "jungle",
		"accent": Color(0.5, 0.95, 0.2),
		"has_sign": false,
		"has_bananalator": false,
		"is_boss": false,
		"mid_boss": "vine_mech",
		"lore_id": "lore_forest",
		"platforms": [
			Rect2(320, 320, 220, 22),
			Rect2(680, 235, 240, 22),
			Rect2(1080, 305, 260, 22),
			Rect2(1500, 215, 240, 22),
			Rect2(1900, 310, 250, 22),
			Rect2(2320, 235, 240, 22),
			Rect2(2720, 315, 250, 22),
		],
		"conveyors": [],
	},
	{
		"index": 2,
		"code": "ACT 3",
		"name": "NEO-SIMIAN FUTURE CITY",
		"lore": "These apes built a neon metropolis. Cyber Apes patrol the skyline — grab the Minigun!",
		"bg": "res://assets/bg/future.png",
		"tile_bg": false,
		"width": 3200.0,
		"ground_y": 420.0,
		"gravity_scale": 1.0,
		"kills_goal": 30,
		"max_enemies": 8,
		"spawn_rate": 1.25,
		"enemies": ["cyber", "runner", "bomber", "cyber"],
		"unlock_weapon": "minigun",
		"music": "factory",
		"accent": Color(0.0, 0.95, 1.0),
		"has_sign": false,
		"has_bananalator": false,
		"is_boss": false,
		"mid_boss": "cyber_tank",
		"lore_id": "lore_future",
		"platforms": [
			Rect2(260, 315, 240, 22),
			Rect2(640, 225, 260, 22),
			Rect2(1040, 295, 230, 22),
			Rect2(1420, 195, 280, 22),
			Rect2(1860, 295, 250, 22),
			Rect2(2260, 210, 260, 22),
			Rect2(2680, 305, 280, 22),
		],
		"conveyors": [],
	},
	{
		"index": 3,
		"code": "ACT 4",
		"name": "INSIDE THE BANANA PLANT",
		"lore": "Past the 'DOG POOP MAKES ME CRY' sign lies the Bananalator 336. Destroy its 3 power cores & reach the BOSS door!",
		"bg": "res://assets/bg/inside_bp.png",
		"intro_bg": "res://assets/bg/outside_bp.png",
		"tile_bg": false,
		"width": 3200.0,
		"ground_y": 420.0,
		"gravity_scale": 1.0,
		"kills_goal": 26,
		"max_enemies": 8,
		"spawn_rate": 1.2,
		"enemies": ["cyber", "bomber", "runner", "cyber"],
		"unlock_weapon": "lasergun",
		"music": "factory",
		"accent": Color(1.0, 0.85, 0.1),
		"has_sign": true,
		"has_bananalator": true,
		"is_boss": false,
		"mid_boss": "bananalator_overseer",
		"lore_id": "lore_plant",
		"platforms": [
			Rect2(340, 310, 250, 22),
			Rect2(780, 240, 260, 22),
			Rect2(1150, 305, 280, 22),
			Rect2(1580, 225, 260, 22),
			Rect2(2040, 305, 250, 22),
			Rect2(2460, 235, 260, 22),
		],
		"conveyors": [
			{"rect": Rect2(680, 412, 460, 16), "speed": 145.0},
			{"rect": Rect2(1460, 412, 520, 16), "speed": -155.0},
		],
	},
	{
		"index": 4,
		"code": "ACT 5",
		"name": "ORBITAL BANANA ELEVATOR",
		"lore": "BONUS BIOME! Ascend the neon orbital shaft from the BOSS door up to the Space Citadel — jetpack skills mandatory!",
		"bg": "res://assets/bg/future.png",
		"tile_bg": false,
		"width": 2400.0,
		"ground_y": 420.0,
		"gravity_scale": 0.72,
		"kills_goal": 22,
		"max_enemies": 8,
		"spawn_rate": 1.15,
		"enemies": ["cyber", "bomber", "cyber", "runner"],
		"unlock_weapon": "lasergun",
		"music": "factory",
		"accent": Color(0.55, 0.35, 1.0),
		"has_sign": false,
		"has_bananalator": false,
		"is_boss": false,
		"mid_boss": "elevator_warden",
		"lore_id": "lore_elevator",
		"platforms": [
			Rect2(220, 325, 220, 20),
			Rect2(520, 235, 230, 20),
			Rect2(840, 155, 240, 20),
			Rect2(1180, 250, 250, 20),
			Rect2(1520, 165, 240, 20),
			Rect2(1860, 265, 260, 20),
		],
		"conveyors": [
			{"rect": Rect2(440, 412, 420, 16), "speed": 170.0},
			{"rect": Rect2(1260, 412, 460, 16), "speed": -170.0},
		],
	},
	{
		"index": 5,
		"code": "FINAL ACT",
		"name": "SPACE BANANA CITADEL",
		"lore": "LOW GRAVITY! Through the orbital airlock awaits KING BANANALATOR. Defeat him to steal a starship home!",
		"bg": "res://assets/bg/boss_arena.png",
		"tile_bg": false,
		"width": 1280.0,
		"ground_y": 420.0,
		"gravity_scale": 0.62,
		"kills_goal": 1,
		"max_enemies": 4,
		"spawn_rate": 4.0,
		"enemies": ["runner", "bomber"],
		"unlock_weapon": "",
		"music": "boss",
		"accent": Color(1.0, 0.2, 0.75),
		"has_sign": false,
		"has_bananalator": false,
		"is_boss": true,
		"mid_boss": "",
		"lore_id": "",
		"platforms": [
			Rect2(140, 295, 220, 20),
			Rect2(530, 220, 220, 20),
			Rect2(920, 295, 220, 20),
		],
		"conveyors": [],
	},
]

const LORE_LOGS: Dictionary = {
	"lore_jungle": {
		"title": "LOG 01 · CRASH TELEMETRY (JULY 21, 2000)",
		"text": "Escape pod destroyed. MK-IV Jumper Wheelchair intact. Local primates appear pressurized with bright green potassium plasma.",
	},
	"lore_forest": {
		"title": "LOG 02 · NICK'S WEAPONS MANIFEST",
		"text": "Found a crate stamped 'weapons.cpp — Programmer: Nick Seal'. Contains a 101-round Pistol blueprint and a heavily modified Shotgun.",
	},
	"lore_future": {
		"title": "LOG 03 · NEO-SIMIAN ARCHITECTURE",
		"text": "Who gave alien monkeys MS Paint 98 and a civil engineering budget? Every skyscraper is neon yellow and aggressively angular.",
	},
	"lore_plant": {
		"title": "LOG 04 · BANANALATOR 336 MANUAL",
		"text": "WARNING: Do not vandalize the 'DOG POOP MAKES ME CRY' sign outside. Also, rumor says Andrew Piper did nothing (unverified).",
	},
	"lore_elevator": {
		"title": "LOG 05 · ORBITAL SHAFT DISPATCH",
		"text": "King Bananalator is flexing in low orbit above the pyramid hangar. Jetpack fuel refills on mid-air kills — use it!",
	},
}

# Persistent / 2026+ QoL settings
var crt_enabled: bool = true
var shake_intensity: float = 1.0 # 0.0, 0.5, 1.0
var hitstop_enabled: bool = true
var rumble_enabled: bool = true
var aim_assist: bool = true
var audio_pack: String = "deluxe" # "deluxe" (ElevenLabs/Hybrid) or "classic_2000" (OG Mic WAVs)
var sfx_volume: float = 1.0
var music_volume: float = 0.8
var using_gamepad: bool = false

var high_score: int = 0
var best_combo: int = 0
var andrew_mode: bool = false
var endless_mode: bool = false
var coop_mode: bool = false
var discovered_lore: Dictionary = {}

# Deterministic RNG & isolated save-path / local modern campaign checkpoint
var deterministic_seed_enabled: bool = false
var deterministic_seed: int = 0
var _subseed_counter: int = 0
var save_path: String = SAVE_PATH
var campaign_checkpoint: Dictionary = {}

# Active run state
var stage_index: int = 0
var score: int = 0
var bananas: int = 0
var total_kills: int = 0
var stage_kills: int = 0
var lives: int = 3
var max_health: int = 100
var health: int = 100
var p2_health: int = 100
var combo: int = 0
var combo_timer: float = 0.0
var active_weapon: String = "pistol"
var weapons: Dictionary = {}
var owned_upgrades: Dictionary = {}

const SAVE_PATH := "user://when_apes_attack_save.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_parse_cli_overrides()
	_load_save()
	reset_run()


func _parse_cli_overrides() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		var a := args[i]
		if a.begins_with("--save-path="):
			var sp := a.substr("--save-path=".length()).strip_edges()
			if sp != "":
				save_path = sp
		elif a == "--save-path" and i + 1 < args.size():
			var sp2 := args[i + 1].strip_edges()
			if sp2 != "":
				save_path = sp2
		elif a.begins_with("--seed="):
			var s_str := a.substr("--seed=".length()).strip_edges()
			if s_str.is_valid_int():
				configure_deterministic_seed(int(s_str))
		elif a == "--seed" and i + 1 < args.size():
			var s_str2 := args[i + 1].strip_edges()
			if s_str2.is_valid_int():
				configure_deterministic_seed(int(s_str2))


func configure_deterministic_seed(seed_val: int) -> void:
	deterministic_seed_enabled = true
	deterministic_seed = seed_val
	_subseed_counter = 0
	seed(seed_val)


func next_subseed(stream_salt: int = 0) -> int:
	_subseed_counter += 1
	return deterministic_seed ^ (_subseed_counter * 1103515245 + 12345) ^ (stream_salt * 2654435761)


func make_rng(stream_salt: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	if deterministic_seed_enabled:
		rng.seed = deterministic_seed ^ (stream_salt * 2654435761) ^ 0x9E3779B9
	else:
		rng.randomize()
	return rng


func make_entity_rng(stream_salt: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	if deterministic_seed_enabled:
		rng.seed = next_subseed(stream_salt)
	else:
		rng.randomize()
	return rng


func set_using_gamepad(val: bool) -> void:
	if using_gamepad != val:
		using_gamepad = val
		input_device_changed.emit(val)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.35):
		if SeatInput.is_event_allowed_for_device_indicator(event):
			set_using_gamepad(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		set_using_gamepad(false)


func save_settings() -> void:
	_save_data()
	settings_changed.emit()


func _process(delta: float) -> void:
	if combo > 0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
			combo_changed.emit(0, get_style_rank())


func reset_run(start_stage: int = 0, is_endless: bool = false, is_coop: bool = false) -> void:
	if deterministic_seed_enabled:
		_subseed_counter = 0
		seed(deterministic_seed ^ (start_stage * 2654435761))
	endless_mode = is_endless
	coop_mode = is_coop
	stage_index = clampi(start_stage, 0, STAGES.size() - 1)
	score = 0
	bananas = 0
	total_kills = 0
	stage_kills = 0
	lives = 4 if is_coop else 3
	max_health = 100
	health = max_health
	p2_health = max_health
	combo = 0
	combo_timer = 0.0
	owned_upgrades.clear()
	weapons = {
		"pistol": {"have": true, "ammo": 101},
		"shotgun": {"have": false, "ammo": 0},
		"minigun": {"have": false, "ammo": 0},
		"lasergun": {"have": false, "ammo": 0},
	}
	active_weapon = "pistol"
	if andrew_mode:
		unlock_all_weapons()
	# If starting directly on a later stage, grant earlier weapons automatically
	if start_stage >= 2:
		grant_weapon("shotgun", 35)
	if start_stage >= 3:
		grant_weapon("minigun", 200)
	if start_stage >= 4:
		grant_weapon("lasergun", 400)
	stats_changed.emit()
	weapon_changed.emit(active_weapon)


func discover_lore(lore_id: String) -> Dictionary:
	if not LORE_LOGS.has(lore_id):
		return {}
	if not discovered_lore.get(lore_id, false):
		discovered_lore[lore_id] = true
		add_score(250)
		_save_data()
	return LORE_LOGS[lore_id]


func unlock_all_weapons() -> void:
	for wid in WEAPON_ORDER:
		weapons[wid]["have"] = true
		weapons[wid]["ammo"] = WEAPONS[wid]["max_ammo"]
	stats_changed.emit()


func activate_andrew_mode() -> void:
	andrew_mode = true
	unlock_all_weapons()
	bananas += 15
	health = max_health
	p2_health = max_health
	andrew_mode_triggered.emit()
	stats_changed.emit()


func grant_weapon(weapon_id: String, ammo_bonus: int = -1) -> bool:
	if not weapons.has(weapon_id):
		return false
	var was_new: bool = not weapons[weapon_id]["have"]
	weapons[weapon_id]["have"] = true
	var max_a: int = WEAPONS[weapon_id]["max_ammo"]
	var add_a: int = max_a if ammo_bonus < 0 else ammo_bonus
	if has_upgrade("kevlar_chair"):
		add_a = int(add_a * 1.25)
	weapons[weapon_id]["ammo"] = mini(max_a, int(weapons[weapon_id]["ammo"]) + add_a)
	if was_new:
		select_weapon(weapon_id)
	stats_changed.emit()
	return was_new


func select_weapon(weapon_id: String) -> bool:
	if weapons.has(weapon_id) and weapons[weapon_id]["have"]:
		active_weapon = weapon_id
		weapon_changed.emit(weapon_id)
		stats_changed.emit()
		return true
	return false


func cycle_weapon(dir: int) -> void:
	var idx := WEAPON_ORDER.find(active_weapon)
	for step in range(1, WEAPON_ORDER.size() + 1):
		var next_idx := posmod(idx + dir * step, WEAPON_ORDER.size())
		var candidate := WEAPON_ORDER[next_idx]
		if weapons[candidate]["have"]:
			select_weapon(candidate)
			return


func has_upgrade(upgrade_id: String) -> bool:
	return owned_upgrades.get(upgrade_id, false)


func buy_upgrade(upgrade_id: String) -> bool:
	for upg in UPGRADES:
		if upg["id"] == upgrade_id:
			var cost: int = upg["cost"]
			if has_upgrade(upgrade_id) or bananas < cost:
				return false
			bananas -= cost
			owned_upgrades[upgrade_id] = true
			if upgrade_id == "kevlar_chair":
				max_health += 40
				health = max_health
				p2_health = max_health
			stats_changed.emit()
			return true
	return false


func add_kill(base_points: int = 100) -> int:
	total_kills += 1
	stage_kills += 1
	combo += 1
	combo_timer = 3.6
	if combo > best_combo:
		best_combo = combo
	var mult := get_combo_multiplier()
	var gained := int(base_points * mult)
	score += gained
	if score > high_score:
		high_score = score
		_save_data()
	combo_changed.emit(combo, get_style_rank())
	stats_changed.emit()
	return gained


func add_score(points: int) -> void:
	score += points
	if score > high_score:
		high_score = score
		_save_data()
	stats_changed.emit()


func get_combo_multiplier() -> float:
	if combo >= 20:
		return 4.0
	if combo >= 12:
		return 3.0
	if combo >= 6:
		return 2.0
	if combo >= 3:
		return 1.5
	return 1.0


func get_style_rank() -> String:
	if combo >= 20:
		return "APE-SHIT!"
	if combo >= 14:
		return "S"
	if combo >= 9:
		return "A"
	if combo >= 5:
		return "B"
	if combo >= 2:
		return "C"
	return "D"


func get_current_stage() -> Dictionary:
	return STAGES[clampi(stage_index, 0, STAGES.size() - 1)]


func save_campaign_checkpoint() -> void:
	if endless_mode:
		return
	var st := get_current_stage()
	var unlocked: Array[String] = []
	for wid in WEAPON_ORDER:
		if weapons.has(wid) and bool(weapons[wid].get("have", false)):
			unlocked.append(wid)
	var upgs: Array[String] = []
	for k in owned_upgrades.keys():
		if bool(owned_upgrades[k]):
			upgs.append(str(k))
	upgs.sort()
	campaign_checkpoint = {
		"stage_index": stage_index,
		"stage_code": str(st["code"]),
		"stage_name": str(st["name"]),
		"score": score,
		"bananas": bananas,
		"lives": lives,
		"total_kills": total_kills,
		"unlocked_weapons": unlocked,
		"upgrades": upgs,
	}
	_save_data()


func snapshot_modern_campaign_progress() -> Dictionary:
	var st := get_current_stage()
	var unlocked: Array[String] = []
	for wid in WEAPON_ORDER:
		if weapons.has(wid) and bool(weapons[wid].get("have", false)):
			unlocked.append(wid)
	var upgs: Array[String] = []
	for k in owned_upgrades.keys():
		if bool(owned_upgrades[k]):
			upgs.append(str(k))
	upgs.sort()
	return {
		"stage_index": stage_index,
		"stage_code": str(st["code"]),
		"stage_name": str(st["name"]),
		"score": score,
		"bananas": bananas,
		"lives": lives,
		"total_kills": total_kills,
		"stage_kills": stage_kills,
		"health": health,
		"p2_health": p2_health,
		"max_health": max_health,
		"active_weapon": active_weapon,
		"unlocked_weapons": unlocked,
		"upgrades": upgs,
		"campaign_checkpoint": campaign_checkpoint.duplicate(true),
	}


func _should_skip_disk_save() -> bool:
	if save_path != SAVE_PATH:
		return false
	var args := OS.get_cmdline_user_args()
	return ("--smoke-test" in args) or ("--verify-coop" in args)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		high_score = int(cfg.get_value("stats", "high_score", 0))
		best_combo = int(cfg.get_value("stats", "best_combo", 0))
		crt_enabled = bool(cfg.get_value("settings", "crt_enabled", true))
		shake_intensity = float(cfg.get_value("settings", "shake_intensity", 1.0))
		hitstop_enabled = bool(cfg.get_value("settings", "hitstop_enabled", true))
		rumble_enabled = bool(cfg.get_value("settings", "rumble_enabled", true))
		aim_assist = bool(cfg.get_value("settings", "aim_assist", true))
		audio_pack = str(cfg.get_value("settings", "audio_pack", "deluxe"))
		sfx_volume = float(cfg.get_value("settings", "sfx_volume", 1.0))
		music_volume = float(cfg.get_value("settings", "music_volume", 0.8))
		var saved_lore: Array = cfg.get_value("stats", "discovered_lore", [])
		for lid in saved_lore:
			discovered_lore[str(lid)] = true
		if cfg.has_section("campaign_checkpoint"):
			var cp_weapons: Array[String] = []
			for w in cfg.get_value("campaign_checkpoint", "unlocked_weapons", ["pistol"]):
				cp_weapons.append(str(w))
			var cp_upgs: Array[String] = []
			for u in cfg.get_value("campaign_checkpoint", "upgrades", []):
				cp_upgs.append(str(u))
			campaign_checkpoint = {
				"stage_index": int(cfg.get_value("campaign_checkpoint", "stage_index", 0)),
				"stage_code": str(cfg.get_value("campaign_checkpoint", "stage_code", "ACT 1")),
				"stage_name": str(cfg.get_value("campaign_checkpoint", "stage_name", str(STAGES[0]["name"]))),
				"score": int(cfg.get_value("campaign_checkpoint", "score", 0)),
				"bananas": int(cfg.get_value("campaign_checkpoint", "bananas", 0)),
				"lives": int(cfg.get_value("campaign_checkpoint", "lives", 3)),
				"total_kills": int(cfg.get_value("campaign_checkpoint", "total_kills", 0)),
				"unlocked_weapons": cp_weapons,
				"upgrades": cp_upgs,
			}


func _save_data() -> void:
	if _should_skip_disk_save():
		return
	if not save_path.begins_with("user://"):
		var dir_path := save_path.get_base_dir()
		if dir_path != "":
			DirAccess.make_dir_recursive_absolute(dir_path)
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "high_score", high_score)
	cfg.set_value("stats", "best_combo", best_combo)
	cfg.set_value("stats", "discovered_lore", discovered_lore.keys())
	cfg.set_value("settings", "crt_enabled", crt_enabled)
	cfg.set_value("settings", "shake_intensity", shake_intensity)
	cfg.set_value("settings", "hitstop_enabled", hitstop_enabled)
	cfg.set_value("settings", "rumble_enabled", rumble_enabled)
	cfg.set_value("settings", "aim_assist", aim_assist)
	cfg.set_value("settings", "audio_pack", audio_pack)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	if not campaign_checkpoint.is_empty():
		cfg.set_value("campaign_checkpoint", "stage_index", int(campaign_checkpoint.get("stage_index", 0)))
		cfg.set_value("campaign_checkpoint", "stage_code", str(campaign_checkpoint.get("stage_code", "ACT 1")))
		cfg.set_value("campaign_checkpoint", "stage_name", str(campaign_checkpoint.get("stage_name", "")))
		cfg.set_value("campaign_checkpoint", "score", int(campaign_checkpoint.get("score", 0)))
		cfg.set_value("campaign_checkpoint", "bananas", int(campaign_checkpoint.get("bananas", 0)))
		cfg.set_value("campaign_checkpoint", "lives", int(campaign_checkpoint.get("lives", 3)))
		cfg.set_value("campaign_checkpoint", "total_kills", int(campaign_checkpoint.get("total_kills", 0)))
		cfg.set_value("campaign_checkpoint", "unlocked_weapons", campaign_checkpoint.get("unlocked_weapons", ["pistol"]))
		cfg.set_value("campaign_checkpoint", "upgrades", campaign_checkpoint.get("upgrades", []))
	cfg.save(save_path)
