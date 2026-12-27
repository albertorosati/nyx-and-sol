extends Node

## Motore Audio & Colonna Sonora Procedurale (Autoload: AudioEngine)
## 100% GDScript con AudioStreamGenerator: timbri caldi acustici (ZERO 8-bit/chiptune),
## colonna sonora adattiva 1956/2056 per stanza, note reali di pianoforte e foley superfici.

const SAMPLE_RATE: float = 22050.0

var muted: bool = false
var _music_player: AudioStreamPlayer
var _music_playback: AudioStreamGeneratorPlayback
var _piano_player: AudioStreamPlayer
var _piano_playback: AudioStreamGeneratorPlayback
var _sfx_player: AudioStreamPlayer
var _sfx_playback: AudioStreamGeneratorPlayback

# Voci polifoniche leggere per ciascun bus
var _music_voices: Array[Dictionary] = []
var _piano_voices: Array[Dictionary] = []
var _sfx_voices: Array[Dictionary] = []

var _music_step_timer: float = 0.0
var _music_step_idx: int = 0
var _rng := RandomNumberGenerator.new()
var _era_filter_timer: float = 0.0
var _purr_active: bool = false
var _purr_timer: float = 0.0
var _era_reverb_timer: float = 0.0

# Progressioni armoniche da camera per stanza (frequenze Hz calde: 1956 maggiore/caldo vs 2056 minore/rarefatto)
const ROOM_SCALES_1956: Dictionary = {
	"room1": [220.0, 261.63, 329.63, 392.0, 440.0, 523.25, 392.0, 329.63],
	"room2": [196.0, 246.94, 293.66, 369.99, 392.0, 493.88, 369.99, 293.66],
	"room3": [261.63, 329.63, 392.0, 493.88, 523.25, 440.0, 392.0, 329.63],
	"room4": [174.61, 220.0, 261.63, 329.63, 349.23, 440.0, 523.25, 392.0],
}

const ROOM_SCALES_2056: Dictionary = {
	"room1": [220.0, 261.63, 311.13, 392.0, 440.0, 311.13, 293.66, 220.0],
	"room2": [185.0, 220.0, 277.18, 329.63, 369.99, 277.18, 246.94, 185.0],
	"room3": [246.94, 293.66, 349.23, 440.0, 493.88, 349.23, 293.66, 246.94],
	"room4": [164.81, 196.0, 246.94, 293.66, 329.63, 392.0, 293.66, 246.94],
}

# Scala C3..F5 per i 18 tasti bianchi suonabili del pianoforte (Stanza 4)
const PIANO_WHITE_HZ: Array[float] = [
	130.81, 146.83, 164.81, 174.61, 196.00, 220.00, 246.94,
	261.63, 293.66, 329.63, 349.23, 392.00, 440.00, 493.88,
	523.25, 587.33, 659.25, 698.46,
]


func _ready() -> void:
	_rng.randomize()
	_music_player = _create_gen_player(&"Music")
	_piano_player = _create_gen_player(&"Piano")
	_sfx_player = _create_gen_player(&"SFX")
	_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	_piano_playback = _piano_player.get_stream_playback() as AudioStreamGeneratorPlayback
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback


func _create_gen_player(bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.24 if OS.has_feature("web") else 0.12
	p.stream = gen
	p.bus = bus_name
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	p.play()
	return p


func ensure_audio_started() -> void:
	for p in [_music_player, _piano_player, _sfx_player]:
		if p != null and not p.playing:
			p.play()
	_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback
	_piano_playback = _piano_player.get_stream_playback() as AudioStreamGeneratorPlayback
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback


func set_muted(value: bool) -> void:
	muted = value
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func set_music_volume(volume: float) -> void:
	var bus_idx := AudioServer.get_bus_index(&"Music")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clampf(volume, 0.0, 1.0)))


func set_sfx_volume(volume: float) -> void:
	var bus_idx := AudioServer.get_bus_index(&"SFX")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clampf(volume, 0.0, 1.0)))


