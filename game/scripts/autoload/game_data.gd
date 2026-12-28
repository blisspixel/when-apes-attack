extends Node

## Central game state, weapon definitions (from Nick Seal's July 2000 weapons.cpp),
## 6-Act Alien Monkey Planet campaign data, upgrades, and persistent high scores.

signal stats_changed
signal weapon_changed(weapon_id: String)
signal combo_changed(combo: int, rank: String)
signal andrew_mode_triggered
signal settings_changed
signal input_device_changed(is_gamepad: bool)

const Scheme := preload("res://scripts/autoload/control_scheme.gd")
const SAVE_FORMAT := 1
const Guard := preload("res://scripts/autoload/save_guard.gd")
const WEAPON_ORDER: Array[String] = ["pistol", "shotgun", "minigun", "lasergun"]

const WEAPONS: Dictionary = {
	"pistol": {
		"id": "pistol",
		"key": 1,
		"name": "PISTOL '101'",
		"desc": "Single shots. Unlimited ammo. Shoot a banana to send it back.",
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
		"desc": "Six pellets in a wide spread. Fire down to boost your jump.",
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
		"desc": "Hold to fire up to 300 rounds. Recoil rolls you backwards.",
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
		"desc": "A straight beam hits every ape in its path.",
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
		"desc": "Defeated apes damage nearby enemies.",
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
		"lore": "By the waterfall, two palm fronds dip. A third dips back.",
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
		"lore": "Every bend in a tree is an address. Check the shotgun crate.",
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
		"lore": "Past the tooth-shaped tower, the tram stops at Fig's orange bench.",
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
		"lore": "Lou clocked in here in July 2000. Break all three power cores.",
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
		"lore": "Those lights below are couriers on Turbo's old routes.",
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
		"music": "elevator",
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
		"lore": "One tree, no bench. The King wants you to sign for it anyway.",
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
		"text": "Nick Seal's weapons.cpp, packed with three boxes of orange slats. One of the labels says Last Tree. The other two just say UP.",
	},
	"lore_future": {
		"title": "LOG 03 · NEO-SIMIAN ARCHITECTURE",
		"text": "All these doors have the shape of a tree back in the forest. Found an orange bench exactly like the one on Fig's shipping label.",
	},
	"lore_plant": {
		"title": "LOG 04 · BANANALATOR 336 MANUAL",
		"text": "The roller signs for everything. Mail, freight, the night shift. Dot says the King once signed for his own reflection.",
	},
	"lore_elevator": {
		"title": "LOG 05 · ORBITAL SHAFT DISPATCH",
		"text": "Knock twice at the last tree. If you hear one knock back, Fig is home. If you hear cheering, the Cup has already started.",
	},
}

# Persistent / 2026+ QoL settings
var crt_enabled: bool = true
var controls := Scheme.new()
var hit_flash := true
var stick_profile := 1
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
var endless_wave: int = 1
var endless_overclock_waves: int = 0
var coop_mode: bool = false
var discovered_lore: Dictionary = {}
var practice_mode: bool:
	get: return not _before_practice.is_empty()

# Deterministic RNG & isolated save-path / local modern campaign checkpoint
var deterministic_seed_enabled: bool = false
var deterministic_seed: int = 0
var _before_practice: Dictionary = {}
var _subseed_counter: int = 0
var save_path: String = SAVE_PATH
var last_save_load_status: String = "fresh"
var highest_unlocked_stage: int = 0
var cleared_stages: Array[int] = []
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

# Per-act telemetry for Scrap Shop receipt (in-memory only; never written to save file)
var act_elapsed: float = 0.0
var act_parries: int = 0
var act_close_calls: int = 0
var act_sockets: int = 0
var act_team_assists: int = 0
# Latest Canopy Rally Benchmark report (in-memory only; never written to save file)
var last_benchmark: Dictionary = {}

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


func save_pad_settings(profile: int, hover_modes: Array) -> bool:
	var previous := stick_profile
	var modes := controls.toggle.duplicate()
	stick_profile = profile
	controls.toggle.assign(hover_modes)
	if not _save_data():
		stick_profile = previous
		controls.toggle.assign(modes)
		return false
	controls.clear()
	settings_changed.emit()
	return true


func _process(delta: float) -> void:
	if combo > 0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
			combo_changed.emit(0, get_style_rank())


