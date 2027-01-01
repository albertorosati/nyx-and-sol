extends Node

## Pre-computed procedural audio & calibrated Android haptics engine for Nyx & Sol.
## Zero-crackle AudioStreamWAV architecture: no per-frame audio buffer pushing.
## Safe across Desktop, Android GLES3, Web, and CI headless capture (--capture-native-screenshots).

const SFX_POOL_SIZE: int = 8
const PIANO_POOL_SIZE: int = 4

const ERA_1956_CUTOFF_HZ: float = 16000.0
const ERA_2056_CUTOFF_HZ: float = 5400.0
const ERA_SHIFT_DIP_HZ: float = 520.0

const ERA_1956_REV_WET: float = 0.075
const ERA_1956_REV_SIZE: float = 0.25
const ERA_1956_REV_DAMP: float = 0.72

const ERA_2056_REV_WET: float = 0.29
const ERA_2056_REV_SIZE: float = 0.62
const ERA_2056_REV_DAMP: float = 0.35

const SFX_1956_REV_SIZE: float = 0.22
const SFX_1956_REV_DAMP: float = 0.72
const SFX_1956_REV_WET: float = 0.12

const SFX_2056_REV_SIZE: float = 0.58
const SFX_2056_REV_DAMP: float = 0.42
const SFX_2056_REV_WET: float = 0.28

const AMBIENCE_TARGET_DB: float = -18.7
const AMBIENCE_SILENT_DB: float = -60.0

var is_muted: bool = false
var master_volume: float = 1.0
var music_volume: float = 0.72
var ambience_volume: float = 0.85
var sfx_volume: float = 0.85

var _headless_guard: bool = false
var _audio_started: bool = false
var _is_future: bool = false
var _current_room_id: String = "room1"
var _active_amb_key: String = ""
var _turntable_paused: bool = false

var _amb_bus_idx: int = -1
var _sfx_bus_idx: int = -1
var _music_bus_idx: int = -1
var _piano_bus_idx: int = -1
var _amb_lowpass: AudioEffectLowPassFilter = null
var _amb_reverb: AudioEffectReverb = null
var _sfx_reverb: AudioEffectReverb = null

const MUSIC_TARGET_DB: float = -18.5
const MUSIC_SILENT_DB: float = -60.0

var _amb_a: AudioStreamPlayer = null
var _amb_b: AudioStreamPlayer = null
var _amb_use_a: bool = true
var _amb_tween: Tween = null
var _music_past: AudioStreamPlayer = null
var _music_future: AudioStreamPlayer = null
var _music_tween: Tween = null
var _music_room_id: String = ""
var _era_tween: Tween = null
var _mute_tween: Tween = null
var _focus_tween: Tween = null
var _purr_tween: Tween = null
var _focus_paused: bool = false
var _dailies_master_fade: float = 1.0
var _web_cache_warmed: bool = false

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _piano_pool: Array[AudioStreamPlayer] = []
var _piano_cursor: int = 0
var _purr_player: AudioStreamPlayer = null
var _purring_active: bool = false
var _radio_player: AudioStreamPlayer = null
var _faucet_player: AudioStreamPlayer = null
var _radio_station: int = 0

var _wav_cache: Dictionary = {}
var _cooldowns: Dictionary = {}
var _last_fragile_break_ms: int = -10000
var _creak_timer: float = 16.0
var _creak_rng := RandomNumberGenerator.new()
var _rain_prox_db_offset: float = 0.0


func _process(delta: float) -> void:
	if _headless_guard or not _audio_started or is_muted or _focus_paused or not _is_future:
		return
	_creak_timer -= delta
	if _creak_timer <= 0.0:
		_creak_timer = _creak_rng.randf_range(14.0, 26.0)
		var creak_stream: AudioStreamWAV = _get_or_build("wood_creak_2056", func() -> AudioStreamWAV:
			return AudioSynth.build_wood_creak()
		)
		_play_sfx_wav(creak_stream, -22.0, _creak_rng.randf_range(0.92, 1.08))


func update_rain_window_proximity(dist_to_window: float, is_future: bool) -> void:
	if _headless_guard or not is_future or _amb_lowpass == null:
		return
	# Pioggia più nitida vicino al vetro rotto (<= 1.8m), più ovattata negli angoli interni (>= 6.5m)
	var prox_t: float = clampf(1.0 - (dist_to_window - 1.8) / 4.7, 0.0, 1.0)
	_amb_lowpass.cutoff_hz = lerpf(2800.0, ERA_2056_CUTOFF_HZ, prox_t)
	_rain_prox_db_offset = lerpf(-3.2, 0.0, prox_t)
	if not is_muted and _amb_tween == null:
		var active_amb: AudioStreamPlayer = _amb_a if _amb_use_a else _amb_b
		if active_amb != null and active_amb.playing:
			active_amb.volume_db = AMBIENCE_TARGET_DB + _rain_prox_db_offset
var _last_haptic_msec: int = 0
var _sintonia_tween: Tween = null
var _era_haptic_tween: Tween = null
var _purr_haptic_active: bool = false
var _purr_haptic_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var args: PackedStringArray = OS.get_cmdline_args()
	var uargs: PackedStringArray = OS.get_cmdline_user_args()
	_headless_guard = (
		args.has("--capture-native-screenshots")
		or args.has("--capture-workbench")
		or args.has("--verify-playthrough")
		or uargs.has("--verify-playthrough")
		or args.has("--capture-steam-kit")
		or uargs.has("--capture-steam-kit")
		or args.has("--capture-stanza1")
		or uargs.has("--capture-stanza1")
		or DisplayServer.get_name() == "headless"
	)
	if _headless_guard:
		return

	_ensure_buses()
	_setup_players()
	_apply_bus_volumes()
	_apply_era_acoustics_immediate(false)

	# Auto-hook to GameState signals so room/era ambience stays synchronized automatically
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_signal("room_changed") and not gs.is_connected("room_changed", Callable(self, "_on_game_room_changed")):
			gs.connect("room_changed", Callable(self, "_on_game_room_changed"))
		if gs.has_signal("era_changed") and not gs.is_connected("era_changed", Callable(self, "_on_game_era_changed")):
			gs.connect("era_changed", Callable(self, "_on_game_era_changed"))
		var init_room: String = String(gs.call("get_room_id")) if gs.has_method("get_room_id") else ""
		if not init_room.is_empty():
			_current_room_id = init_room
		_is_future = String(gs.get("active_cat")) == "nyx"

	if not OS.has_feature("web"):
		ensure_audio_started()


func _input(event: InputEvent) -> void:
	if _headless_guard or _audio_started or not OS.has_feature("web"):
		return
	var is_gesture: bool = false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		is_gesture = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		is_gesture = true
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		is_gesture = true
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		is_gesture = true
	if is_gesture:
		ensure_audio_started()


func _notification(what: int) -> void:
	if _headless_guard:
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_set_focus_paused(true)
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			_set_focus_paused(false)