func set_purring(active: bool) -> void:
	_purr_active = active
	if active:
		_purr_timer = 0.0


func set_era_audio(is_future: bool) -> void:
	_era_reverb_timer = 0.35
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	if sfx_idx >= 0:
		var reverb := AudioServer.get_bus_effect(sfx_idx, 0) as AudioEffectReverb
		if reverb != null:
			reverb.wet = 0.06 if not is_future else randf_range(0.22, 0.28)
			reverb.dry = 0.94 if not is_future else 0.78
			reverb.room_size = 0.42 if not is_future else 0.72
			reverb.damping = 0.55 if not is_future else 0.68


func _process(delta: float) -> void:
	_step_chamber_music(delta)
	if _purr_active:
		_purr_timer -= delta
		if _purr_timer <= 0.0:
			_purr_timer = 0.82
			_spawn_voice(_sfx_voices, {
				"kind": "purr",
				"phase": 0.0,
				"age": 0.0,
				"dur": 1.05,
				"gain": 0.055,
			})
	if _era_filter_timer > 0.0:
		_era_filter_timer = maxf(0.0, _era_filter_timer - delta)
		var music_idx := AudioServer.get_bus_index(&"Music")
		if music_idx >= 0:
			var low_pass := AudioServer.get_bus_effect(music_idx, 1) as AudioEffectLowPassFilter
			if low_pass != null:
				var sweep := 0.5 + 0.5 * sin((1.0 - _era_filter_timer / 0.28) * PI)
				low_pass.cutoff_hz = lerpf(18000.0, 700.0, sweep)
	else:
		var music_idx := AudioServer.get_bus_index(&"Music")
		if music_idx >= 0:
			var low_pass := AudioServer.get_bus_effect(music_idx, 1) as AudioEffectLowPassFilter
			if low_pass != null:
				low_pass.cutoff_hz = lerpf(low_pass.cutoff_hz, 18000.0, clampf(delta * 8.0, 0.0, 1.0))
	if _era_reverb_timer > 0.0:
		_era_reverb_timer = maxf(0.0, _era_reverb_timer - delta)
	_fill_buffer(_music_playback, _music_voices, 0.34)
	_fill_buffer(_piano_playback, _piano_voices, 0.55)
	_fill_buffer(_sfx_playback, _sfx_voices, 0.65)


func _step_chamber_music(delta: float) -> void:
	if not GameState.is_playing:
		return
	var blend: float = GameState.timeline_blend
	var interval: float = lerpf(0.68, 1.18, blend)
	_music_step_timer -= delta
	if _music_step_timer > 0.0:
		return
	_music_step_timer = interval

	var rid: String = GameState.get_room_id()
	var past_scale: Array = ROOM_SCALES_1956.get(rid, ROOM_SCALES_1956["room1"])
	var fut_scale: Array = ROOM_SCALES_2056.get(rid, ROOM_SCALES_2056["room1"])
	var idx: int = _music_step_idx % past_scale.size()
	_music_step_idx += 1

	var past_gain: float = maxf(0.0, 1.0 - blend * 1.15)
	var fut_gain: float = clampf(blend * 1.1, 0.0, 1.0)

	# Voce calda 1956 (arpa/pianoforte morbido con decadimento naturale)
	if past_gain > 0.05:
		var freq: float = float(past_scale[idx])
		_spawn_voice(_music_voices, {
			"kind": "acoustic_tone",
			"freq": freq,
			"phase": 0.0,
			"age": 0.0,
			"dur": 1.65,
			"gain": 0.16 * past_gain,
			"warmth": 0.38,
			"detune": 0.0,
		})
		if idx % 4 == 0:
			# Basso caldo di violoncello/contrabbasso d'accompagnamento
			_spawn_voice(_music_voices, {
				"kind": "warm_pad",
				"freq": freq * 0.5,
				"phase": 0.0,
				"age": 0.0,
				"dur": 2.8,
				"gain": 0.13 * past_gain,
				"warmth": 0.25,
			})

	# Voce malinconica 2056 (eco rarefatto leggermente scordato con attacco morbido)
	if fut_gain > 0.05 and (idx % 2 == 0 or _rng.randf() < 0.45):
		var ffreq: float = float(fut_scale[idx]) * (1.0 + _rng.randf_range(-0.008, 0.008))
		_spawn_voice(_music_voices, {
			"kind": "acoustic_tone",
			"freq": ffreq,
			"phase": 0.0,
			"age": 0.0,
			"dur": 2.4,
			"gain": 0.13 * fut_gain,
			"warmth": 0.16,
			"detune": 0.004,
		})