# Practice borrows the campaign controller for a single act. Keep the live
# inventory too, including ammo counts that the checkpoint format omits.
func begin_practice(index: int) -> void:
	for key in [
		"stage_index", "score", "bananas", "total_kills", "stage_kills", "lives",
		"max_health", "health", "p2_health", "combo", "combo_timer", "active_weapon",
		"weapons", "owned_upgrades", "endless_mode", "coop_mode", "andrew_mode",
		"endless_wave", "endless_overclock_waves", "act_elapsed", "act_parries",
		"act_close_calls", "act_sockets", "act_team_assists",
		"_subseed_counter",
	]:
		_before_practice[key] = get(key)
	owned_upgrades = {}
	reset_run(index)


func end_practice() -> void:
	for key in _before_practice:
		set(key, _before_practice[key])
	_before_practice.clear()


func compute_act_rank(elapsed: float, parries: int, close_calls: int, sockets: int, assists: int) -> String:
	var time_pts := 4 if (elapsed > 0.0 and elapsed <= 75.0) else (2 if elapsed <= 120.0 else 0)
	var pts := parries * 2 + close_calls * 2 + sockets * 4 + assists * 3 + time_pts
	if pts >= 9:
		return "S"
	if pts >= 5:
		return "A"
	if pts >= 2:
		return "B"
	return "C"


func reset_act_metrics() -> void:
	act_elapsed = 0.0
	act_parries = 0
	act_close_calls = 0
	act_sockets = 0
	act_team_assists = 0


func reset_run(start_stage: int = 0, is_endless: bool = false, is_coop: bool = false) -> void:
	reset_act_metrics()
	if deterministic_seed_enabled:
		_subseed_counter = 0
		seed(deterministic_seed ^ (start_stage * 2654435761))
	endless_mode = is_endless
	endless_wave = 1
	endless_overclock_waves = 0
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
	if not practice_mode and not discovered_lore.get(lore_id, false):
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


func refund_upgrade(upgrade_id: String, restore_hp: int, restore_p2_hp: int) -> bool:
	if not has_upgrade(upgrade_id):
		return false
	for upg in UPGRADES:
		if upg["id"] == upgrade_id:
			bananas += int(upg["cost"])
			owned_upgrades.erase(upgrade_id)
			if upgrade_id == "kevlar_chair":
				max_health = maxi(100, max_health - 40)
				health = clampi(restore_hp, 1, max_health)
				p2_health = clampi(restore_p2_hp, 1, max_health)
			stats_changed.emit()
			return true
	return false


func add_kill(base_points: int = 100) -> int:
	total_kills += 1
	stage_kills += 1
	combo += 1
	combo_timer = 3.6
	if not practice_mode and combo > best_combo:
		best_combo = combo
	var mult := get_combo_multiplier()
	var gained := int(base_points * mult)
	score += gained
	if not practice_mode and score > high_score:
		high_score = score
		_save_data()
	combo_changed.emit(combo, get_style_rank())
	stats_changed.emit()
	return gained


func add_score(points: int) -> void:
	score += points
	if not practice_mode and score > high_score:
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


func _set_road_checkpoint(checkpoint: Dictionary) -> void:
	checkpoint["stage_code"] = "RALLY"
	checkpoint["stage_name"] = "ROYAL FREIGHT ROAD"
	checkpoint["on_road"] = true


func save_campaign_checkpoint(on_road := false) -> void:
	if endless_mode or practice_mode:
		return
	var st := get_current_stage()
	highest_unlocked_stage = maxi(highest_unlocked_stage, clampi(stage_index, 0, STAGES.size() - 1))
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
	if on_road and stage_index == 1:
		_set_road_checkpoint(campaign_checkpoint)
	_save_data()


func mark_stage_cleared(completed_stage_idx: int) -> void:
	if endless_mode or practice_mode:
		return
	var clamped_idx := clampi(completed_stage_idx, 0, STAGES.size() - 1)
	if not (clamped_idx in cleared_stages):
		cleared_stages.append(clamped_idx)
		cleared_stages.sort()
	var next_unlock := mini(STAGES.size() - 1, clamped_idx + 1)
	highest_unlocked_stage = maxi(highest_unlocked_stage, next_unlock)
	_save_data()


func is_stage_cleared_persisted(idx: int) -> bool:
	return idx in cleared_stages


func is_stage_unlocked_persisted(idx: int) -> bool:
	return idx <= highest_unlocked_stage


