extends Node

## Dual audio engine:
## 1) Plays the authentic July 2000 mic-recorded WAVs (monkeydie, pistolshot, herohit, healthup)
## 2) Real-time procedural synth SFX layers + 4-track adaptive Chiptune-Punk OST via AudioStreamGenerator

var sfx_enabled: bool = true
var music_enabled: bool = true
var _is_dummy_driver: bool = false

var _wavs: Dictionary = {}
var _deluxe_sfx: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

# Synth SFX player (generates punchy one-shots into short PCM buffers cached in memory)
var _synth_cache: Dictionary = {}

# Procedural Music sequencer
var _music_player: AudioStreamPlayer
var _music_playback: AudioStreamGeneratorPlayback
var _current_track: String = "none"
var _music_sample_rate: float = 22050.0
var _phase_lead: float = 0.0
var _phase_bass: float = 0.0
var _phase_arp: float = 0.0
var _music_beat_pos: float = 0.0
var _sample_counter: int = 0
var _rng := RandomNumberGenerator.new()

const TRACKS: Dictionary = {
	"menu": {
		"bpm": 124.0,
		"bass": [45, 0, 45, 48, 50, 0, 48, 43, 45, 0, 45, 52, 50, 48, 43, 40],
		"lead": [69, 0, 72, 74, 76, 0, 74, 72, 69, 72, 76, 79, 76, 74, 72, 0],
		"arp":  [57, 60, 64, 69],
	},
	"jungle": {
		"bpm": 140.0,
		"bass": [40, 40, 43, 40, 45, 0, 47, 45, 43, 43, 40, 38, 40, 43, 45, 47],
		"lead": [64, 0, 67, 69, 71, 69, 67, 64, 67, 71, 74, 71, 69, 67, 64, 0],
		"arp":  [52, 55, 59, 64],
	},
	"factory": {
		"bpm": 148.0,
		"bass": [38, 38, 38, 41, 38, 45, 43, 41, 36, 36, 36, 38, 41, 43, 45, 43],
		"lead": [62, 65, 69, 65, 70, 69, 65, 62, 60, 62, 65, 69, 74, 72, 69, 65],
		"arp":  [50, 53, 57, 62],
	},
	"elevator": {
		"bpm": 96.0,
		"bass": [41, 0, 41, 45, 48, 0, 45, 48, 43, 0, 43, 47, 50, 0, 48, 43],
		"lead": [65, 69, 72, 76, 72, 69, 65, 0, 67, 71, 74, 77, 74, 71, 67, 0],
		"arp":  [53, 57, 60, 64],
	},
	"boss": {
		"bpm": 166.0,
		"bass": [36, 36, 39, 36, 42, 36, 43, 42, 39, 36, 39, 42, 43, 42, 39, 34],
		"lead": [72, 75, 78, 75, 79, 78, 75, 72, 74, 77, 81, 79, 78, 75, 74, 72],
		"arp":  [48, 51, 54, 60],
	},
}


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_dummy_driver = AudioServer.get_driver_name() == "Dummy"

	# Load the 4 original July 2000 DigiPen camp WAVs!
	var paths := {
		"monkeydie": "res://assets/sfx/monkeydie.wav",
		"pistolshot": "res://assets/sfx/pistolshot.wav",
		"herohit": "res://assets/sfx/herohit.wav",
		"healthup": "res://assets/sfx/healthup.wav",
	}
	for k in paths:
		if ResourceLoader.exists(paths[k]):
			_wavs[k] = load(paths[k])

	# Optional ElevenLabs 2026+ Deluxe SFX pack (auto-detected from res://assets/sfx_deluxe/)
	for cue in ["pistol", "shotgun", "minigun", "lasergun", "monkey_die", "hero_hit", "health_up", "wheelie_dash", "banana_parry", "banana_pickup", "explosion", "boss_roar", "unlock"]:
		for ext in ["mp3", "wav", "ogg"]:
			var p := "res://assets/sfx_deluxe/%s.%s" % [cue, ext]
			if ResourceLoader.exists(p):
				_deluxe_sfx[cue] = load(p)
				break

	GameData.settings_changed.connect(_apply_volumes)

	# Create audio pool for overlapping arcade SFX
	for i in range(18):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

	# Pre-synthesize crisp 2026 arcade SFX layers
	_build_synth_sfx()

	# Setup real-time procedural music generator
	_music_player = AudioStreamPlayer.new()
	_music_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _music_sample_rate
	gen.buffer_length = 0.14
	_music_player.stream = gen
	_music_player.volume_db = _music_db()
	add_child(_music_player)