func _spawn_voice(list: Array[Dictionary], voice: Dictionary, max_voices: int = 16) -> void:
	if list.size() >= max_voices:
		list.pop_front()
	list.append(voice)


func _fill_buffer(playback: AudioStreamGeneratorPlayback, voices: Array[Dictionary], out_gain: float) -> void:
	if playback == null:
		return
	var frames: int = playback.get_frames_available()
	if frames <= 0:
		return
	var dt: float = 1.0 / SAMPLE_RATE
	for _i in range(frames):
		var sample: float = 0.0
		var idx: int = voices.size() - 1
		while idx >= 0:
			var v: Dictionary = voices[idx]
			var age: float = float(v["age"])
			var dur: float = float(v["dur"])
			if age >= dur:
				voices.remove_at(idx)
				idx -= 1
				continue

			var t: float = age / dur
			var kind: String = String(v["kind"])
			var s: float = 0.0
			if kind == "acoustic_tone":
				var env: float = minf(1.0, age / 0.018) * exp(-t * 3.8)
				var ph: float = float(v["phase"])
				var freq: float = float(v["freq"])
				var w: float = float(v.get("warmth", 0.3))
				s = (sin(ph) + w * sin(ph * 2.0) * (1.0 - t * 0.5) + w * 0.35 * sin(ph * 3.0) * exp(-t * 6.0)) * env
				v["phase"] = ph + TAU * freq * dt
			elif kind == "warm_pad":
				var env_p: float = sin(PI * t) * 0.85
				var ph_p: float = float(v["phase"])
				s = (sin(ph_p) + 0.25 * sin(ph_p * 2.0)) * env_p
				v["phase"] = ph_p + TAU * float(v["freq"]) * dt
			elif kind == "piano_key":
				var env_k: float = minf(1.0, age / 0.008) * exp(-t * 4.2)
				var ph_k: float = float(v["phase"])
				var fq: float = float(v["freq"])
				var det: float = float(v.get("detune", 0.0))
				s = (
					sin(ph_k) * 0.62
					+ sin(ph_k * (2.0 + det)) * 0.28 * exp(-t * 3.0)
					+ sin(ph_k * (3.0 - det * 0.7)) * 0.14 * exp(-t * 6.0)
					+ sin(ph_k * 4.0) * 0.06 * exp(-t * 9.0)
				) * env_k
				v["phase"] = ph_k + TAU * fq * dt
			elif kind == "meow":
				var f0: float = float(v["f0"])
				var f1: float = float(v["f1"])
				var pitch: float = float(v.get("pitch", 1.0))
				var cur_f: float = lerpf(f0, f1, sin(t * PI)) * pitch
				var env_m: float = sin(PI * t) * (1.0 - t * 0.25)
				var ph_m: float = float(v["phase"])
				s = (sin(ph_m) * 0.55 + sin(ph_m * 2.0) * 0.32 + sin(ph_m * 3.0) * 0.12) * env_m
				v["phase"] = ph_m + TAU * cur_f * dt
			elif kind == "thud_noise":
				var env_n: float = exp(-t * float(v.get("decay", 10.0)))
				var tone_ph: float = float(v["phase"])
				var body: float = sin(tone_ph) * float(v.get("tone_mix", 0.55))
				var prev_n: float = float(v.get("lp", 0.0))
				var raw_n: float = _rng.randf_range(-1.0, 1.0)
				var alpha: float = float(v.get("lp_alpha", 0.25))
				var filt: float = prev_n + alpha * (raw_n - prev_n)
				v["lp"] = filt
				s = (body + filt * float(v.get("noise_mix", 0.45))) * env_n
				var pitch_var := float(v.get("pitch", 1.0))
				v["phase"] = tone_ph + TAU * float(v["freq"]) * pitch_var * dt
			elif kind == "air":
				var env_a: float = sin(PI * t)
				var prev_a: float = float(v.get("lp", 0.0))
				var raw_a: float = _rng.randf_range(-1.0, 1.0)
				var alpha_a: float = float(v.get("lp_alpha", 0.16))
				var filt_a: float = prev_a + alpha_a * (raw_a - prev_a)
				v["lp"] = filt_a
				s = filt_a * env_a
			elif kind == "twang":
				var env_tw: float = exp(-t * 4.8)
				var ph_tw: float = float(v["phase"])
				var freq_tw: float = float(v["freq"]) * (1.0 + sin(age * 42.0) * 0.015)
				s = (sin(ph_tw) * 0.5 + sin(ph_tw * 2.76) * 0.32 + sin(ph_tw * 4.18) * 0.18) * env_tw
				v["phase"] = ph_tw + TAU * freq_tw * dt
			elif kind == "purr":
				var env_purr: float = sin(PI * t)
				var ph_purr: float = float(v["phase"])
				s = (sin(ph_purr * 1.0) * 0.62 + sin(ph_purr * 2.03) * 0.38) * env_purr
				v["phase"] = ph_purr + TAU * 24.0 * dt

			sample += s * float(v["gain"])
			v["age"] = age + dt
			idx -= 1

		var clamped: float = clampf(sample * out_gain, -0.92, 0.92)
		playback.push_frame(Vector2(clamped, clamped))