func has_resumable_checkpoint() -> bool:
	if campaign_checkpoint.is_empty():
		return false
	return int(campaign_checkpoint.get("stage_index", 0)) > 0


func resume_campaign_checkpoint(together := false) -> int:
	if campaign_checkpoint.is_empty():
		reset_run(0, false, false)
		return 0
	var cp_stage := clampi(int(campaign_checkpoint.get("stage_index", 0)), 0, STAGES.size() - 1)
	reset_run(cp_stage, false, together)
	score = maxi(0, int(campaign_checkpoint.get("score", 0)))
	bananas = maxi(0, int(campaign_checkpoint.get("bananas", 0)))
	lives = maxi(1, int(campaign_checkpoint.get("lives", 3)))
	total_kills = maxi(0, int(campaign_checkpoint.get("total_kills", 0)))
	owned_upgrades.clear()
	max_health = 100
	var cp_upgs = campaign_checkpoint.get("upgrades", [])
	if cp_upgs is Array:
		for u in cp_upgs:
			var uid := str(u)
			if _is_valid_upgrade_id(uid):
				owned_upgrades[uid] = true
				if uid == "kevlar_chair":
					max_health += 40
	health = max_health
	p2_health = max_health
	var cp_weapons = campaign_checkpoint.get("unlocked_weapons", ["pistol"])
	if cp_weapons is Array:
		for w in cp_weapons:
			var wid := str(w)
			if weapons.has(wid):
				weapons[wid]["have"] = true
				if int(weapons[wid]["ammo"]) <= 0:
					weapons[wid]["ammo"] = int(WEAPONS[wid]["max_ammo"])
	stats_changed.emit()
	weapon_changed.emit(active_weapon)
	return cp_stage


func snapshot_persisted_campaign_state() -> Dictionary:
	var cleared_copy: Array[int] = []
	for idx in cleared_stages:
		cleared_copy.append(int(idx))
	cleared_copy.sort()
	var lore_keys: Array[String] = []
	for lid in discovered_lore.keys():
		if bool(discovered_lore[lid]):
			lore_keys.append(str(lid))
	lore_keys.sort()
	return {
		"high_score": high_score,
		"best_combo": best_combo,
		"highest_unlocked_stage": highest_unlocked_stage,
		"cleared_stages": cleared_copy,
		"discovered_lore": lore_keys,
		"campaign_checkpoint": campaign_checkpoint.duplicate(true),
	}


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
	var cleared_copy: Array[int] = []
	for idx in cleared_stages:
		cleared_copy.append(int(idx))
	cleared_copy.sort()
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
		"highest_unlocked_stage": highest_unlocked_stage,
		"cleared_stages": cleared_copy,
		"campaign_checkpoint": campaign_checkpoint.duplicate(true),
	}


func _is_valid_upgrade_id(uid: String) -> bool:
	for upg in UPGRADES:
		if str(upg["id"]) == uid:
			return true
	return false


func is_player_save() -> bool:
	return Guard.profile(save_path) or not Guard.writable_save(save_path)


func _should_skip_disk_save() -> bool:
	if not is_player_save():
		return false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verify-") or arg in ["--smoke-test", "--capture-screenshots"]:
			return true
	return false