func _exit_tree() -> void:
	if GameData.settings_changed.is_connected(_apply_volumes):
		GameData.settings_changed.disconnect(_apply_volumes)
	_current_track = "none"
	_music_playback = null
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	_music_player = null
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_pool.clear()
	_synth_cache.clear()
	_wavs.clear()
	_deluxe_sfx.clear()


func _apply_volumes() -> void:
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.volume_db = _music_db()


func _music_db() -> float:
	if GameData.music_volume <= 0.01:
		return -80.0
	return linear_to_db(GameData.music_volume) - 12.0


func _sfx_db(base_db: float) -> float:
	if GameData.sfx_volume <= 0.01:
		return -80.0
	return base_db + linear_to_db(GameData.sfx_volume)


func has_deluxe_pack() -> bool:
	return not _deluxe_sfx.is_empty()


func _play_deluxe(cue: String, pitch_min: float = 0.94, pitch_max: float = 1.06, vol_db: float = -3.0) -> bool:
	if GameData.audio_pack != "deluxe" or not _deluxe_sfx.has(cue):
		return false
	if not sfx_enabled or GameData.sfx_volume <= 0.01:
		return true
	var p := _next_player()
	p.stream = _deluxe_sfx[cue]
	p.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	p.volume_db = _sfx_db(vol_db)
	if not _is_dummy_driver:
		p.play()
	return true


func _process(_delta: float) -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return
	if _is_dummy_driver:
		return
	if not music_enabled or GameData.music_volume <= 0.01 or _current_track == "none" or not TRACKS.has(_current_track):
		if _music_player.playing:
			_music_player.stop()
			_music_playback = null
		return
	if not _music_player.playing:
		_music_player.play()
		_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _music_playback != null:
		_fill_music_buffer()


func play_music(track_name: String) -> void:
	if track_name == _current_track:
		return
	_current_track = track_name
	_music_beat_pos = 0.0
	if track_name == "none" and _music_player != null and is_instance_valid(_music_player) and _music_player.playing:
		_music_player.stop()
		_music_playback = null


func toggle_music() -> bool:
	music_enabled = not music_enabled
	if not music_enabled and _music_player != null and is_instance_valid(_music_player) and _music_player.playing:
		_music_player.stop()
		_music_playback = null
	return music_enabled


func toggle_sfx() -> bool:
	sfx_enabled = not sfx_enabled
	return sfx_enabled


func play_wav(key: String, pitch_min: float = 0.94, pitch_max: float = 1.06, vol_db: float = -3.0) -> void:
	if not sfx_enabled or GameData.sfx_volume <= 0.01 or not _wavs.has(key):
		return
	var p := _next_player()
	p.stream = _wavs[key]
	p.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	p.volume_db = _sfx_db(vol_db)
	if not _is_dummy_driver:
		p.play()