# ============================================================================
# PUBLIC GAMEPLAY AUDIO API (Foley superfici, Miagolio, Pianoforte, Enigmi)
# ============================================================================

func play_pawstep(surface: String, is_landing: bool = false, is_sol: bool = true) -> void:
	var scale_gain: float = 1.55 if is_landing else 0.85
	var personality_gain: float = 0.92 if is_sol else 1.06
	scale_gain *= personality_gain
	var pitch_var := _rng.randf_range(0.92, 1.08)
	match surface:
		"carpet":
			_spawn_voice(_sfx_voices, {
				"kind": "thud_noise", "freq": 88.0, "phase": 0.0, "age": 0.0,
				"pitch": pitch_var,
				"dur": 0.08, "gain": 0.20 * scale_gain, "decay": 18.0,
				"tone_mix": 0.35, "noise_mix": 0.55, "lp_alpha": 0.14,
			})
		"tile":
			_spawn_voice(_sfx_voices, {
				"kind": "thud_noise", "freq": 240.0 + _rng.randf_range(-20.0, 25.0), "phase": 0.0,
				"pitch": pitch_var,
				"age": 0.0, "dur": 0.065, "gain": 0.28 * scale_gain, "decay": 24.0,
				"tone_mix": 0.50, "noise_mix": 0.45, "lp_alpha": 0.42,
			})
		"damp_moss":
			_spawn_voice(_sfx_voices, {
				"kind": "thud_noise", "freq": 115.0, "phase": 0.0, "age": 0.0,
				"pitch": pitch_var,
				"dur": 0.10, "gain": 0.25 * scale_gain, "decay": 14.0,
				"tone_mix": 0.25, "noise_mix": 0.65, "lp_alpha": 0.24,
			})
		"paper":
			_spawn_voice(_sfx_voices, {
				"kind": "thud_noise", "freq": 320.0, "phase": 0.0, "age": 0.0,
				"pitch": pitch_var,
				"dur": 0.09, "gain": 0.24 * scale_gain, "decay": 16.0,
				"tone_mix": 0.12, "noise_mix": 0.78, "lp_alpha": 0.55,
			})
		"wood_furniture":
			_spawn_voice(_sfx_voices, {
				"kind": "thud_noise", "freq": 165.0 + _rng.randf_range(-15.0, 15.0), "phase": 0.0,
				"pitch": pitch_var,
				"age": 0.0, "dur": 0.085, "gain": 0.30 * scale_gain, "decay": 19.0,
				"tone_mix": 0.62, "noise_mix": 0.35, "lp_alpha": 0.28,
			})
		_: # parquet
			_spawn_voice(_sfx_voices, {
				"kind": "thud_noise", "freq": 145.0 + _rng.randf_range(-12.0, 12.0), "phase": 0.0,
				"pitch": pitch_var,
				"age": 0.0, "dur": 0.075, "gain": 0.26 * scale_gain, "decay": 20.0,
				"tone_mix": 0.52, "noise_mix": 0.40, "lp_alpha": 0.25,
			})