func _set_focus_paused(paused: bool) -> void:
	if _focus_paused == paused or _headless_guard:
		return
	_focus_paused = paused
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx < 0:
		return
	if _focus_tween != null and _focus_tween.is_valid():
		_focus_tween.kill()
	if _focus_paused:
		if is_muted:
			AudioServer.set_bus_mute(master_idx, true)
			return
		var start_db: float = AudioServer.get_bus_volume_db(master_idx)
		_focus_tween = create_tween()
		_focus_tween.tween_method(
			func(db: float) -> void:
				AudioServer.set_bus_volume_db(master_idx, db),
			start_db,
			-60.0,
			0.12
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_focus_tween.tween_callback(func() -> void:
			if _focus_paused:
				AudioServer.set_bus_mute(master_idx, true)
		)
	else:
		if is_muted:
			AudioServer.set_bus_mute(master_idx, true)
			return
		AudioServer.set_bus_mute(master_idx, false)
		var start_db: float = AudioServer.get_bus_volume_db(master_idx)
		_focus_tween = create_tween()
		_focus_tween.tween_method(
			func(db: float) -> void:
				AudioServer.set_bus_volume_db(master_idx, db),
			minf(start_db, -45.0),
			0.0,
			0.22
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _ensure_buses() -> void:
	_music_bus_idx = AudioServer.get_bus_index(&"Music")
	_sfx_bus_idx = AudioServer.get_bus_index(&"SFX")
	_piano_bus_idx = AudioServer.get_bus_index(&"Piano")
	_amb_bus_idx = AudioServer.get_bus_index(&"Ambience")

	if _amb_bus_idx < 0:
		AudioServer.add_bus()
		_amb_bus_idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(_amb_bus_idx, &"Ambience")
		AudioServer.set_bus_send(_amb_bus_idx, &"Master")

	# Ensure Ambience bus has LowPassFilter (slot 0) and Reverb (slot 1)
	if AudioServer.get_bus_effect_count(_amb_bus_idx) >= 1:
		var ef0: AudioEffect = AudioServer.get_bus_effect(_amb_bus_idx, 0)
		if ef0 is AudioEffectLowPassFilter:
			_amb_lowpass = ef0 as AudioEffectLowPassFilter
	if _amb_lowpass == null:
		_amb_lowpass = AudioEffectLowPassFilter.new()
		_amb_lowpass.cutoff_hz = ERA_1956_CUTOFF_HZ
		AudioServer.add_bus_effect(_amb_bus_idx, _amb_lowpass, 0)

	if AudioServer.get_bus_effect_count(_amb_bus_idx) >= 2:
		var ef1: AudioEffect = AudioServer.get_bus_effect(_amb_bus_idx, 1)
		if ef1 is AudioEffectReverb:
			_amb_reverb = ef1 as AudioEffectReverb
	if _amb_reverb == null:
		_amb_reverb = AudioEffectReverb.new()
		AudioServer.add_bus_effect(_amb_bus_idx, _amb_reverb, 1)

	if _sfx_bus_idx >= 0 and AudioServer.get_bus_effect_count(_sfx_bus_idx) >= 1:
		var sfx_ef: AudioEffect = AudioServer.get_bus_effect(_sfx_bus_idx, 0)
		if sfx_ef is AudioEffectReverb:
			_sfx_reverb = sfx_ef as AudioEffectReverb

	# Defensive Master bus AudioEffectLimiter to prevent peaks during chained impacts
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx >= 0:
		var has_limiter: bool = false
		for i in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
				has_limiter = true
				break
		if not has_limiter:
			var limiter := AudioEffectLimiter.new()
			limiter.ceiling_db = -1.0
			limiter.threshold_db = -2.5
			limiter.soft_clip_db = 2.0
			limiter.soft_clip_ratio = 8.0
			AudioServer.add_bus_effect(master_idx, limiter)


func _setup_players() -> void:
	_amb_a = AudioStreamPlayer.new()
	_amb_a.name = "AmbienceA"
	_amb_a.bus = &"Ambience"
	_amb_a.volume_db = AMBIENCE_SILENT_DB
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.name = "AmbienceB"
	_amb_b.bus = &"Ambience"
	_amb_b.volume_db = AMBIENCE_SILENT_DB
	add_child(_amb_b)

	_music_past = AudioStreamPlayer.new()
	_music_past.name = "MusicPast1956"
	_music_past.bus = &"Music"
	_music_past.volume_db = MUSIC_SILENT_DB
	add_child(_music_past)

	_music_future = AudioStreamPlayer.new()
	_music_future.name = "MusicFuture2056"
	_music_future.bus = &"Music"
	_music_future.volume_db = MUSIC_SILENT_DB
	add_child(_music_future)

	_sfx_pool.clear()
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxChannel_%d" % i
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

	_piano_pool.clear()
	for i in range(PIANO_POOL_SIZE):
		var pp := AudioStreamPlayer.new()
		pp.name = "PianoChannel_%d" % i
		pp.bus = &"Piano"
		add_child(pp)
		_piano_pool.append(pp)

	_purr_player = AudioStreamPlayer.new()
	_purr_player.name = "PurrLoop"
	_purr_player.bus = &"SFX"
	_purr_player.volume_db = AMBIENCE_SILENT_DB
	add_child(_purr_player)

	var radio_p := AudioStreamPlayer.new()
	radio_p.name = "RadioLoop"
	radio_p.bus = &"SFX"
	radio_p.volume_db = -11.5
	add_child(radio_p)
	_radio_player = radio_p

	var faucet_p := AudioStreamPlayer.new()
	faucet_p.name = "FaucetLoop"
	faucet_p.bus = &"Ambience"
	faucet_p.volume_db = -14.0
	add_child(faucet_p)
	_faucet_player = faucet_p


func ensure_audio_started() -> void:
	if _headless_guard or _audio_started:
		return
	_audio_started = true
	set_room_ambience(_current_room_id, _is_future)
	set_room_music(_current_room_id, _is_future)
	if OS.has_feature("web") and not _web_cache_warmed:
		_web_cache_warmed = true
		call_deferred("_warm_web_era_cache_step", 0)


func _warm_web_era_cache_step(step: int) -> void:
	if _headless_guard:
		return
	# Pre-calcola in modo incrementale (uno per frame) whoosh del cambio epoca e layer musicali della stanza attiva
	# evitando qualsiasi micro-stall sul primo Time-Shift su browser.
	if step == 0:
		_get_or_build("era_whoosh_2056", func() -> AudioStreamWAV:
			return AudioSynth.build_era_whoosh(true)
		)
		call_deferred("_warm_web_era_cache_step", 1)
	elif step == 1:
		_get_or_build("era_whoosh_1956", func() -> AudioStreamWAV:
			return AudioSynth.build_era_whoosh(false)
		)
		call_deferred("_warm_web_era_cache_step", 2)
	elif step == 2:
		var rid := _current_room_id
		_get_or_build("mus_%s_1956" % rid, func() -> AudioStreamWAV:
			return AudioSynth.build_music_layer(rid, false)
		)
		call_deferred("_warm_web_era_cache_step", 3)
	elif step == 3:
		var rid := _current_room_id
		_get_or_build("mus_%s_2056" % rid, func() -> AudioStreamWAV:
			return AudioSynth.build_music_layer(rid, true)
		)


func _on_game_room_changed(room_id: String) -> void:
	_current_room_id = room_id
	_turntable_paused = false
	stop_radio()
	set_faucet_running(false)
	if _audio_started and not _headless_guard:
		set_room_ambience(room_id, _is_future)
		set_room_music(room_id, _is_future)


func _on_game_era_changed(active_cat: String) -> void:
	var fut: bool = active_cat == "nyx"
	_is_future = fut
	if fut:
		stop_radio()
		set_faucet_running(false)
	if _audio_started and not _headless_guard:
		if _era_tween == null or not _era_tween.is_valid():
			_apply_era_acoustics_immediate(fut)
		set_room_ambience(_current_room_id, fut)
		set_room_music(_current_room_id, fut)


# ==============================================================================
# MASTER MUTE & BUS VOLUME CONTROLS (SACRED Audio: ON/OFF TOGGLE)
# ==============================================================================

func set_muted(value: bool) -> void:
	is_muted = value
	if _headless_guard:
		return
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx < 0:
		return
	if _mute_tween != null and _mute_tween.is_valid():
		_mute_tween.kill()
	_mute_tween = create_tween()
	if is_muted:
		var start_db: float = AudioServer.get_bus_volume_db(master_idx)
		_mute_tween.tween_method(
			func(db: float) -> void:
				AudioServer.set_bus_volume_db(master_idx, db),
			start_db,
			-60.0,
			0.15
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_mute_tween.tween_callback(func() -> void:
			AudioServer.set_bus_mute(master_idx, true)
		)
	else:
		if _focus_paused:
			return
		AudioServer.set_bus_mute(master_idx, false)
		var start_db: float = AudioServer.get_bus_volume_db(master_idx)
		_mute_tween.tween_method(
			func(db: float) -> void:
				AudioServer.set_bus_volume_db(master_idx, db),
			minf(start_db, -45.0),
			0.0,
			0.15
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func toggle_mute() -> bool:
	set_muted(not is_muted)
	return is_muted


func set_music_volume(volume: float) -> void:
	music_volume = clampf(volume, 0.0, 1.0)
	_apply_bus_volumes()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = clampf(volume, 0.0, 1.0)
	_apply_bus_volumes()


func apply_settings_volumes(p_master: float, p_music: float, p_amb: float, p_sfx: float) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	music_volume = clampf(p_music, 0.0, 1.0)
	ambience_volume = clampf(p_amb, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	_apply_bus_volumes()


func play_ui_preview() -> void:
	if _headless_guard or is_muted:
		return
	ensure_audio_started()
	var w: AudioStreamWAV = _get_or_build("ui_preview_note", func() -> AudioStreamWAV:
		return AudioSynth.build_lock_click()
	)
	_play_sfx_wav(w, -11.0, 1.22, false)


func play_achievement_chime() -> void:
	if _headless_guard or is_muted:
		return
	ensure_audio_started()
	play_memory_chime()


func set_dailies_master_fade(linear_vol: float) -> void:
	var clamped: float = clampf(linear_vol, 0.0, 1.0)
	if is_equal_approx(_dailies_master_fade, clamped):
		return
	_dailies_master_fade = clamped
	_apply_bus_volumes()


func _apply_bus_volumes() -> void:
	if _headless_guard:
		return
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx >= 0 and not _focus_paused:
		var eff_master: float = master_volume * _dailies_master_fade
		var mst_db: float = -60.0 if (is_muted or eff_master <= 0.001) else linear_to_db(maxf(eff_master, 0.001))
		AudioServer.set_bus_volume_db(master_idx, mst_db)
	var mus_db: float = linear_to_db(maxf(music_volume, 0.001))
	var amb_db: float = linear_to_db(maxf(ambience_volume, 0.001))
	var sfx_db: float = linear_to_db(maxf(sfx_volume, 0.001))
	if _music_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_music_bus_idx, mus_db - 4.0)
	if _amb_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_amb_bus_idx, amb_db)
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, sfx_db - 1.0)
	if _piano_bus_idx >= 0:
		AudioServer.set_bus_volume_db(_piano_bus_idx, sfx_db - 1.5)


# ==============================================================================
# ERA ACOUSTICS & SEAMLESS ROOM AMBIENCE CROSSFADE
# ==============================================================================

func _apply_era_acoustics_immediate(is_future: bool) -> void:
	if _amb_lowpass != null:
		_amb_lowpass.cutoff_hz = ERA_2056_CUTOFF_HZ if is_future else ERA_1956_CUTOFF_HZ
	if _amb_reverb != null:
		_amb_reverb.wet = ERA_2056_REV_WET if is_future else ERA_1956_REV_WET
		_amb_reverb.room_size = ERA_2056_REV_SIZE if is_future else ERA_1956_REV_SIZE
		_amb_reverb.damping = ERA_2056_REV_DAMP if is_future else ERA_1956_REV_DAMP
	if _sfx_reverb != null:
		_sfx_reverb.wet = SFX_2056_REV_WET if is_future else SFX_1956_REV_WET
		_sfx_reverb.room_size = SFX_2056_REV_SIZE if is_future else SFX_1956_REV_SIZE
		_sfx_reverb.damping = SFX_2056_REV_DAMP if is_future else SFX_1956_REV_DAMP


func set_era_audio(is_future: bool) -> void:
	_is_future = is_future
	if _headless_guard:
		return
	if _era_tween == null or not _era_tween.is_valid():
		_apply_era_acoustics_immediate(is_future)
	if _audio_started:
		set_room_ambience(_current_room_id, is_future)
		set_room_music(_current_room_id, is_future)


func set_room_ambience(room_id: String, is_future: bool) -> void:
	_current_room_id = room_id
	_is_future = is_future
	if _headless_guard or not _audio_started:
		return
	var amb_key: String = "amb_%s_%s" % [room_id, "2056" if is_future else "1956"]
	if amb_key == _active_amb_key:
		_update_active_amb_level()
		return
	_active_amb_key = amb_key

	var wav: AudioStreamWAV = _get_or_build(amb_key, func() -> AudioStreamWAV:
		return AudioSynth.build_ambience_loop(room_id, is_future)
	)

	var incoming: AudioStreamPlayer = _amb_a if _amb_use_a else _amb_b
	var outgoing: AudioStreamPlayer = _amb_b if _amb_use_a else _amb_a
	_amb_use_a = not _amb_use_a

	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
		# Ensure the previously fading-out player cannot linger
		if outgoing != null and outgoing.volume_db <= -55.0 and outgoing.playing:
			outgoing.stop()

	var target_db: float = _desired_ambience_db()
	incoming.stop()
	incoming.stream = wav
	incoming.volume_db = AMBIENCE_SILENT_DB
	incoming.play()

	var fade_in_dur: float = 0.45 if (outgoing != null and outgoing.playing) else 0.72
	_amb_tween = create_tween()
	_amb_tween.set_parallel(true)
	_amb_tween.tween_property(incoming, "volume_db", target_db, fade_in_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if outgoing != null and outgoing.playing:
		_amb_tween.tween_property(outgoing, "volume_db", AMBIENCE_SILENT_DB, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_amb_tween.chain().tween_callback(func() -> void:
			if outgoing != null and outgoing != incoming:
				outgoing.stop()
		)


func set_room_music(room_id: String, is_future: bool) -> void:
	_current_room_id = room_id
	_is_future = is_future
	if _headless_guard or not _audio_started or _music_past == null or _music_future == null:
		return
	var target_past_db: float = MUSIC_SILENT_DB if is_future else MUSIC_TARGET_DB
	var target_fut_db: float = MUSIC_TARGET_DB if is_future else MUSIC_SILENT_DB
	if room_id != _music_room_id:
		_music_room_id = room_id
		var wav_past: AudioStreamWAV = _get_or_build("mus_%s_1956" % room_id, func() -> AudioStreamWAV:
			return AudioSynth.build_music_layer(room_id, false)
		)
		var wav_fut: AudioStreamWAV = _get_or_build("mus_%s_2056" % room_id, func() -> AudioStreamWAV:
			return AudioSynth.build_music_layer(room_id, true)
		)
		_music_past.stop()
		_music_future.stop()
		_music_past.stream = wav_past
		_music_future.stream = wav_fut
		_music_past.volume_db = MUSIC_SILENT_DB
		_music_future.volume_db = MUSIC_SILENT_DB
		_music_past.play(0.0)
		_music_future.play(0.0)
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
		_music_tween = create_tween()
		_music_tween.set_parallel(true)
		_music_tween.tween_property(_music_past, "volume_db", target_past_db, 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_music_tween.tween_property(_music_future, "volume_db", target_fut_db, 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return

	# Same room: crossfade seamlessly on the exact same clock without restarting!
	if not _music_past.playing or not _music_future.playing:
		var sync_pos: float = _music_past.get_playback_position() if _music_past.playing else 0.0
		if not _music_past.playing:
			_music_past.play(sync_pos)
		if not _music_future.playing:
			_music_future.play(sync_pos)
	if _sintonia_tween != null and _sintonia_tween.is_valid():
		_sintonia_tween.kill()
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(_music_past, "volume_db", target_past_db, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_music_tween.tween_property(_music_future, "volume_db", target_fut_db, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func trigger_sintonia_duet(duration: float = 2.5) -> void:
	if _headless_guard or not _audio_started or _music_past == null or _music_future == null:
		return
	var other_p: AudioStreamPlayer = _music_past if _is_future else _music_future
	if not other_p.playing:
		var main_p: AudioStreamPlayer = _music_future if _is_future else _music_past
		var sync_pos: float = main_p.get_playback_position() if main_p.playing else 0.0
		other_p.play(sync_pos)
	if _sintonia_tween != null and _sintonia_tween.is_valid():
		_sintonia_tween.kill()
	# Porta lo strato musicale dell'epoca opposta al ~35% (-9.1 dB rispetto a MUSIC_TARGET_DB) per un duetto spontaneo
	var duet_db: float = MUSIC_TARGET_DB + linear_to_db(0.35)
	var hold_t: float = maxf(0.4, duration - 1.05)
	_sintonia_tween = create_tween()
	_sintonia_tween.tween_property(other_p, "volume_db", duet_db, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_sintonia_tween.tween_interval(hold_t)
	_sintonia_tween.tween_property(other_p, "volume_db", MUSIC_SILENT_DB, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func cancel_sintonia_duet() -> void:
	if _sintonia_tween != null and _sintonia_tween.is_valid():
		_sintonia_tween.kill()
	if _headless_guard or not _audio_started or _music_past == null or _music_future == null:
		return
	var other_p: AudioStreamPlayer = _music_past if _is_future else _music_future
	_sintonia_tween = create_tween()
	_sintonia_tween.tween_property(other_p, "volume_db", MUSIC_SILENT_DB, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func set_turntable_paused(paused: bool) -> void:
	_turntable_paused = paused
	_update_active_amb_level()


func _desired_ambience_db() -> float:
	var db: float = AMBIENCE_TARGET_DB
	if _is_future:
		if _current_room_id == "room2":
			db = -20.2
		else:
			db = -18.7
	else:
		if _current_room_id == "room4" and _turntable_paused:
			db = -23.2
		elif _current_room_id == "room2":
			db = -21.2
		else:
			db = -20.7
	return db


func _update_active_amb_level() -> void:
	if _headless_guard or not _audio_started:
		return
	var active_p: AudioStreamPlayer = _amb_b if _amb_use_a else _amb_a
	if active_p == null or not active_p.playing:
		return
	var tw: Tween = create_tween()
	tw.tween_property(active_p, "volume_db", _desired_ambience_db(), 0.25).set_trans(Tween.TRANS_SINE)


func play_era_shift(is_future: bool) -> void:
	_is_future = is_future
	if _headless_guard:
		return
	ensure_audio_started()
	var duck_hp: bool = (Time.get_ticks_msec() - _last_fragile_break_ms) <= 400
	var key: String = "era_whoosh_%s%s" % ["2056" if is_future else "1956", "_hp" if duck_hp else ""]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_era_whoosh(is_future, duck_hp)
	)
	_play_sfx_wav(wav, -16.5, 1.0, false)

	# 0.38s low-pass sweep (16000 -> 520 -> target_era_hz) + smooth reverb morph
	if _era_tween != null and _era_tween.is_valid():
		_era_tween.kill()
	_era_tween = create_tween()
	var target_hz: float = ERA_2056_CUTOFF_HZ if is_future else ERA_1956_CUTOFF_HZ
	var target_wet: float = ERA_2056_REV_WET if is_future else ERA_1956_REV_WET
	var target_size: float = ERA_2056_REV_SIZE if is_future else ERA_1956_REV_SIZE
	var target_damp: float = ERA_2056_REV_DAMP if is_future else ERA_1956_REV_DAMP
	if _amb_lowpass != null:
		var start_hz: float = _amb_lowpass.cutoff_hz
		_era_tween.tween_property(_amb_lowpass, "cutoff_hz", ERA_SHIFT_DIP_HZ, 0.14).from(start_hz).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_era_tween.tween_property(_amb_lowpass, "cutoff_hz", target_hz, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _amb_reverb != null:
		var rev_tw: Tween = create_tween()
		rev_tw.set_parallel(true)
		rev_tw.tween_property(_amb_reverb, "wet", target_wet, 0.38)
		rev_tw.tween_property(_amb_reverb, "room_size", target_size, 0.38)
		rev_tw.tween_property(_amb_reverb, "damping", target_damp, 0.38)
	if _sfx_reverb != null:
		var sfx_tw: Tween = create_tween()
		sfx_tw.set_parallel(true)
		sfx_tw.tween_property(_sfx_reverb, "wet", SFX_2056_REV_WET if is_future else SFX_1956_REV_WET, 0.38)
		sfx_tw.tween_property(_sfx_reverb, "room_size", SFX_2056_REV_SIZE if is_future else SFX_1956_REV_SIZE, 0.38)
		sfx_tw.tween_property(_sfx_reverb, "damping", SFX_2056_REV_DAMP if is_future else SFX_1956_REV_DAMP, 0.38)

	set_room_ambience(_current_room_id, is_future)


func play_bond_resonance() -> void:
	if _headless_guard or not _check_cooldown("bond_res", 8000):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("bond_resonance", func() -> AudioStreamWAV:
		return AudioSynth.build_bond_resonance()
	)
	_play_sfx_wav(wav, -10.5, 1.0, false)


func play_distant_thunder() -> void:
	if _headless_guard or not _check_cooldown("distant_thunder", 10000):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("distant_thunder", func() -> AudioStreamWAV:
		return AudioSynth.build_distant_thunder()
	)
	_play_sfx_wav(wav, -19.5, randf_range(0.92, 1.04), false)


# ==============================================================================
# PURR LOOP (SMOOTH FADE-IN / FADE-OUT)
# ==============================================================================

func set_purring(active: bool) -> void:
	if _headless_guard or _purr_player == null:
		_purring_active = active
		return
	if active == _purring_active:
		return
	_purring_active = active
	if _purr_tween != null and _purr_tween.is_valid():
		_purr_tween.kill()
	_purr_tween = create_tween()
	if active:
		ensure_audio_started()
		if _purr_player.stream == null:
			_purr_player.stream = _get_or_build("purr_loop", func() -> AudioStreamWAV:
				return AudioSynth.build_purr_loop()
			)
		if not _purr_player.playing:
			_purr_player.volume_db = AMBIENCE_SILENT_DB
			_purr_player.play()
		_purr_tween.tween_property(_purr_player, "volume_db", -17.5, 0.40).set_trans(Tween.TRANS_SINE)
	else:
		_purr_tween.tween_property(_purr_player, "volume_db", AMBIENCE_SILENT_DB, 0.32).set_trans(Tween.TRANS_SINE)
		_purr_tween.tween_callback(func() -> void:
			if _purr_player != null and not _purring_active:
				_purr_player.stop()
		)


# ==============================================================================
# FOLEY POOL & PUBLIC SOUND METHODS
# ==============================================================================

func _get_or_build(cache_key: String, builder: Callable) -> AudioStreamWAV:
	if _wav_cache.has(cache_key):
		return _wav_cache[cache_key] as AudioStreamWAV
	var wav: AudioStreamWAV = builder.call()
	_wav_cache[cache_key] = wav
	return wav


func _check_cooldown(key: String, min_ms: int) -> bool:
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_cooldowns.get(key, -100000))
	if now - prev < min_ms:
		return false
	_cooldowns[key] = now
	return true


func _play_sfx_wav(wav: AudioStreamWAV, volume_db: float = -3.0, base_pitch: float = 1.0, randomize_pitch: bool = true) -> void:
	if _headless_guard or wav == null or _sfx_pool.is_empty():
		return
	# Prefer a free channel before round-robin stealing
	var chosen: AudioStreamPlayer = null
	for i in range(_sfx_pool.size()):
		var idx: int = (_sfx_cursor + i) % _sfx_pool.size()
		var candidate: AudioStreamPlayer = _sfx_pool[idx]
		if not candidate.playing:
			chosen = candidate
			_sfx_cursor = (idx + 1) % _sfx_pool.size()
			break
	if chosen == null:
		chosen = _sfx_pool[_sfx_cursor]
		_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	chosen.stop()
	chosen.stream = wav
	chosen.volume_db = volume_db
	chosen.pitch_scale = base_pitch * (_rng.randf_range(0.96, 1.04) if randomize_pitch else 1.0)
	chosen.play()


func _play_piano_wav(wav: AudioStreamWAV, volume_db: float = -2.5) -> void:
	if _headless_guard or wav == null or _piano_pool.is_empty():
		return
	var chosen: AudioStreamPlayer = _piano_pool[_piano_cursor]
	_piano_cursor = (_piano_cursor + 1) % _piano_pool.size()
	chosen.stop()
	chosen.stream = wav
	chosen.volume_db = volume_db
	chosen.pitch_scale = 1.0
	chosen.play()


func play_pawstep(surface: String, is_landing: bool = false, is_sol: bool = true, impact_strength: float = 1.0) -> void:
	if _headless_guard:
		return
	var cd_key: String = "land" if is_landing else "step_%s" % surface
	if not _check_cooldown(cd_key, 85 if is_landing else 115):
		return
	ensure_audio_started()
	var fut: bool = not is_sol or _is_future
	var key: String = "paw_%s_%d_%d_%d" % [surface, 1 if fut else 0, 1 if is_landing else 0, 1 if is_sol else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_pawstep(surface, fut, is_landing, is_sol)
	)
	var strength_db: float = linear_to_db(clampf(impact_strength, 0.55, 1.45))
	var surf_trim_db: float = -5.0 if surface in ["carpet", "rug", "fabric"] else (0.6 if surface in ["tile", "stone_tile", "stone", "box_paper", "paper"] else 0.0)
	var base_db: float = (-13.5 if is_landing else -20.5) + strength_db + surf_trim_db
	_play_sfx_wav(wav, base_db, 1.0, true)


func play_jump_takeoff(surface: String = "parquet", is_sol: bool = true) -> void:
	if _headless_guard or not _check_cooldown("jump_takeoff", 140):
		return
	ensure_audio_started()
	var key: String = "jump_%s_%d" % [surface, 1 if is_sol else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_jump_takeoff(surface, is_sol)
	)
	var surf_trim_db: float = -4.5 if surface in ["carpet", "rug", "fabric"] else 0.0
	_play_sfx_wav(wav, -17.5 + surf_trim_db, 1.0, true)


func play_climb_step(material_kind: String = "wood", is_sol: bool = true) -> void:
	if _headless_guard or not _check_cooldown("climb_" + material_kind, 125):
		return
	ensure_audio_started()
	var key: String = "climb_%s_%d" % [material_kind, 1 if is_sol else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_climb_step(material_kind, is_sol)
	)
	var trim_db: float = -12.5 if material_kind == "cloth" else (-11.0 if material_kind == "bark" else -11.5)
	_play_sfx_wav(wav, trim_db, 1.0, true)


func play_meow(is_sol: bool = true) -> void:
	if _headless_guard or not _check_cooldown("meow", 3500):
		return
	ensure_audio_started()
	var key: String = "meow_sol" if is_sol else "meow_nyx"
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_meow(is_sol)
	)
	_play_sfx_wav(wav, -25.0, 1.0, true)


func play_cat_call(is_sol: bool = true, is_echo: bool = false, muffled: bool = false) -> void:
	if _headless_guard:
		return
	if not is_echo and not _check_cooldown("cat_call", 1100):
		return
	ensure_audio_started()
	var variant: int = _rng.randi_range(0, 3)
	var key: String = "cat_call_%d_%d_%d" % [variant, 1 if is_sol else 0, 1 if is_echo else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_soft_meow(variant, is_sol, is_echo)
	)
	var db: float = -16.5 if is_echo else (-14.2 if muffled else -10.5)
	var pitch: float = _rng.randf_range(0.75, 0.81) if (muffled and not is_echo) else _rng.randf_range(0.97, 1.03)
	_play_sfx_wav(wav, db, pitch, false)


func play_paper_rustle() -> void:
	if _headless_guard or not _check_cooldown("paper", 160):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("paper_rustle", func() -> AudioStreamWAV:
		return AudioSynth.build_paper_rustle()
	)
	_play_sfx_wav(wav, -7.5, 1.0, true)


func play_foliage_rustle() -> void:
	if _headless_guard or not _check_cooldown("foliage", 180):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("foliage_rustle", func() -> AudioStreamWAV:
		return AudioSynth.build_foliage_rustle()
	)
	_play_sfx_wav(wav, -8.0, 1.0, true)


func play_scratch() -> void:
	if _headless_guard or not _check_cooldown("scratch", 220):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("scratch", func() -> AudioStreamWAV:
		return AudioSynth.build_scratch()
	)
	_play_sfx_wav(wav, -6.5, 1.0, true)


func play_scratch_surface(kind: String = "cloth") -> void:
	if _headless_guard or not _check_cooldown("scratch_surf", 180):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("scratch", func() -> AudioStreamWAV:
		return AudioSynth.build_scratch()
	)
	var pitch := 1.0
	var vol_db := -6.0
	match kind:
		"wood":
			pitch = 0.80
			vol_db = -5.2
		"metal":
			pitch = 1.42
			vol_db = -5.8
		"moss":
			pitch = 0.68
			vol_db = -7.2
		_:
			pitch = 1.12
			vol_db = -6.2
	_play_sfx_wav(wav, vol_db, pitch, true)


func play_floor_creak() -> void:
	if _headless_guard or not _check_cooldown("floor_creak", 350):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("floor_creak", func() -> AudioStreamWAV:
		return AudioSynth.build_floor_creak()
	)
	_play_sfx_wav(wav, -7.0, 1.0, true)


func play_door_creak() -> void:
	if _headless_guard or not _check_cooldown("door_creak", 350):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("door_creak", func() -> AudioStreamWAV:
		return AudioSynth.build_door_creak()
	)
	_play_sfx_wav(wav, -5.5, 1.0, true)


func play_object_nudge() -> void:
	if _headless_guard or not _check_cooldown("obj_nudge", 140):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("obj_nudge", func() -> AudioStreamWAV:
		return AudioSynth.build_object_nudge()
	)
	_play_sfx_wav(wav, -11.0, 1.0, true)


func play_puddle_drip() -> void:
	if _headless_guard or not _audio_started or not _check_cooldown("puddle_drip", 750):
		return
	var wav: AudioStreamWAV = _get_or_build("puddle_drip", func() -> AudioStreamWAV:
		return AudioSynth.build_puddle_drip()
	)
	_play_sfx_wav(wav, -22.5, 1.0, true)


func play_fall_whoosh() -> void:
	if _headless_guard or not _check_cooldown("fall_whoosh", 180):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("fall_whoosh", func() -> AudioStreamWAV:
		return AudioSynth.build_fall_whoosh()
	)
	_play_sfx_wav(wav, -6.5, 1.0, true)


func play_pot_shatter() -> void:
	if _headless_guard or not _check_cooldown("pot_shatter", 200):
		return
	_last_fragile_break_ms = Time.get_ticks_msec()
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("pot_shatter", func() -> AudioStreamWAV:
		return AudioSynth.build_pot_shatter()
	)
	_play_sfx_wav(wav, -2.5, 1.0, true)


func play_glass_shatter() -> void:
	if _headless_guard or not _check_cooldown("glass_shatter", 200):
		return
	_last_fragile_break_ms = Time.get_ticks_msec()
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("glass_shatter", func() -> AudioStreamWAV:
		return AudioSynth.build_glass_shatter()
	)
	_play_sfx_wav(wav, -2.5, 1.0, true)


func play_box_crash() -> void:
	if _headless_guard or not _check_cooldown("box_crash", 200):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("box_crash", func() -> AudioStreamWAV:
		return AudioSynth.build_box_crash()
	)
	_play_sfx_wav(wav, -2.5, 1.0, true)


func play_book_thud() -> void:
	if _headless_guard or not _check_cooldown("book_thud", 200):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("book_thud", func() -> AudioStreamWAV:
		return AudioSynth.build_book_thud()
	)
	_play_sfx_wav(wav, -3.0, 1.0, true)


func play_metal_clank() -> void:
	if _headless_guard or not _check_cooldown("metal_clank", 200):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("metal_clank", func() -> AudioStreamWAV:
		return AudioSynth.build_metal_clank()
	)
	_play_sfx_wav(wav, -2.5, 1.0, true)


func play_curtain_drop() -> void:
	if _headless_guard or not _check_cooldown("curtain_drop", 250):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("curtain_drop", func() -> AudioStreamWAV:
		return AudioSynth.build_curtain_drop()
	)
	_play_sfx_wav(wav, -4.0, 1.0, true)


func play_chest_creak() -> void:
	if _headless_guard or not _check_cooldown("chest_creak", 300):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("chest_creak", func() -> AudioStreamWAV:
		return AudioSynth.build_chest_creak()
	)
	_play_sfx_wav(wav, -4.5, 1.0, true)


func play_ladder_slide() -> void:
	if _headless_guard or not _check_cooldown("ladder_slide", 300):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("ladder_slide", func() -> AudioStreamWAV:
		return AudioSynth.build_ladder_slide()
	)
	_play_sfx_wav(wav, -4.5, 1.0, true)


func play_lock_click() -> void:
	if _headless_guard or not _check_cooldown("lock_click", 160):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("lock_click", func() -> AudioStreamWAV:
		return AudioSynth.build_lock_click()
	)
	_play_sfx_wav(wav, -3.5, 1.0, true)


func play_vine_grow() -> void:
	if _headless_guard or not _check_cooldown("vine_grow", 600):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("vine_grow", func() -> AudioStreamWAV:
		return AudioSynth.build_vine_grow()
	)
	_play_sfx_wav(wav, -5.5, 1.0, true)


func play_blocked_knock() -> void:
	if _headless_guard or not _check_cooldown("blocked_knock", 240):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("blocked_knock", func() -> AudioStreamWAV:
		return AudioSynth.build_blocked_knock()
	)
	_play_sfx_wav(wav, -4.5, 1.0, true)


func play_piano_note(norm_x: float, is_past: bool = true) -> void:
	if _headless_guard or not _check_cooldown("piano_note", 70):
		return
	ensure_audio_started()
	var key_idx: int = clampi(int(round(clampf(norm_x, 0.0, 1.0) * 17.0)), 0, 17)
	var key: String = "piano_%d_%d" % [key_idx, 1 if is_past else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_piano_note(key_idx, is_past)
	)
	_play_piano_wav(wav, -3.0)


func play_broken_string_twang() -> void:
	if _headless_guard or not _check_cooldown("twang", 260):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("broken_string_twang", func() -> AudioStreamWAV:
		return AudioSynth.build_broken_string_twang()
	)
	_play_sfx_wav(wav, -4.5, 1.0, true)


func play_vinyl_scratch() -> void:
	if _headless_guard or not _check_cooldown("vinyl", 220):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("vinyl_scratch", func() -> AudioStreamWAV:
		return AudioSynth.build_vinyl_scratch()
	)
	_play_sfx_wav(wav, -5.0, 1.0, true)


func play_clock_knock(is_future: bool = false) -> void:
	if _headless_guard or not _check_cooldown("clock_knock", 260):
		return
	ensure_audio_started()
	var key: String = "clock_knock_%d" % (1 if is_future else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_clock_knock(is_future)
	)
	_play_sfx_wav(wav, -4.5, 1.0, true)


func play_spore_puff() -> void:
	if _headless_guard or not _check_cooldown("spore_puff", 200):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("spore_puff", func() -> AudioStreamWAV:
		return AudioSynth.build_spore_puff()
	)
	_play_sfx_wav(wav, -6.5, 1.0, true)


func play_prop_bump(kind: String, is_future: bool = false, strength: float = 1.0) -> void:
	if _headless_guard or not _check_cooldown("prop_%s" % kind, 140):
		return
	ensure_audio_started()
	var key: String = "prop_%s_%d" % [kind, 1 if is_future else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_prop_bump(kind, is_future)
	)
	var db: float = -7.0 + linear_to_db(clampf(strength, 0.45, 1.35))
	_play_sfx_wav(wav, db, 1.0, true)


func play_key_chime() -> void:
	if _headless_guard or not _check_cooldown("key_chime", 240):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("key_chime", func() -> AudioStreamWAV:
		return AudioSynth.build_key_chime()
	)
	_play_sfx_wav(wav, -7.0, 1.0, false)


func play_interaction_confirm(is_future: bool = false, room_id: String = "") -> void:
	if _headless_guard or not _check_cooldown("confirm", 180):
		return
	ensure_audio_started()
	var rid: String = room_id if not room_id.is_empty() else GameState.get_room_id()
	var key: String = "confirm_%s_%d" % [rid, 1 if is_future else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_interaction_confirm(is_future, rid)
	)
	_play_sfx_wav(wav, -8.0, 1.0, false)


func play_memory_chime() -> void:
	if _headless_guard or not _check_cooldown("memory_chime", 450):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("memory_chime", func() -> AudioStreamWAV:
		return AudioSynth.build_memory_chime()
	)
	_play_sfx_wav(wav, -9.0, 1.0, false)


func play_door_unlock(is_future: bool = false, room_id: String = "") -> void:
	if _headless_guard or not _check_cooldown("door_unlock", 500):
		return
	ensure_audio_started()
	var rid: String = room_id if not room_id.is_empty() else GameState.get_room_id()
	var key: String = "door_unlock_%s_%d" % [rid, 1 if is_future else 0]
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_door_unlock(is_future, rid)
	)
	_play_sfx_wav(wav, -5.0, 1.0, false)


func play_memory_echo() -> void:
	if _headless_guard or not _check_cooldown("memory_echo", 350):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("memory_echo", func() -> AudioStreamWAV:
		return AudioSynth.build_memory_echo()
	)
	_play_sfx_wav(wav, -8.0, 1.0, false)


func play_echo_mrrp() -> void:
	if _headless_guard or not _check_cooldown("echo_mrrp", 12000):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("echo_mrrp", func() -> AudioStreamWAV:
		return AudioSynth.build_echo_mrrp()
	)
	_play_sfx_wav(wav, -19.0, 1.0, false)


func play_epilogue_phrase() -> void:
	if _headless_guard or not _check_cooldown("epilogue_phrase", 2500):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("epilogue_phrase", func() -> AudioStreamWAV:
		return AudioSynth.build_epilogue_phrase()
	)
	_play_piano_wav(wav, -4.5)


func play_ceramic_clink(is_glass: bool = false) -> void:
	if _headless_guard or not _check_cooldown("ceramic_clink", 110):
		return
	ensure_audio_started()
	var key: String = "ceramic_clink_%d" % (1 if is_glass else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_ceramic_clink(is_glass)
	)
	_play_sfx_wav(wav, -6.5, 1.0, true)


func play_ceramic_shatter(is_glass: bool = false) -> void:
	if _headless_guard or not _check_cooldown("ceramic_shatter", 160):
		return
	_last_fragile_break_ms = Time.get_ticks_msec()
	ensure_audio_started()
	var key: String = "ceramic_shatter_%d" % (1 if is_glass else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_ceramic_shatter(is_glass)
	)
	_play_sfx_wav(wav, -3.5, 1.0, true)


func play_wall_thud() -> void:
	if _headless_guard or not _check_cooldown("wall_thud", 160):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("wall_thud", func() -> AudioStreamWAV:
		return AudioSynth.build_wall_thud()
	)
	_play_sfx_wav(wav, -5.5, 1.0, true)


func play_lamp_switch(is_future: bool = false) -> void:
	if _headless_guard or not _check_cooldown("lamp_switch", 180):
		return
	ensure_audio_started()
	var key: String = "lamp_switch_%d" % (1 if is_future else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_lamp_switch(is_future)
	)
	_play_sfx_wav(wav, -5.0, 1.0, true)


func play_radio_toggle(is_future: bool = false) -> void:
	if _headless_guard or not _check_cooldown("radio_toggle", 320):
		return
	ensure_audio_started()
	var key: String = "radio_toggle_%d" % (1 if is_future else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_radio_toggle(is_future)
	)
	_play_sfx_wav(wav, -5.5, 1.0, false)


func play_faucet_splash(is_future: bool = false) -> void:
	if _headless_guard or not _check_cooldown("faucet_splash", 260):
		return
	ensure_audio_started()
	var key: String = "faucet_splash_%d" % (1 if is_future else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_faucet_splash(is_future)
	)
	_play_sfx_wav(wav, -5.0, 1.0, true)


func play_drawer_slide() -> void:
	if _headless_guard or not _check_cooldown("drawer_slide", 220):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("drawer_slide", func() -> AudioStreamWAV:
		return AudioSynth.build_drawer_slide()
	)
	_play_sfx_wav(wav, -5.5, 1.0, true)


func play_violin_pluck(pitch_idx: int = 0) -> void:
	if _headless_guard or not _check_cooldown("violin_pluck", 140):
		return
	ensure_audio_started()
	var idx: int = clampi(pitch_idx, 0, 3)
	var key: String = "violin_pluck_%d" % idx
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_violin_pluck(idx)
	)
	_play_sfx_wav(wav, -4.0, 1.0, false)


func play_metronome_tick(accent: bool = false) -> void:
	if _headless_guard or not _check_cooldown("metronome_tick", 180):
		return
	ensure_audio_started()
	var key: String = "metronome_tick_%d" % (1 if accent else 0)
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_metronome_tick(accent)
	)
	_play_sfx_wav(wav, -8.0, 1.0, false)


func play_kibble_rattle() -> void:
	if _headless_guard or not _check_cooldown("kibble_rattle", 180):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("kibble_rattle", func() -> AudioStreamWAV:
		return AudioSynth.build_kibble_rattle()
	)
	_play_sfx_wav(wav, -6.0, 1.0, true)


func play_globe_spin(strength: float = 1.0) -> void:
	if _headless_guard or not _check_cooldown("globe_spin", 240):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("globe_spin", func() -> AudioStreamWAV:
		return AudioSynth.build_globe_spin()
	)
	var pitch: float = clampf(0.86 + (strength - 1.0) * 0.24, 0.78, 1.24)
	var db: float = lerpf(-8.0, -4.0, clampf(strength / 1.8, 0.0, 1.0))
	_play_sfx_wav(wav, db, pitch, false)


func play_cello_pluck(pitch_idx: int = 0) -> void:
	if _headless_guard or not _check_cooldown("cello_pluck", 140):
		return
	ensure_audio_started()
	var idx: int = clampi(pitch_idx, 0, 3)
	var key: String = "cello_pluck_%d" % idx
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_cello_pluck(idx)
	)
	_play_sfx_wav(wav, -3.5, 1.0, false)


func play_radio_station(station_idx: int, is_future: bool = false) -> void:
	if _headless_guard:
		return
	ensure_audio_started()
	if is_future:
		stop_radio()
		play_radio_toggle(true)
		return
	if station_idx <= 0:
		stop_radio()
		play_radio_toggle(true)
		return
	var st: int = clampi(station_idx, 1, 3)
	var key: String = "radio_station_%d" % st
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_radio_station(st)
	)
	if _radio_player != null:
		_radio_player.stream = wav
		_radio_player.volume_db = -10.5 if st == 1 else -12.0
		_radio_player.play()
		_radio_station = st


func stop_radio() -> void:
	_radio_station = 0
	if _radio_player != null and _radio_player.playing:
		_radio_player.stop()


func set_faucet_running(active: bool) -> void:
	if _headless_guard or _faucet_player == null:
		return
	if active:
		ensure_audio_started()
		var wav: AudioStreamWAV = _get_or_build("faucet_stream", func() -> AudioStreamWAV:
			return AudioSynth.build_faucet_stream()
		)
		if _faucet_player.stream != wav:
			_faucet_player.stream = wav
		if not _faucet_player.playing:
			_faucet_player.play()
	else:
		if _faucet_player.playing:
			_faucet_player.stop()


func play_box_rustle(kind: String = "cardboard") -> void:
	if _headless_guard or not _check_cooldown("box_rustle", 190):
		return
	ensure_audio_started()
	var k: String = kind if (kind == "wicker" or kind == "velvet" or kind == "wood") else "cardboard"
	var key: String = "box_rustle_%s" % k
	var wav: AudioStreamWAV = _get_or_build(key, func() -> AudioStreamWAV:
		return AudioSynth.build_box_rustle(k)
	)
	_play_sfx_wav(wav, -4.5, 1.0, true)


func play_pot_lid_clank() -> void:
	if _headless_guard or not _check_cooldown("pot_lid_clank", 200):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("pot_lid_clank", func() -> AudioStreamWAV:
		return AudioSynth.build_pot_lid_clank()
	)
	_play_sfx_wav(wav, -5.5, 1.0, true)


func play_pendulum_echo_reverb() -> void:
	if _headless_guard or not _check_cooldown("pendulum_echo_reverb", 900):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("pendulum_echo_reverb", func() -> AudioStreamWAV:
		return AudioSynth.build_pendulum_echo_reverb()
	)
	_play_sfx_wav(wav, -6.0, 1.0, false)


func play_secret_chord_shimmer() -> void:
	if _headless_guard or not _check_cooldown("secret_chord_shimmer", 1200):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("secret_chord_shimmer", func() -> AudioStreamWAV:
		return AudioSynth.build_secret_chord_shimmer()
	)
	_play_piano_wav(wav, -5.0)


func play_shutter_click() -> void:
	if _headless_guard or not _check_cooldown("shutter_click", 180):
		return
	ensure_audio_started()
	var wav: AudioStreamWAV = _get_or_build("shutter_click", func() -> AudioStreamWAV:
		return AudioSynth.build_shutter_click()
	)
	_play_sfx_wav(wav, -5.2, 1.0, false)


# ==============================================================================
# CALIBRATED MOBILE & GAMEPAD HAPTICS
# ==============================================================================

func _haptics_allowed() -> bool:
	if _headless_guard or GameState.is_dailies_mode() or GameState.is_workbench_mode() or GameState.is_verify_playthrough_mode() or GameState.is_audit_materials_mode() or GameState.is_capture_stanza1_mode():
		return false
	return GameState.haptics_enabled


func _fire_haptic_raw(duration_ms: int, weak_joy: float, strong_joy: float) -> void:
	if not _haptics_allowed():
		return
	var clamped_ms: int = clampi(duration_ms, 8, 55)
	if OS.has_feature("android"):
		Input.vibrate_handheld(clamped_ms)
	var pads: Array[int] = Input.get_connected_joypads()
	if not pads.is_empty():
		var dur_sec: float = float(clamped_ms) * 0.001
		var wj: float = clampf(weak_joy, 0.0, 0.45)
		var sj: float = clampf(strong_joy, 0.0, 0.35)
		for jid in pads:
			Input.start_joy_vibration(jid, wj, sj, dur_sec)


func trigger_haptic(duration_ms: int, weak_joy: float = 0.16, strong_joy: float = 0.0) -> void:
	if not _haptics_allowed():
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_haptic_msec < 35:
		return
	_last_haptic_msec = now
	_fire_haptic_raw(duration_ms, weak_joy, strong_joy)


func trigger_haptic_landing() -> void:
	trigger_haptic(15, 0.14, 0.0)


func trigger_haptic_paw() -> void:
	trigger_haptic(18, 0.18, 0.0)


func trigger_haptic_impact() -> void:
	trigger_haptic(40, 0.32, 0.22)


func trigger_haptic_era_shift() -> void:
	if not _haptics_allowed():
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_haptic_msec < 60:
		return
	_last_haptic_msec = now
	_fire_haptic_raw(20, 0.18, 0.06)
	if _era_haptic_tween != null and _era_haptic_tween.is_valid():
		_era_haptic_tween.kill()
	_era_haptic_tween = create_tween()
	_era_haptic_tween.tween_interval(0.070)
	_era_haptic_tween.tween_callback(func() -> void:
		_fire_haptic_raw(30, 0.22, 0.12)
	)


func update_purr_haptic(active: bool, dt: float) -> void:
	var want: bool = active and _haptics_allowed()
	if not want:
		if _purr_haptic_active:
			_purr_haptic_active = false
			_purr_haptic_timer = 0.0
			for jid in Input.get_connected_joypads():
				Input.stop_joy_vibration(jid)
		return
	_purr_haptic_active = true
	_purr_haptic_timer -= dt
	if _purr_haptic_timer <= 0.0:
		_purr_haptic_timer = 0.68
		var pads: Array[int] = Input.get_connected_joypads()
		for jid in pads:
			Input.start_joy_vibration(jid, 0.08, 0.0, 0.34)


func stop_all_haptics() -> void:
	_purr_haptic_active = false
	_purr_haptic_timer = 0.0
	if _era_haptic_tween != null and _era_haptic_tween.is_valid():
		_era_haptic_tween.kill()
	for jid in Input.get_connected_joypads():
		Input.stop_joy_vibration(jid)