func play_synth(key: String, pitch_min: float = 0.95, pitch_max: float = 1.05, vol_db: float = -6.0) -> void:
	if not sfx_enabled or GameData.sfx_volume <= 0.01:
		return
	# Route to ElevenLabs Deluxe SFX automatically when installed & Deluxe audio pack is active!
	var deluxe_map := {
		"dash": "wheelie_dash",
		"banana": "banana_pickup",
		"banana_parry": "banana_parry",
		"explosion": "explosion",
		"boss_roar": "boss_roar",
		"unlock": "unlock",
	}
	if deluxe_map.has(key) and _play_deluxe(deluxe_map[key], pitch_min, pitch_max, vol_db + 2.0):
		return
	if not _synth_cache.has(key):
		return
	var p := _next_player()
	p.stream = _synth_cache[key]
	p.pitch_scale = _rng.randf_range(pitch_min, pitch_max)
	p.volume_db = _sfx_db(vol_db)
	if not _is_dummy_driver:
		p.play()


func play_weapon_fire(weapon_id: String) -> void:
	if _play_deluxe(weapon_id, 0.94, 1.08, -3.5):
		return
	match weapon_id:
		"pistol":
			play_wav("pistolshot", 0.95, 1.12, -4.0)
			if GameData.audio_pack == "deluxe":
				play_synth("punch", 0.95, 1.1, -10.0)
		"shotgun":
			play_wav("pistolshot", 0.58, 0.68, -1.0)
			play_synth("shotgun", 0.92, 1.08, -4.0)
		"minigun":
			play_wav("pistolshot", 1.25, 1.48, -9.0)
			play_synth("punch", 1.25, 1.45, -12.0)
		"lasergun":
			play_synth("laser", 0.94, 1.08, -5.0)


func play_monkey_die(classic: bool = false) -> void:
	if classic or GameData.audio_pack == "classic_2000":
		play_wav("monkeydie", 1.0 if classic else 0.88, 1.0 if classic else 1.18, -2.5)
		return
	if _play_deluxe("monkey_die", 0.9, 1.15, -3.0):
		return
	play_wav("monkeydie", 0.86, 1.22, -3.5)
	play_synth("splat", 0.9, 1.2, -10.0)


func play_hero_hit(classic: bool = false) -> void:
	if classic or GameData.audio_pack == "classic_2000":
		play_wav("herohit", 1.0 if classic else 0.94, 1.0 if classic else 1.06, -2.0)
		return
	if _play_deluxe("hero_hit", 0.94, 1.06, -2.0):
		return
	play_wav("herohit", 0.92, 1.08, -2.0)
	play_synth("explosion", 0.7, 0.85, -10.0)


func play_health_up() -> void:
	if _play_deluxe("health_up", 0.98, 1.05, -2.0):
		return
	# The lost July 2000 healthup.wav — finally heard after 26 years!
	play_wav("healthup", 0.98, 1.05, -2.0)


func _next_player() -> AudioStreamPlayer:
	var p := _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	return p