func play_meow(is_sol: bool) -> void:
	var base: float = 520.0 if is_sol else 610.0
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	if sfx_idx >= 0:
		var reverb := AudioServer.get_bus_effect(sfx_idx, 0) as AudioEffectReverb
		if reverb != null:
			reverb.room_size = 0.48 if is_sol else 0.68
			reverb.damping = 0.52 if is_sol else 0.44
			reverb.dry = 0.84 if is_sol else 0.76
			reverb.wet = 0.20 if is_sol else 0.30
	_spawn_voice(_sfx_voices, {
		"kind": "meow",
		"f0": base * _rng.randf_range(0.95, 1.05),
		"f1": base * 1.38,
		"pitch": _rng.randf_range(0.94, 1.06),
		"phase": 0.0,
		"age": 0.0,
		"dur": 0.38 if is_sol else 0.34,
		"gain": 0.24,
	})


func play_era_shift(is_future: bool) -> void:
	_era_filter_timer = 0.28
	_era_reverb_timer = 0.35
	set_era_audio(is_future)
	_spawn_voice(_sfx_voices, {
		"kind": "air",
		"phase": 0.0,
		"age": 0.0,
		"dur": 0.34,
		"gain": 0.18,
		"lp": 0.0,
		"lp_alpha": 0.13 if is_future else 0.16,
	})


func play_paper_rustle() -> void:
	_spawn_voice(_sfx_voices, {
		"kind": "thud_noise",
		"freq": 520.0 + _rng.randf_range(-40.0, 40.0),
		"phase": 0.0,
		"age": 0.0,
		"dur": 0.12,
		"gain": 0.10,
		"decay": 22.0,
		"tone_mix": 0.10,
		"noise_mix": 0.82,
		"lp_alpha": 0.48,
	})


func play_floor_creak() -> void:
	_spawn_voice(_sfx_voices, {
		"kind": "thud_noise",
		"freq": 86.0 + _rng.randf_range(-8.0, 8.0),
		"phase": 0.0,
		"age": 0.0,
		"dur": 0.18,
		"gain": 0.13,
		"decay": 16.0,
		"tone_mix": 0.20,
		"noise_mix": 0.68,
		"lp_alpha": 0.16,
	})


func play_door_creak() -> void:
	_spawn_voice(_sfx_voices, {
		"kind": "thud_noise",
		"freq": 118.0,
		"phase": 0.0,
		"age": 0.0,
		"dur": 0.30,
		"gain": 0.20,
		"decay": 12.0,
		"tone_mix": 0.18,
		"noise_mix": 0.72,
		"lp_alpha": 0.20,
	})
	_spawn_voice(_sfx_voices, {
		"kind": "twang",
		"freq": 92.0,
		"phase": 0.0,
		"age": 0.06,
		"dur": 0.42,
		"gain": 0.12,
	})