func parse_save_from_path(path: String) -> Dictionary:
	var out := {
		"status": "missing",
		"controls": ConfigFile.new(),
		"high_score": 0,
		"best_combo": 0,
		"crt_enabled": true,
		"stick_profile": 1,
		"hit_flash": true,
		"shake_intensity": 1.0,
		"hitstop_enabled": true,
		"rumble_enabled": true,
		"aim_assist": true,
		"audio_pack": "deluxe",
		"sfx_volume": 1.0,
		"music_volume": 0.8,
		"discovered_lore": {},
		"highest_unlocked_stage": 0,
		"cleared_stages": [] as Array[int],
		"campaign_checkpoint": {},
		"sanitized_fields": [] as Array[String],
	}
	if path == "" or not Guard.direct_path(path) or not FileAccess.file_exists(path):
		return out

	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		out["status"] = "unreadable"
		return out
	if f.get_length() > Guard.LIMIT:
		f.close()
		out["status"] = "corrupt_size"
		return out
	var bytes := f.get_buffer(f.get_length())
	f.close()
	if 0 in bytes:
		out["status"] = "corrupt_syntax"
		return out
	var raw_text := bytes.get_string_from_utf8()
	if raw_text.strip_edges() == "":
		out["status"] = "corrupt_empty"
		return out
	# A newer writer may also introduce syntax we cannot parse. Read the leading
	# format line before the restricted INI check so we never rotate over it.
	var header := RegEx.create_from_string(r"^\s*\[format\]\s*version\s*=\s*([0-9]+)\s*(?:\n|$)")
	var found := header.search(raw_text)
	if found and (found.get_string(1).length() > 9 or int(found.get_string(1)) > SAVE_FORMAT):
		out["status"] = "unsupported_format"
		return out
	if not Guard.valid_ini(raw_text):
		out["status"] = "corrupt_syntax"
		return out

	var cfg := ConfigFile.new()
	if cfg.parse(raw_text) != OK:
		out["status"] = "corrupt_parse"
		return out

	var version: Variant = cfg.get_value("format", "version", 0)
	if not version is int or version < 0 or version > SAVE_FORMAT:
		out["status"] = "unsupported_format"
		return out
	if version == 1 and not is_same(cfg.get_value("footer", "complete", false), true):
		out["status"] = "corrupt_incomplete"
		return out
	out["controls"] = cfg
	var sanitized: Array[String] = out["sanitized_fields"]
	var raw_hs = cfg.get_value("stats", "high_score", 0)
	var hs_val := int(raw_hs) if Guard.number(raw_hs) else 0
	if hs_val < 0 or not Guard.number(raw_hs):
		sanitized.append("stats.high_score")
		hs_val = maxi(0, hs_val)
	out["high_score"] = hs_val

	var raw_bc = cfg.get_value("stats", "best_combo", 0)
	var bc_val := int(raw_bc) if Guard.number(raw_bc) else 0
	if bc_val < 0 or not Guard.number(raw_bc):
		sanitized.append("stats.best_combo")
		bc_val = maxi(0, bc_val)
	out["best_combo"] = bc_val

	var profile: Variant = cfg.get_value("settings", "stick_profile", 1)
	if profile is int and profile >= 0 and profile <= 2:
		out["stick_profile"] = profile
	else:
		sanitized.append("settings.stick_profile")
	for key in ["crt_enabled", "hitstop_enabled", "rumble_enabled", "aim_assist", "hit_flash"]:
		var setting: Variant = cfg.get_value("settings", key, true)
		if setting is bool:
			out[key] = setting
		else:
			sanitized.append("settings." + key)
	var raw_shake = cfg.get_value("settings", "shake_intensity", 1.0)
	var shake_val := float(raw_shake) if Guard.number(raw_shake) else 1.0
	if shake_val < 0.0 or shake_val > 1.0 or not Guard.number(raw_shake):
		sanitized.append("settings.shake_intensity")
		shake_val = clampf(shake_val, 0.0, 1.0)
	out["shake_intensity"] = shake_val

	var pack_val := str(cfg.get_value("settings", "audio_pack", "deluxe"))
	if pack_val != "deluxe" and pack_val != "classic_2000":
		sanitized.append("settings.audio_pack")
		pack_val = "deluxe"
	out["audio_pack"] = pack_val

	var raw_sfx = cfg.get_value("settings", "sfx_volume", 1.0)
	var sfx_val := float(raw_sfx) if Guard.number(raw_sfx) else 1.0
	if sfx_val < 0.0 or sfx_val > 1.0 or not Guard.number(raw_sfx):
		sanitized.append("settings.sfx_volume")
		sfx_val = clampf(sfx_val, 0.0, 1.0)
	out["sfx_volume"] = sfx_val

	var raw_mus = cfg.get_value("settings", "music_volume", 0.8)
	var mus_val := float(raw_mus) if Guard.number(raw_mus) else 0.8
	if mus_val < 0.0 or mus_val > 1.0 or not Guard.number(raw_mus):
		sanitized.append("settings.music_volume")
		mus_val = clampf(mus_val, 0.0, 1.0)
	out["music_volume"] = mus_val

	var lore_dict: Dictionary = {}
	var raw_lore = cfg.get_value("stats", "discovered_lore", [])
	if raw_lore is Array:
		for lid in raw_lore:
			var lid_str := str(lid)
			if LORE_LOGS.has(lid_str):
				lore_dict[lid_str] = true
	else:
		sanitized.append("stats.discovered_lore")
	out["discovered_lore"] = lore_dict

	var max_stage_idx := STAGES.size() - 1
	var cleared_list: Array[int] = []
	var highest_val := 0
	if cfg.has_section("campaign"):
		var raw_high = cfg.get_value("campaign", "highest_unlocked_stage", 0)
		if Guard.number(raw_high):
			var h_int := int(raw_high)
			if h_int < 0 or h_int > max_stage_idx:
				sanitized.append("campaign.highest_unlocked_stage")
			highest_val = clampi(h_int, 0, max_stage_idx)
		else:
			sanitized.append("campaign.highest_unlocked_stage")
		var raw_cleared = cfg.get_value("campaign", "cleared_stages", [])
		if raw_cleared is Array:
			for c_idx in raw_cleared:
				if Guard.number(c_idx):
					var ci := int(c_idx)
					if ci >= 0 and ci <= max_stage_idx and not (ci in cleared_list):
						cleared_list.append(ci)
					else:
						sanitized.append("campaign.cleared_stages")
				else:
					sanitized.append("campaign.cleared_stages")
			cleared_list.sort()
		else:
			sanitized.append("campaign.cleared_stages")

	if cfg.has_section("campaign_checkpoint"):
		var raw_cp_stage = cfg.get_value("campaign_checkpoint", "stage_index", 0)
		var cp_stage := 0
		if Guard.number(raw_cp_stage):
			var st_int := int(raw_cp_stage)
			if st_int < 0 or st_int > max_stage_idx:
				sanitized.append("campaign_checkpoint.stage_index")
			cp_stage = clampi(st_int, 0, max_stage_idx)
		else:
			sanitized.append("campaign_checkpoint.stage_index")

		var cp_weapons: Array[String] = []
		var raw_cp_w = cfg.get_value("campaign_checkpoint", "unlocked_weapons", ["pistol"])
		if raw_cp_w is Array:
			for w in raw_cp_w:
				var wid := str(w)
				if WEAPONS.has(wid) and not (wid in cp_weapons):
					cp_weapons.append(wid)
		else:
			sanitized.append("campaign_checkpoint.unlocked_weapons")
		if not ("pistol" in cp_weapons):
			cp_weapons.insert(0, "pistol")

		var cp_upgs: Array[String] = []
		var raw_cp_u = cfg.get_value("campaign_checkpoint", "upgrades", [])
		if raw_cp_u is Array:
			for u in raw_cp_u:
				var uid := str(u)
				if _is_valid_upgrade_id(uid) and not (uid in cp_upgs):
					cp_upgs.append(uid)
			cp_upgs.sort()
		else:
			sanitized.append("campaign_checkpoint.upgrades")

		var canonical_stage: Dictionary = STAGES[cp_stage]
		var cp_score := Guard.counter(cfg, "score", sanitized)
		var cp_bananas := Guard.counter(cfg, "bananas", sanitized)
		var cp_lives := Guard.counter(cfg, "lives", sanitized)
		var cp_kills := Guard.counter(cfg, "total_kills", sanitized)
		out["campaign_checkpoint"] = {
			"stage_index": cp_stage,
			"stage_code": str(canonical_stage["code"]),
			"stage_name": str(canonical_stage["name"]),
			"score": cp_score,
			"bananas": cp_bananas,
			"lives": cp_lives,
			"total_kills": cp_kills,
			"unlocked_weapons": cp_weapons,
			"upgrades": cp_upgs,
		}
		var road: Variant = cfg.get_value("campaign_checkpoint", "on_road", false)
		if cp_stage == 1 and road is bool and road:
			_set_road_checkpoint(out.campaign_checkpoint)
		# Backward compatibility with older saves that recorded a checkpoint without [campaign]
		highest_val = maxi(highest_val, cp_stage)
		if cp_stage > 0 and cleared_list.is_empty():
			for prev_idx in range(cp_stage):
				cleared_list.append(prev_idx)

	out["highest_unlocked_stage"] = highest_val
	out["cleared_stages"] = cleared_list
	out["status"] = "ok"
	return out