func _build_synth_sfx() -> void:
	_synth_cache["punch"] = _make_pcm(0.09, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 2.2)
		var freq := lerpf(220.0, 55.0, t / dur)
		return (sin(TAU * freq * t) * 0.75 + _rng.randf_range(-0.35, 0.35)) * env
	)
	_synth_cache["shotgun"] = _make_pcm(0.24, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 1.8)
		var boom := sin(TAU * lerpf(150.0, 32.0, t / dur) * t) * 0.75
		var crack := _rng.randf_range(-1.0, 1.0) * pow(1.0 - t / dur, 1.4) * 0.7
		return clampf(boom + crack, -1.0, 1.0) * env
	)
	_synth_cache["laser"] = _make_pcm(0.18, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 1.5)
		var freq := lerpf(1450.0, 260.0, t / dur)
		var sq := 1.0 if sin(TAU * freq * t) >= 0.0 else -1.0
		var saw := fmod(freq * 0.5 * t, 1.0) * 2.0 - 1.0
		return (sq * 0.45 + saw * 0.35) * env
	)
	_synth_cache["explosion"] = _make_pcm(0.38, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 1.6)
		var sub := sin(TAU * lerpf(110.0, 24.0, t / dur) * t)
		var noise := _rng.randf_range(-1.0, 1.0)
		return clampf(sub * 0.6 + noise * 0.65, -1.0, 1.0) * env
	)
	_synth_cache["splat"] = _make_pcm(0.12, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 2.0)
		var f := lerpf(420.0, 95.0, t / dur)
		return (sin(TAU * f * t) * 0.5 + _rng.randf_range(-0.5, 0.5)) * env
	)
	_synth_cache["dash"] = _make_pcm(0.15, func(t: float, dur: float) -> float:
		var env := sin(PI * (t / dur))
		var f := lerpf(190.0, 620.0, t / dur)
		return (sin(TAU * f * t) * 0.45 + _rng.randf_range(-0.4, 0.4)) * env
	)
	_synth_cache["banana"] = _make_pcm(0.16, func(t: float, dur: float) -> float:
		var env := 1.0 - t / dur
		var f := 587.0 if t < dur * 0.5 else 880.0
		return (1.0 if sin(TAU * f * t) >= 0.0 else -1.0) * 0.35 * env
	)
	# A falling whistle distinguishes an expired toss from the rising return.
	_synth_cache["near_miss"] = _make_pcm(0.15, func(t: float, dur: float) -> float:
		return sin(TAU * (760.0 - 1500.0 * t) * t) * sin(PI * t / dur) * 0.31
	)
	# Two short impacts for a stamp, distinct from the sustained motor chord.
	_synth_cache["stamp"] = _make_pcm(0.22, func(t: float, _dur: float) -> float:
		var strike := t if t < 0.11 else t - 0.11
		var hz := 146.0 if t < 0.11 else 220.0
		return (sin(TAU * hz * strike) + 0.35 * sin(TAU * 1350 * strike)) * exp(-39 * strike) * 0.6
	)
	_synth_cache["banana_parry"] = _make_pcm(0.18, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 1.4)
		var f := 740.0 if t < dur * 0.35 else (1108.73 if t < dur * 0.7 else 1480.0)
		var ping := sin(TAU * f * t) * 0.6
		var edge := (1.0 if sin(TAU * f * 1.5 * t) >= 0.0 else -1.0) * 0.25
		return clampf(ping + edge, -1.0, 1.0) * env
	)
	_synth_cache["unlock"] = _make_pcm(0.36, func(t: float, dur: float) -> float:
		var env := 1.0 - (t / dur) * 0.7
		var step := int((t / dur) * 4.0)
		var notes := [523.25, 659.25, 783.99, 1046.5]
		var f: float = notes[mini(step, 3)]
		return (1.0 if sin(TAU * f * t) >= 0.0 else -1.0) * 0.35 * env
	)
	_synth_cache["boss_roar"] = _make_pcm(0.55, func(t: float, dur: float) -> float:
		var env := sin(PI * pow(t / dur, 0.6))
		var f := lerpf(195.0, 68.0, t / dur) + sin(TAU * 22.0 * t) * 18.0
		var saw := fmod(f * t, 1.0) * 2.0 - 1.0
		return clampf(saw * 0.65 + _rng.randf_range(-0.35, 0.35), -1.0, 1.0) * env
	)
	_synth_cache["reply"] = _make_pcm(0.22, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 1.35)
		var f := 587.33 if t < 0.095 else 880.0
		return sin(TAU * f * t) * 0.55 * env
	)
	_synth_cache["chirp"] = _make_pcm(0.08, func(t: float, dur: float) -> float:
		var env := pow(1.0 - t / dur, 1.6)
		var f := lerpf(1180.0, 720.0, t / dur)
		return clampf(sin(TAU * f * t) * 0.48 + _rng.randf_range(-0.22, 0.22), -1.0, 1.0) * env
	)
	_synth_cache["sputter"] = _make_pcm(0.11, func(t: float, dur: float) -> float:
		var env := sin(PI * (t / dur))
		var f := lerpf(165.0, 88.0, t / dur)
		var pulse := 1.0 if sin(TAU * 36.0 * t) >= 0.0 else 0.3
		return clampf((sin(TAU * f * t) * 0.4 + _rng.randf_range(-0.45, 0.45)) * pulse, -1.0, 1.0) * env
	)