func play_piano_note(norm_x: float, is_past: bool) -> void:
	var idx: int = clampi(int(round(norm_x * float(PIANO_WHITE_HZ.size() - 1))), 0, PIANO_WHITE_HZ.size() - 1)
	var freq: float = PIANO_WHITE_HZ[idx]
	if not is_past:
		# Pianoforte centenario leggermente scordato nel 2056
		freq *= 1.0 + _rng.randf_range(-0.022, 0.018)
	_spawn_voice(_piano_voices, {
		"kind": "piano_key",
		"freq": freq,
		"phase": 0.0,
		"age": 0.0,
		"dur": 1.65 if is_past else 1.25,
		"gain": 0.44 if is_past else 0.34,
		"detune": 0.0 if is_past else 0.032,
	})


func play_broken_string_twang() -> void:
	_spawn_voice(_sfx_voices, {
		"kind": "twang",
		"freq": _rng.randf_range(210.0, 340.0),
		"phase": 0.0,
		"age": 0.0,
		"dur": 0.65,
		"gain": 0.32,
	})


func play_vinyl_scratch() -> void:
	_spawn_voice(_sfx_voices, {
		"kind": "thud_noise", "freq": 420.0, "phase": 0.0, "age": 0.0,
		"dur": 0.22, "gain": 0.34, "decay": 11.0,
		"tone_mix": 0.25, "noise_mix": 0.72, "lp_alpha": 0.62,
	})


func play_scratch() -> void:
	_spawn_voice(_sfx_voices, {
		"kind": "thud_noise", "freq": 280.0, "phase": 0.0, "age": 0.0,
		"dur": 0.14, "gain": 0.28, "decay": 15.0,
		"tone_mix": 0.15, "noise_mix": 0.80, "lp_alpha": 0.48,
	})


func play_pot_shatter() -> void:
	for i in range(3):
		_spawn_voice(_sfx_voices, {
			"kind": "thud_noise", "freq": 360.0 + i * 190.0, "phase": 0.0, "age": 0.0,
			"dur": 0.24 + i * 0.06, "gain": 0.34, "decay": 11.0,
			"tone_mix": 0.42, "noise_mix": 0.58, "lp_alpha": 0.65,
		})


func play_key_chime() -> void:
	for freq in [784.0, 1046.5]:
		_spawn_voice(_sfx_voices, {
			"kind": "acoustic_tone", "freq": freq, "phase": 0.0, "age": 0.0,
			"dur": 0.55, "gain": 0.26, "warmth": 0.22,
		})


func play_interaction_confirm(is_future: bool) -> void:
	var freqs: Array[float] = [196.0, 246.94, 293.66] if not is_future else [659.25, 987.77, 1318.51]
	for freq in freqs:
		_spawn_voice(_sfx_voices, {
			"kind": "acoustic_tone",
			"freq": freq,
			"phase": 0.0,
			"age": 0.0,
			"dur": 0.42 if not is_future else 0.58,
			"gain": 0.16,
			"warmth": 0.42 if not is_future else 0.12,
		})


func play_memory_chime() -> void:
	for freq in [659.25, 880.0, 987.77]:
		_spawn_voice(_sfx_voices, {
			"kind": "acoustic_tone",
			"freq": freq,
			"phase": 0.0,
			"age": 0.0,
			"dur": 1.25,
			"gain": 0.18,
			"warmth": 0.34,
		})


func play_door_unlock() -> void:
	for freq in [196.0, 293.66, 392.0]:
		_spawn_voice(_sfx_voices, {
			"kind": "acoustic_tone", "freq": freq, "phase": 0.0, "age": 0.0,
			"dur": 1.15, "gain": 0.24, "warmth": 0.32,
		})


func play_memory_echo() -> void:
	for freq in [329.63, 440.0, 523.25]:
		_spawn_voice(_piano_voices, {
			"kind": "acoustic_tone", "freq": freq * 1.005, "phase": 0.0, "age": 0.0,
			"dur": 1.8, "gain": 0.16, "warmth": 0.18,
		})