func _save_data() -> bool:
	if _should_skip_disk_save() or last_save_load_status == "unsupported_format":
		return false
	_ensure_parent_dir(save_path)
	var cfg := ConfigFile.new()
	cfg.set_value("format", "version", SAVE_FORMAT)
	controls.store(cfg)
	cfg.set_value("stats", "high_score", high_score)
	cfg.set_value("stats", "best_combo", best_combo)
	cfg.set_value("stats", "discovered_lore", discovered_lore.keys())
	cfg.set_value("settings", "crt_enabled", crt_enabled)
	cfg.set_value("settings", "hit_flash", hit_flash)
	cfg.set_value("settings", "stick_profile", stick_profile)
	cfg.set_value("settings", "shake_intensity", shake_intensity)
	cfg.set_value("settings", "hitstop_enabled", hitstop_enabled)
	cfg.set_value("settings", "rumble_enabled", rumble_enabled)
	cfg.set_value("settings", "aim_assist", aim_assist)
	cfg.set_value("settings", "audio_pack", audio_pack)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("campaign", "highest_unlocked_stage", highest_unlocked_stage)
	cfg.set_value("campaign", "cleared_stages", cleared_stages)
	if not campaign_checkpoint.is_empty():
		if campaign_checkpoint.get("on_road", false):
			cfg.set_value("campaign_checkpoint", "on_road", true)
		for key in ["stage_index", "score", "bananas", "lives", "total_kills"]:
			cfg.set_value("campaign_checkpoint", key, int(campaign_checkpoint.get(key, 0)))
		for key in ["stage_code", "stage_name"]:
			cfg.set_value("campaign_checkpoint", key, str(campaign_checkpoint.get(key, "")))
		for key in ["unlocked_weapons", "upgrades"]:
			cfg.set_value("campaign_checkpoint", key, campaign_checkpoint.get(key, []))
	cfg.set_value("footer", "complete", true)
	if not _replace_save(cfg):
		push_warning("Could not write the save. The previous checkpoint is still on disk.")
		return false
	return true