func _make_pcm(duration: float, sample_fn: Callable) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var v := clampf(float(sample_fn.call(t, duration)), -1.0, 1.0)
		var s := int(v * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _midi_to_hz(note: int) -> float:
	if note <= 0:
		return 0.0
	return 440.0 * pow(2.0, (float(note) - 69.0) / 12.0)


func _advance_music_beat(bpm: float) -> void:
	_music_beat_pos += (bpm / 60.0 * 4.0) / _music_sample_rate
	if _music_beat_pos >= 16.0:
		_music_beat_pos -= 16.0


func _fill_music_buffer() -> void:
	var frames := _music_playback.get_frames_available()
	if frames <= 0:
		return
	var tr: Dictionary = TRACKS[_current_track]
	var bpm: float = tr["bpm"]
	# Boost tempo slightly when player combo is on fire!
	if GameData.combo >= 10:
		bpm *= 1.06
	var bass_seq: Array = tr["bass"]
	var lead_seq: Array = tr["lead"]
	var arp_seq: Array = tr["arp"]

	for _i in range(frames):
		var step_idx := int(floor(_music_beat_pos)) % 16
		var sub_pos := fposmod(_music_beat_pos, 1.0)
		var env := pow(1.0 - sub_pos, 1.25)

		# Driving synth bass (sawtooth)
		var bass_hz := _midi_to_hz(int(bass_seq[step_idx]))
		var bass_s := 0.0
		if bass_hz > 0.0:
			_phase_bass = fmod(_phase_bass + bass_hz / _music_sample_rate, 1.0)
			bass_s = (_phase_bass * 2.0 - 1.0) * 0.28 * (0.35 + 0.65 * env)

		# Square-wave arcade lead
		var lead_hz := _midi_to_hz(int(lead_seq[step_idx]))
		var lead_s := 0.0
		if lead_hz > 0.0:
			_phase_lead = fmod(_phase_lead + lead_hz / _music_sample_rate, 1.0)
			lead_s = (1.0 if _phase_lead < 0.35 else -1.0) * 0.16 * env

		# Fast 32nd-note shimmer arpeggio
		var arp_idx: int = int(floor(_music_beat_pos * 2.0)) % arp_seq.size()
		var arp_hz := _midi_to_hz(int(arp_seq[arp_idx]))
		_phase_arp = fmod(_phase_arp + arp_hz / _music_sample_rate, 1.0)
		var arp_s := (1.0 if _phase_arp < 0.5 else -1.0) * 0.06 * (0.4 + 0.6 * env)

		# Punchy kick & hi-hat drums
		var drum_s := 0.0
		if step_idx % 4 == 0 and sub_pos < 0.35:
			var kf := lerpf(135.0, 42.0, sub_pos / 0.35)
			drum_s += sin(TAU * kf * sub_pos * 0.12) * (1.0 - sub_pos / 0.35) * 0.38
		if step_idx % 4 == 2 and sub_pos < 0.25:
			drum_s += _rng.randf_range(-1.0, 1.0) * (1.0 - sub_pos / 0.25) * 0.22
		elif step_idx % 2 == 1 and sub_pos < 0.1:
			drum_s += _rng.randf_range(-1.0, 1.0) * (1.0 - sub_pos / 0.1) * 0.09
		if (GameData.combo >= 6 or _current_track == "boss") and step_idx % 2 == 1 and sub_pos < 0.18:
			drum_s += sin(TAU * 980.0 * sub_pos) * (1.0 - sub_pos / 0.18) * 0.08

		var mix := clampf(bass_s + lead_s + arp_s + drum_s, -0.95, 0.95)
		_music_playback.push_frame(Vector2(mix, mix))
		_advance_music_beat(bpm)
		_sample_counter += 1