func _replace_save(cfg: ConfigFile) -> bool:
	# Verify the complete write before touching either recoverable copy.
	var temp := save_path + ".tmp"
	var backup := save_path + ".bak"
	if not Guard.writable_save(save_path) or not Guard.prepare_temp(temp):
		return false
	if cfg.save(temp) != OK or FileAccess.get_file_as_string(temp) != cfg.encode_to_text():
		DirAccess.remove_absolute(temp)
		return false
	var status: String = parse_save_from_path(save_path).status
	if status == "unsupported_format":
		DirAccess.remove_absolute(temp)
		return false
	var rotate := status == "ok"
	if rotate and DirAccess.rename_absolute(save_path, backup) != OK:
		DirAccess.remove_absolute(temp)
		return false
	if DirAccess.rename_absolute(temp, save_path) != OK:
		if rotate:
			DirAccess.rename_absolute(backup, save_path)
		DirAccess.remove_absolute(temp)
		return false
	return true


func _load_save() -> void:
	var parsed := parse_save_from_path(save_path)
	if (
		parsed.status not in ["ok", "unsupported_format"]
		and FileAccess.file_exists(save_path + ".bak")
	):
		parsed = parse_save_from_path(save_path + ".bak")
	last_save_load_status = str(parsed.get("status", "missing"))
	if last_save_load_status != "ok":
		return
	controls.restore(parsed.controls)
	high_score = int(parsed["high_score"])
	best_combo = int(parsed["best_combo"])
	crt_enabled = bool(parsed["crt_enabled"])
	hit_flash = parsed["hit_flash"]
	stick_profile = parsed["stick_profile"]
	shake_intensity = float(parsed["shake_intensity"])
	hitstop_enabled = bool(parsed["hitstop_enabled"])
	rumble_enabled = bool(parsed["rumble_enabled"])
	aim_assist = bool(parsed["aim_assist"])
	audio_pack = str(parsed["audio_pack"])
	sfx_volume = float(parsed["sfx_volume"])
	music_volume = float(parsed["music_volume"])
	discovered_lore = (parsed["discovered_lore"] as Dictionary).duplicate(true)
	highest_unlocked_stage = int(parsed["highest_unlocked_stage"])
	cleared_stages.clear()
	for idx in parsed["cleared_stages"]:
		cleared_stages.append(int(idx))
	campaign_checkpoint = (parsed["campaign_checkpoint"] as Dictionary).duplicate(true)


func _ensure_parent_dir(file_path: String) -> void:
	if file_path.begins_with("user://") or file_path.begins_with("res://"):
		return
	var dir_path := file_path.get_base_dir()
	if dir_path == "" or dir_path == ".":
		return
	if file_path.is_absolute_path():
		DirAccess.make_dir_recursive_absolute(dir_path)
	else:
		var cwd := DirAccess.open(".")
		if cwd != null:
			cwd.make_dir_recursive(dir_path)
