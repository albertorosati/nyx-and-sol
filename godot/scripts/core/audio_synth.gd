class_name AudioSynth
extends RefCounted

## Pre-computed in-memory PCM WAV synthesizer for Nyx & Sol (Godot 4.3 · Desktop + Android + Web).
## Generates 16-bit mono 22050 Hz AudioStreamWAV buffers with soft normalization (<= 0.85)
## and seamless head/tail overlap crossfade for loops — zero runtime buffer-push crackle.

const MIX_RATE: int = 22050
const MAX_PEAK: float = 0.85

# Cohesive 18-key scale in D natural minor / F major (D3 .. G5) for the Room 4 piano
const PIANO_SCALE_HZ: Array[float] = [
	146.83, # D3
	164.81, # E3
	174.61, # F3
	196.00, # G3
	220.00, # A3
	233.08, # Bb3
	261.63, # C4
	293.66, # D4
	329.63, # E4
	349.23, # F4
	392.00, # G4
	440.00, # A4
	466.16, # Bb4
	523.25, # C5
	587.33, # D5
	659.25, # E5
	698.46, # F5
	783.99  # G5
]


static func _encode_wav(samples: PackedFloat32Array, loop: bool = false, target_peak: float = 0.80) -> AudioStreamWAV:
	var n: int = samples.size()
	var peak: float = 0.0001
	for i in range(n):
		var a: float = absf(samples[i])
		if a > peak:
			peak = a
	var cap: float = minf(target_peak, MAX_PEAK)
	var norm_gain: float = 1.0
	if peak > cap:
		norm_gain = cap / peak

	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in range(n):
		var v: float = samples[i] * norm_gain
		# Soft limiter preventing any hard digital clipping
		if absf(v) > 0.72:
			v = clampf(tanh(v * 1.15) * MAX_PEAK, -MAX_PEAK, MAX_PEAK)
		var iv: int = clampi(roundi(v * 32767.0), -32767, 32767)
		pcm[i * 2] = iv & 0xFF
		pcm[i * 2 + 1] = (iv >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm
	if loop and n > 64:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav


static func _seamless_loop(raw: PackedFloat32Array, xfade_sec: float = 0.28) -> PackedFloat32Array:
	var xfade: int = clampi(int(xfade_sec * float(MIX_RATE)), 256, raw.size() / 4)
	var out_len: int = raw.size() - xfade
	var out := PackedFloat32Array()
	out.resize(out_len)
	for i in range(out_len):
		out[i] = raw[i]
	for i in range(xfade):
		var t: float = float(i) / float(xfade)
		# Equal-power cosine/sine crossfade for invisible seam
		var w_head: float = sin(t * PI * 0.5)
		var w_tail: float = cos(t * PI * 0.5)
		out[i] = out[i] * w_head + raw[out_len + i] * w_tail
	return out


static func _make_rng(seed_val: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	return rng


static func _add_pop_crackle(buf: PackedFloat32Array, start_idx: int, amp: float, decay_ms: float, rng: RandomNumberGenerator) -> void:
	var dur_samples: int = int(decay_ms * 0.001 * float(MIX_RATE))
	var n: int = buf.size()
	var lp: float = 0.0
	for i in range(dur_samples):
		var idx: int = start_idx + i
		if idx < 0 or idx >= n:
			break
		var t: float = float(i) / float(maxi(dur_samples, 1))
		var env: float = exp(-t * 7.5)
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.52 + raw_n * 0.48
		buf[idx] += (raw_n - lp * 0.65) * env * amp


static func _add_water_drip(buf: PackedFloat32Array, start_idx: int, base_hz: float, amp: float, wet_splash: bool, rng: RandomNumberGenerator) -> void:
	var dur: int = int(0.14 * float(MIX_RATE))
	var n: int = buf.size()
	var phase: float = 0.0
	for i in range(dur):
		var idx: int = start_idx + i
		if idx < 0 or idx >= n:
			break
		var t: float = float(i) / float(MIX_RATE)
		# Classic bubble-drop upward pitch chirp
		var freq: float = base_hz * (1.0 + 0.65 * (1.0 - exp(-t * 42.0)))
		phase += TAU * freq / float(MIX_RATE)
		var env: float = (1.0 - exp(-t * 480.0)) * exp(-t * 34.0)
		var sample: float = sin(phase) * env * amp
		if wet_splash and t < 0.018:
			var sp_env: float = exp(-t * 165.0)
			sample += rng.randf_range(-1.0, 1.0) * sp_env * amp * 0.38
		buf[idx] += sample


static func _add_wood_creak(buf: PackedFloat32Array, start_idx: int, dur_sec: float, f0: float, f1: float, amp: float) -> void:
	var dur: int = int(dur_sec * float(MIX_RATE))
	var n: int = buf.size()
	var phase: float = 0.0
	for i in range(dur):
		var idx: int = start_idx + i
		if idx < 0 or idx >= n:
			break
		var u: float = float(i) / float(maxi(dur, 1))
		var freq: float = lerpf(f0, f1, u * u) + sin(u * TAU * 4.5) * 14.0
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(u * PI) * (0.65 + 0.35 * sin(u * TAU * 11.0))
		var tone: float = sin(phase) * 0.65 + sin(phase * 2.02) * 0.25 + sin(phase * 3.1) * 0.10
		buf[idx] += tone * env * amp


static func _add_soft_bell_note(buf: PackedFloat32Array, start_idx: int, freq: float, dur_sec: float, amp: float, detune_ratio: float = 1.0, ghostly: bool = false) -> void:
	var dur: int = int(dur_sec * float(MIX_RATE))
	var n: int = buf.size()
	var f: float = freq * detune_ratio
	for i in range(dur):
		var idx: int = start_idx + i
		if idx < 0 or idx >= n:
			break
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = minf(1.0, t / (0.045 if ghostly else 0.014))
		var decay_rate: float = 1.45 if ghostly else 2.25
		var env: float = attack * exp(-t * decay_rate)
		var s: float = sin(TAU * f * t) * 0.68
		s += sin(TAU * f * 2.0 * t) * (0.14 if ghostly else 0.22) * exp(-t * 2.8)
		s += sin(TAU * f * (3.01 if ghostly else 3.0) * t) * (0.12 if ghostly else 0.08) * exp(-t * 4.2)
		if ghostly:
			var trem: float = 0.85 + 0.15 * sin(TAU * 3.4 * t)
			s *= trem
		buf[idx] += s * env * amp


# ==============================================================================
# SEAMLESS AMBIENCE SOUNDCSCAPES (4 ROOMS x 2 ERAS) + PURR LOOP
# ==============================================================================

static func build_ambience_loop(room_id: String, is_future: bool) -> AudioStreamWAV:
	match room_id:
		"room1":
			return _amb_room1_2056() if is_future else _amb_room1_1956()
		"room2":
			return _amb_room2_2056() if is_future else _amb_room2_1956()
		"room3":
			return _amb_room3_2056() if is_future else _amb_room3_1956()
		"room4":
			return _amb_room4_2056() if is_future else _amb_room4_1956()
		_:
			return _amb_room1_2056() if is_future else _amb_room1_1956()


static func _amb_room1_1956() -> AudioStreamWAV:
	# Cozy fireplace: soft ember rumble + warm intermittent birch-wood crackle
	var total_sec: float = 5.6
	var raw_n: int = int(total_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(195601)
	var lp1: float = 0.0
	var lp2: float = 0.0
	var lp_mid: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.965 + w * 0.035
		lp2 = lp2 * 0.94 + lp1 * 0.06
		lp_mid = lp_mid * 0.82 + w * 0.18
		var flame_mod: float = 0.72 + 0.28 * sin(TAU * 0.55 * t) * sin(TAU * 1.35 * t + 0.6)
		var ember: float = lp2 * 0.55 * flame_mod + (lp_mid - lp1) * 0.11 * flame_mod
		buf[i] = ember
	# Layered soft wood pops & tiny resin crackles (evita schiocchi nel primo secondo all'avvio stanza)
	var min_crackle_pos: int = int(0.95 * float(MIX_RATE))
	for k in range(26):
		var pos: int = rng.randi_range(min_crackle_pos, raw_n - 1200)
		var amp: float = rng.randf_range(0.030, 0.125)
		var dec: float = rng.randf_range(5.5, 16.0)
		_add_pop_crackle(buf, pos, amp, dec, rng)
	# Gentle warm low-pass to smooth high-frequency crackle edges
	var amb_lp: float = 0.0
	for i in range(raw_n):
		amb_lp = amb_lp + 0.42 * (buf[i] - amb_lp)
		buf[i] = amb_lp
	var looped := _seamless_loop(buf, 0.35)
	return _encode_wav(looped, true, 0.50)


static func _amb_room1_2056() -> AudioStreamWAV:
	# Broken-window hollow night wind + sparse cavernous puddle drips
	var total_sec: float = 6.2
	var raw_n: int = int(total_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(205601)
	var bp_y1: float = 0.0
	var bp_y2: float = 0.0
	var lp_low: float = 0.0
	var lp_rain: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_low = lp_low * 0.982 + w * 0.018
		lp_rain = lp_rain * 0.78 + w * 0.22
		# Slowly drifting resonant wind whistle + continuous muffled rain on broken panes
		var gust: float = 0.52 + 0.48 * sin(TAU * 0.18 * t + 0.4) * (0.75 + 0.25 * sin(TAU * 0.47 * t))
		var center_hz: float = 240.0 + 170.0 * gust
		var omega: float = TAU * center_hz / float(MIX_RATE)
		var r: float = 0.975
		var bp: float = (1.0 - r) * w + 2.0 * r * cos(omega) * bp_y1 - r * r * bp_y2
		bp_y2 = bp_y1
		bp_y1 = bp
		var fine_rain: float = (lp_rain - lp_low) * 0.14 * (0.85 + 0.15 * sin(TAU * 0.31 * t))
		buf[i] = lp_low * 0.40 + bp * (0.24 + 0.26 * gust) + fine_rain
	# Rare quiet puddle drips
	_add_water_drip(buf, int(1.45 * float(MIX_RATE)), 680.0, 0.15, true, rng)
	_add_water_drip(buf, int(4.25 * float(MIX_RATE)), 810.0, 0.13, true, rng)
	var looped := _seamless_loop(buf, 0.40)
	return _encode_wav(looped, true, 0.48)


static func _amb_room2_1956() -> AudioStreamWAV:
	# Quiet wood-paneled study + steady calm grandfather clock tick-tock (1.0s exact cadence)
	var loop_sec: float = 6.0
	var xfade_sec: float = 0.25
	var raw_n: int = int((loop_sec + xfade_sec) * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(195602)
	var lp: float = 0.0
	for i in range(raw_n):
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.975 + w * 0.025
		buf[i] = lp * 0.12
	# 6 crisp woody pendulum ticks spaced every 1.0s (alternating Tick / Tock timbre)
	for sec in range(6):
		var start: int = int((float(sec) + 0.30) * float(MIX_RATE))
		var is_tick: bool = (sec % 2) == 0
		var body_hz: float = 540.0 if is_tick else 435.0
		var click_hz: float = 1850.0 if is_tick else 1480.0
		var dur: int = int(0.055 * float(MIX_RATE))
		for j in range(dur):
			var idx: int = start + j
			if idx >= raw_n:
				break
			var t: float = float(j) / float(MIX_RATE)
			var env_body: float = exp(-t * 95.0)
			var env_click: float = exp(-t * 320.0)
			var wood: float = sin(TAU * body_hz * t) * 0.55 * env_body + sin(TAU * click_hz * t) * 0.35 * env_click
			wood += rng.randf_range(-1.0, 1.0) * 0.18 * env_click
			buf[idx] += wood * 0.34
	var looped := _seamless_loop(buf, xfade_sec)
	return _encode_wav(looped, true, 0.48)


static func _amb_room2_2056() -> AudioStreamWAV:
	# Tense ruined study: cold hushed draft, rare damp floorboard creak, distant loose clock spring ring
	var total_sec: float = 6.4
	var raw_n: int = int(total_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(205602)
	var lp1: float = 0.0
	var lp2: float = 0.0
	var lp_rain: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.985 + w * 0.015
		lp2 = lp2 * 0.96 + lp1 * 0.04
		lp_rain = lp_rain * 0.80 + w * 0.20
		var swell: float = 0.65 + 0.35 * sin(TAU * 0.22 * t)
		var rain_bed: float = (lp_rain - lp1) * 0.11 * (0.88 + 0.12 * sin(TAU * 0.37 * t + 0.5))
		buf[i] = lp2 * 0.34 * swell + rain_bed
	# Subtle damp timber creak + muffled distant raindrop
	_add_wood_creak(buf, int(1.85 * float(MIX_RATE)), 0.36, 175.0, 118.0, 0.095)
	_add_water_drip(buf, int(3.25 * float(MIX_RATE)), 790.0, 0.09, true, rng)
	# Distant ghostly clock-spring metallic shimmer
	_add_soft_bell_note(buf, int(4.40 * float(MIX_RATE)), 612.0, 1.10, 0.065, 1.0, true)
	var looped := _seamless_loop(buf, 0.40)
	return _encode_wav(looped, true, 0.46)


static func _amb_room3_1956() -> AudioStreamWAV:
	# Cozy cast-iron stove crackle + soft steady simmering ceramic pot
	var total_sec: float = 5.6
	var raw_n: int = int(total_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(195603)
	var lp_low: float = 0.0
	var lp_sim: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_low = lp_low * 0.968 + w * 0.032
		lp_sim = lp_sim * 0.86 + w * 0.14
		var simmer_lfo: float = 0.72 + 0.28 * sin(TAU * 2.1 * t) * sin(TAU * 0.65 * t + 1.1)
		buf[i] = lp_low * 0.36 + (lp_sim - lp_low) * 0.16 * simmer_lfo
	# Gentle simmering bubble blips
	for b in range(28):
		var pos: int = rng.randi_range(400, raw_n - 1800)
		var hz: float = rng.randf_range(290.0, 560.0)
		_add_water_drip(buf, pos, hz, rng.randf_range(0.045, 0.11), false, rng)
	# Soft stove wood crackles
	for c in range(18):
		var pos_c: int = rng.randi_range(400, raw_n - 900)
		_add_pop_crackle(buf, pos_c, rng.randf_range(0.04, 0.14), rng.randf_range(4.0, 11.0), rng)
	var looped := _seamless_loop(buf, 0.35)
	return _encode_wav(looped, true, 0.50)


static func _amb_room3_2056() -> AudioStreamWAV:
	# Abandoned tiled kitchen: rhythmic rain drips on tile/puddle + faint outdoor breeze
	var total_sec: float = 5.8
	var raw_n: int = int(total_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(205603)
	var lp_air: float = 0.0
	var lp_rain: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_air = lp_air * 0.975 + w * 0.025
		lp_rain = lp_rain * 0.72 + w * 0.28
		var breeze: float = 0.70 + 0.30 * sin(TAU * 0.24 * t)
		buf[i] = lp_air * 0.30 * breeze + (lp_rain - lp_air) * 0.075
	# Rhythmic steady leak + irregular secondary drips on ceramic tile & puddle
	var leak_times: Array[float] = [0.42, 1.18, 1.94, 2.71, 3.47, 4.24, 5.00]
	for lt_raw in leak_times:
		var lt: float = float(lt_raw)
		var hz: float = rng.randf_range(760.0, 960.0)
		_add_water_drip(buf, int(lt * float(MIX_RATE)), hz, rng.randf_range(0.16, 0.24), true, rng)
	var side_times: Array[float] = [0.88, 2.32, 3.85, 4.72]
	for st_raw in side_times:
		var st: float = float(st_raw)
		var hz2: float = rng.randf_range(1080.0, 1420.0)
		_add_water_drip(buf, int(st * float(MIX_RATE)), hz2, rng.randf_range(0.09, 0.15), true, rng)
	var looped := _seamless_loop(buf, 0.35)
	return _encode_wav(looped, true, 0.50)


static func _amb_room4_1956() -> AudioStreamWAV:
	# Warm worn vinyl surface hiss/crackle + quiet nostalgic Dm9 / Bbmaj7 / Gm7 / A7sus4 chord motif
	var loop_sec: float = 6.0
	var xfade_sec: float = 0.35
	var raw_n: int = int((loop_sec + xfade_sec) * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(195604)
	var lp_hiss: float = 0.0
	for i in range(raw_n):
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_hiss = lp_hiss * 0.88 + w * 0.12
		buf[i] = lp_hiss * 0.065
	# Subtle warm vinyl dust crackles
	for k in range(42):
		var pos: int = rng.randi_range(200, raw_n - 600)
		_add_pop_crackle(buf, pos, rng.randf_range(0.025, 0.085), rng.randf_range(2.2, 5.5), rng)
	# Quiet warm music-box / felt electric-piano nostalgic progression
	var chords: Array = [
		[0.15, [293.66, 349.23, 440.00, 659.25]], # Dm9
		[1.65, [233.08, 293.66, 349.23, 440.00]], # Bbmaj7
		[3.15, [196.00, 293.66, 349.23, 466.16]], # Gm7
		[4.65, [220.00, 293.66, 329.63, 440.00]]  # A7sus4
	]
	for ch_raw in chords:
		var ch: Array = ch_raw
		var start_t: float = float(ch[0])
		var notes: Array = ch[1]
		for ni in range(notes.size()):
			var freq: float = float(notes[ni])
			var onset: int = int((start_t + float(ni) * 0.055) * float(MIX_RATE))
			_add_soft_bell_note(buf, onset, freq, 1.48, 0.085, 1.0, false)
	var looped := _seamless_loop(buf, xfade_sec)
	return _encode_wav(looped, true, 0.50)


static func _amb_room4_2056() -> AudioStreamWAV:
	# Slower, slightly detuned/flat spectral echo of the Room 4 motif in cavernous damp air
	var loop_sec: float = 6.4
	var xfade_sec: float = 0.40
	var raw_n: int = int((loop_sec + xfade_sec) * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(205604)
	var lp: float = 0.0
	var lp_rain: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.978 + w * 0.022
		lp_rain = lp_rain * 0.79 + w * 0.21
		var rain_bed: float = (lp_rain - lp) * 0.11 * (0.86 + 0.14 * sin(TAU * 0.29 * t))
		buf[i] = lp * (0.17 + 0.05 * sin(TAU * 0.25 * t)) + rain_bed
	# Same nostalgic motif, sparser, ~28 cents flat (0.984) and ghostly
	var echoes: Array = [
		[0.25, [293.66, 440.00, 659.25]],
		[2.35, [233.08, 349.23, 440.00]],
		[4.45, [196.00, 293.66, 466.16]]
	]
	for ch_raw in echoes:
		var ch: Array = ch_raw
		var start_t: float = float(ch[0])
		var notes: Array = ch[1]
		for ni in range(notes.size()):
			var freq: float = float(notes[ni])
			var detune: float = 0.984 - float(ni) * 0.003
			var onset: int = int((start_t + float(ni) * 0.14) * float(MIX_RATE))
			_add_soft_bell_note(buf, onset, freq, 2.15, 0.078, detune, true)
	var looped := _seamless_loop(buf, xfade_sec)
	return _encode_wav(looped, true, 0.46)


static func build_purr_loop() -> AudioStreamWAV:
	# Warm, soothing 25.5 Hz feline chest purr with gentle breathing contour
	var loop_sec: float = 2.4
	var xfade_sec: float = 0.20
	var raw_n: int = int((loop_sec + xfade_sec) * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_n)
	var rng := _make_rng(771956)
	var lp: float = 0.0
	for i in range(raw_n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.93 + w * 0.07
		var breath: float = 0.65 + 0.35 * sin(TAU * t / loop_sec)
		var pulse: float = 0.55 + 0.45 * sin(TAU * 25.5 * t)
		var chest: float = sin(TAU * 51.0 * t) * 0.55 + sin(TAU * 76.5 * t) * 0.25 + sin(TAU * 102.0 * t) * 0.12
		buf[i] = (chest * 0.48 + lp * 0.35) * pulse * breath * 0.52
	var looped := _seamless_loop(buf, xfade_sec)
	return _encode_wav(looped, true, 0.45)


# ==============================================================================
# TIME-SHIFT & BOND RESONANCE
# ==============================================================================

static func build_era_whoosh(is_future: bool, highpass_duck: bool = false) -> AudioStreamWAV:
	# 0.54s silky Time-Shift: 90ms fade-in, always >= 185 Hz high-pass (-4 dB sub-bass cut), airy breath + distant chime
	var dur_sec: float = 0.54
	var n: int = int(dur_sec * float(MIX_RATE))
	# Soft nostalgic harmonic bed (warm ascending triad for 1956 | hushed nocturnal fifth/ninth for 2056)
	var chord_freqs: PackedFloat32Array = PackedFloat32Array([246.94, 329.63, 440.00])
	if not is_future:
		chord_freqs = PackedFloat32Array([261.63, 329.63, 392.00])
	var chime_freq: float = 659.25 if is_future else 783.99
	var phases: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
	var chime_phase: float = 0.0
	var rng := _make_rng(205619 if is_future else 195620)
	var air_lp: float = 0.0
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		# 110ms smoothstep fade-in + silky bell envelope (zero harsh transient or low rumble)
		var fi: float = clampf(t / 0.110, 0.0, 1.0)
		var fade_in: float = fi * fi * (3.0 - 2.0 * fi)
		var bell: float = fade_in * pow(maxf(sin(u * PI), 0.0), 1.30)
		var glide: float = lerpf(1.015, 0.975, u) if is_future else lerpf(0.975, 1.015, u)
		var tonal: float = 0.0
		for ci in range(3):
			phases[ci] += TAU * (chord_freqs[ci] * glide) / float(MIX_RATE)
			var w_c: float = 0.38 if ci == 0 else (0.36 if ci == 1 else 0.26)
			tonal += sin(phases[ci]) * w_c
		# Distant crystalline chime shimmer that floats gently above piano/celesta without colliding
		chime_phase += TAU * (chime_freq * glide) / float(MIX_RATE)
		var chime_env: float = smoothstep(0.06, 0.20, u) * exp(-maxf(0.0, u - 0.16) * 3.2)
		var distant_chime: float = sin(chime_phase) * 0.14 * chime_env
		# Subtle silky air breath (-3 dB dry noise, band-limited 220-2400 Hz)
		var w: float = rng.randf_range(-1.0, 1.0)
		air_lp = air_lp * 0.86 + w * 0.14
		buf[i] = (tonal * 0.72 + air_lp * 0.10) * bell + distant_chime * fade_in
	# 2-pass gentle low-pass (~2400 Hz ceiling to keep breath silky and chime delicate)
	var lp_a: float = 0.50
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + lp_a * (buf[i] - s_prev)
			buf[i] = s_prev
	# ALWAYS apply clean 2-pass 220 Hz high-pass (sub-bass rumble removal so piano/celesta & crashes stay clear)
	var dt: float = 1.0 / float(MIX_RATE)
	var rc_hp: float = 1.0 / (TAU * 220.0)
	var hp_alpha: float = rc_hp / (rc_hp + dt)
	for _hp_pass in range(2):
		var x_prev: float = 0.0
		var y_prev: float = 0.0
		for i in range(n):
			var x_cur: float = buf[i]
			var y_cur: float = hp_alpha * (y_prev + x_cur - x_prev)
			x_prev = x_cur
			y_prev = y_cur
			buf[i] = y_cur
	if highpass_duck:
		# Extra -3.5 dB soft ducking when overlapping a recent fragile shatter
		var duck_gain: float = 0.668
		for i in range(n):
			buf[i] *= duck_gain
	return _encode_wav(buf, false, 0.23)


static func build_bond_resonance() -> AudioStreamWAV:
	# Delicate crystalline fifth/octave shimmer when Sol & Nyx stand close across time
	var dur_sec: float = 0.72
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	_add_soft_bell_note(buf, 0, 587.33, 0.65, 0.30, 1.0, true)           # D5
	_add_soft_bell_note(buf, int(0.06 * float(MIX_RATE)), 880.00, 0.62, 0.26, 1.0, true) # A5
	_add_soft_bell_note(buf, int(0.13 * float(MIX_RATE)), 1174.66, 0.56, 0.20, 1.0, true) # D6
	return _encode_wav(buf, false, 0.56)


static func build_distant_thunder() -> AudioStreamWAV:
	# Tuono lontanissimo ovattato (passa-basso morbido ~180 Hz, attacco lento >= 120ms, zero picchi)
	var dur_sec: float = 3.4
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(205688)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var atk: float = smoothstep(0.0, 0.26, t)
		var rel: float = smoothstep(dur_sec, dur_sec - 0.85, t)
		var swell: float = 0.68 + 0.32 * sin(TAU * 1.15 * t) * sin(TAU * 0.42 * t + 0.6)
		var env: float = atk * rel * exp(-t * 0.62) * swell
		buf[i] = rng.randf_range(-1.0, 1.0) * env
	# 3-pass one-pole low-pass (~180 Hz at 22050 Hz: a ~= 0.05)
	for _pass in range(3):
		var prev: float = 0.0
		for i in range(n):
			prev = prev + 0.052 * (buf[i] - prev)
			buf[i] = prev
	return _encode_wav(buf, false, 0.52)


# ==============================================================================
# MOVEMENT, SURFACE PAWSTEPS & FELINE VOCALS
# ==============================================================================

static func build_pawstep(surface: String, is_future: bool, is_landing: bool, is_sol: bool) -> AudioStreamWAV:
	# Velvety feline paw foley per superficie: smoothstep >=19ms + filtro 2-pass dedicato
	var dur_sec: float = 0.125 if is_landing else 0.082
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_id: int = absi(surface.hash()) % 10000 + (500 if is_future else 0) + (77 if is_landing else 0) + (11 if is_sol else 0)
	var rng := _make_rng(seed_id)
	var lp: float = 0.0
	var weight_mul: float = 1.04 if is_sol else 0.92
	if is_landing:
		weight_mul *= 1.22
	var lp_a: float = 0.22

	match surface:
		"carpet", "rug", "fabric":
			# RUG_FABRIC: passo quasi muto e vellutato (passa-basso <= 500 Hz)
			lp_a = 0.122
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.022, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.018, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.95 + w * 0.05
				var env: float = atk * rel * exp(-t * (40.0 if is_landing else 66.0))
				var thump: float = sin(TAU * (68.0 if is_landing else 86.0) * t) * 0.36
				buf[i] = (lp * 0.28 + thump) * env * weight_mul
		"tile", "stone_tile", "stone":
			# TILE_STONE: ticchettio pulito e nitido delle zampette su ceramica/pietra
			lp_a = 0.255
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.019, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.014, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.85 + w * 0.15
				var env_c: float = atk * rel * exp(-t * 114.0)
				var env_b: float = atk * rel * exp(-t * (48.0 if is_landing else 78.0))
				var claw_tick: float = (sin(TAU * 640.0 * t) * 0.17 + sin(TAU * 920.0 * t) * 0.06 + lp * 0.20) * env_c
				var stone_body: float = sin(TAU * (132.0 if is_landing else 168.0) * t) * 0.38 * env_b
				buf[i] = (claw_tick + stone_body) * weight_mul
		"wood_furniture", "wood", "wood_hollow":
			# WOOD (mobili/scale/pianoforte): tocco caldo con risonanza legnosa leggermente cava
			lp_a = 0.21
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.019, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.014, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.90 + w * 0.10
				var env: float = atk * rel * exp(-t * (41.0 if is_landing else 67.0))
				var f0: float = 166.0 if is_future else 182.0
				var hollow: float = sin(TAU * f0 * t) * 0.38 + sin(TAU * (f0 * 1.62) * t) * 0.15 + sin(TAU * (f0 * 0.64) * t) * 0.12
				buf[i] = (hollow + lp * 0.22) * env * weight_mul
		"damp_moss", "moss":
			# WATER_MOSS (rampa vegetale): fruscio morbido di foglie e muschio umido
			lp_a = 0.19
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.020, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.016, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.89 + w * 0.11
				var env: float = atk * rel * exp(-t * (39.0 if is_landing else 62.0))
				var leaf_shush: float = lp * (0.44 + 0.12 * sin(t * 95.0))
				var squelch: float = sin(TAU * lerpf(210.0, 114.0, minf(t * 14.0, 1.0)) * t) * 0.30
				buf[i] = (leaf_shush + squelch) * env * weight_mul
		"puddle", "water":
			# WATER_MOSS (pozzanghere): leggero sciabordio umido
			lp_a = 0.23
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.019, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.016, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.85 + w * 0.15
				var env: float = atk * rel * exp(-t * (28.0 if is_landing else 48.0))
				var ripple_tone: float = sin(TAU * lerpf(320.0, 185.0, minf(t * 12.0, 1.0)) * t) * 0.22
				buf[i] = (lp * 0.38 + ripple_tone) * env * weight_mul
			_add_water_drip(buf, int(0.022 * float(MIX_RATE)), 740.0, 0.18, false, rng)
			if is_landing:
				_add_water_drip(buf, int(0.046 * float(MIX_RATE)), 920.0, 0.12, false, rng)
		"box_paper", "paper", "cardboard", "wicker":
			# BOX_PAPER: breve fruscio secco e croccante di cartone/carta/vimini
			lp_a = 0.26
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.019, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.015, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.78 + w * 0.22
				var crinkle: float = 0.70 + 0.30 * sin(t * 155.0) * cos(t * 72.0)
				var env: float = atk * rel * exp(-t * (38.0 if is_landing else 60.0))
				var box_pop: float = sin(TAU * (198.0 if is_landing else 225.0) * t) * exp(-t * 95.0) * 0.26
				buf[i] = (lp * 0.42 * crinkle + box_pop) * env * weight_mul
		_:
			# Default WOOD (parquet pavimento): caldo e morbido
			lp_a = 0.215
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.019, t)
				var rel: float = smoothstep(dur_sec, dur_sec - 0.015, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * (0.89 if is_future else 0.91) + w * (0.11 if is_future else 0.09)
				var env: float = atk * rel * exp(-t * (46.0 if is_landing else 74.0))
				var f_wood: float = (168.0 if is_future else 146.0) * (0.86 if is_landing else 1.0)
				var pad_thump: float = sin(TAU * f_wood * t) * 0.38 + sin(TAU * f_wood * 1.62 * t) * 0.08
				buf[i] = (pad_thump + lp * 0.24) * env * weight_mul

	# Subtle second-paw landing pad hush for agile 4-paw feel
	if is_landing:
		var offset: int = int(0.036 * float(MIX_RATE))
		for j in range(mini(offset, n - offset)):
			var t2: float = float(j) / float(MIX_RATE)
			var atk2: float = smoothstep(0.0, 0.018, t2)
			buf[offset + j] += sin(TAU * 94.0 * t2) * atk2 * exp(-t2 * 72.0) * 0.22

	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + lp_a * (buf[i] - s_prev)
			buf[i] = s_prev

	return _encode_wav(buf, false, 0.42 if is_landing else 0.32)


static func build_jump_takeoff(surface: String, is_sol: bool) -> AudioStreamWAV:
	# Spinta morbida dedicata per superficie (attacco 24ms smoothstep, zero puff)
	var dur_sec: float = 0.135
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(absi(surface.hash()) % 9000 + (31 if is_sol else 47))
	var lp: float = 0.0
	var is_soft: bool = surface in ["carpet", "rug", "fabric"]
	var is_box: bool = surface in ["box_paper", "paper", "cardboard", "wicker"]
	var is_tile: bool = surface in ["tile", "stone_tile", "stone"]
	var lp_a: float = 0.115 if is_soft else (0.18 if (is_box or is_tile) else 0.14)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * (0.82 if is_box else 0.92) + w * (0.18 if is_box else 0.08)
		var atk: float = smoothstep(0.0, 0.024, t)
		var rel: float = smoothstep(dur_sec, dur_sec - 0.024, t)
		var push_env: float = atk * rel * exp(-t * 36.0)
		var push_hz: float = 96.0 if is_soft else (162.0 if is_tile else (148.0 if is_box else 136.0))
		var push: float = sin(TAU * push_hz * t) * push_env * (0.34 if is_soft else 0.48)
		var air_env: float = atk * rel * sin(u * PI)
		var crisp_add: float = lp * air_env * (0.22 if is_box else 0.09)
		buf[i] = push + crisp_add
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + lp_a * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.22 if is_soft else 0.28)


static func build_climb_step(material_kind: String, is_sol: bool) -> AudioStreamWAV:
	# Breve feedback tattile per materiale durante l'arrampicata felina (unghie su stoffa, corteccia o legno)
	var dur_sec: float = 0.095 if material_kind == "cloth" else 0.085
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(absi(material_kind.hash()) % 7919 + (17 if is_sol else 43))
	var lp: float = 0.0
	var lp_a: float = 0.34 if material_kind == "cloth" else (0.28 if material_kind == "bark" else 0.22)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var atk: float = smoothstep(0.0, 0.008, t)
		var rel: float = smoothstep(dur_sec, dur_sec - 0.014, t)
		var w: float = rng.randf_range(-1.0, 1.0)
		if material_kind == "cloth":
			# Unghie su tessuto pesante: strappo soffice e fibroso
			lp = lp * 0.72 + w * 0.28
			var fiber: float = 0.65 + 0.35 * sin(TAU * 42.0 * t)
			var snag: float = sin(TAU * 620.0 * t) * exp(-t * 95.0) * 0.14
			buf[i] = (lp * 0.56 * fiber + snag) * atk * rel
		elif material_kind == "bark":
			# Corteccia/edera 2056: scricchiolio secco organico
			lp = lp * 0.78 + w * 0.22
			var bark_tap: float = sin(TAU * 235.0 * t) * exp(-t * 78.0) * 0.30
			buf[i] = (bark_tap + lp * 0.36) * atk * rel
		else:
			# Legno (libreria, scala, trave): colpo caldo di piolo/zampa
			lp = lp * 0.85 + w * 0.15
			var wood_hz: float = 192.0 if is_sol else 212.0
			var rung: float = sin(TAU * wood_hz * t) * exp(-t * 68.0) * 0.38 + sin(TAU * wood_hz * 1.7 * t) * exp(-t * 92.0) * 0.12
			buf[i] = (rung + lp * 0.22) * atk * rel
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + lp_a * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.26 if material_kind == "cloth" else 0.30)


static func build_meow(is_sol: bool) -> AudioStreamWAV:
	# Ultra-soft organic feline chest purr-breath (+70ms rounder tail, 50ms gentle attack, <380 Hz low-pass)
	var dur_sec: float = 0.22 if is_sol else 0.20
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(4411 if is_sol else 5522)
	var lp_n: float = 0.0
	var chest_hz: float = 48.0 if is_sol else 55.0
	var trill_hz: float = 22.0 if is_sol else 25.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var fi: float = clampf(t / 0.050, 0.0, 1.0)
		var fade_in: float = fi * fi * (3.0 - 2.0 * fi)
		var fade_out: float = pow(maxf(1.0 - u, 0.0), 1.40)
		var env: float = fade_in * fade_out
		var w: float = rng.randf_range(-1.0, 1.0)
		lp_n = lp_n * 0.92 + w * 0.08
		var purr_pulse: float = 0.66 + 0.34 * sin(TAU * trill_hz * t)
		var chest: float = sin(TAU * chest_hz * t) * 0.46 + sin(TAU * chest_hz * 2.0 * t) * 0.13
		buf[i] = (chest + lp_n * 0.26) * purr_pulse * env * 0.44
	var lp_a: float = 0.10
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + lp_a * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.21)


static func build_scratch() -> AudioStreamWAV:
	var dur_sec: float = 0.26
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(8821)
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		var hp: float = w - hp_prev * 0.85
		hp_prev = w
		# Three brisk claw-snag pulses
		var burst: float = pow(maxf(0.0, sin(TAU * 11.5 * t)), 1.6)
		var env: float = sin(minf(t / dur_sec, 1.0) * PI)
		buf[i] = hp * burst * env * 0.72
	return _encode_wav(buf, false, 0.60)


static func build_foliage_rustle() -> AudioStreamWAV:
	var dur_sec: float = 0.28
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(4432)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + w * 0.28
		var bp: float = lp - hp_prev * 0.65
		hp_prev = lp
		var flutter: float = 0.68 + 0.32 * sin(TAU * 14.0 * t)
		var atk: float = smoothstep(0.0, 0.024, t)
		var env: float = atk * sin(u * PI) * exp(-u * 1.3)
		buf[i] = bp * flutter * env * 0.72
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + 0.28 * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.44)


static func build_paper_rustle() -> AudioStreamWAV:
	var dur_sec: float = 0.26
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(9123)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.68 + w * 0.32
		var hp: float = lp - hp_prev * 0.72
		hp_prev = lp
		var crinkle: float = 0.60 + 0.40 * absf(sin(TAU * 18.0 * t))
		var atk: float = smoothstep(0.0, 0.024, t)
		var env: float = atk * sin(u * PI) * exp(-u * 1.2)
		buf[i] = hp * crinkle * env * 0.68
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + 0.30 * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.42)


static func build_floor_creak() -> AudioStreamWAV:
	var dur_sec: float = 0.34
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	_add_wood_creak(buf, 0, dur_sec, 195.0, 118.0, 0.65)
	return _encode_wav(buf, false, 0.60)


static func build_door_creak() -> AudioStreamWAV:
	var dur_sec: float = 0.52
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	_add_wood_creak(buf, 0, dur_sec, 240.0, 155.0, 0.62)
	_add_wood_creak(buf, int(0.06 * float(MIX_RATE)), 0.38, 460.0, 315.0, 0.28)
	return _encode_wav(buf, false, 0.64)


# ==============================================================================
# PHYSICAL IMPACTS, MECHANISMS & PUZZLE EVENTS
# ==============================================================================

static func build_object_nudge() -> AudioStreamWAV:
	var dur_nudge: float = 0.165
	var n: int = int(dur_nudge * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5101)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.84 + w * 0.16
		var atk: float = smoothstep(0.0, 0.028, t)
		var env: float = atk * exp(-t * 26.0)
		var knock: float = sin(TAU * 162.0 * t) * 0.56 + sin(TAU * 310.0 * t) * 0.18
		buf[i] = (knock + lp * 0.34) * env
	# Gentle 2-pass low-pass to remove any sharp wooden click transient
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + 0.28 * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.48)


static func build_fall_whoosh() -> AudioStreamWAV:
	var dur_sec: float = 0.30
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5102)
	var bp1: float = 0.0
	var bp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		var hz: float = lerpf(1150.0, 260.0, u)
		var omega: float = TAU * hz / float(MIX_RATE)
		var r: float = 0.92
		var bp: float = (1.0 - r) * w + 2.0 * r * cos(omega) * bp1 - r * r * bp2
		bp2 = bp1
		bp1 = bp
		var env: float = sin(u * PI)
		buf[i] = bp * env * 0.90
	return _encode_wav(buf, false, 0.60)


static func build_pot_shatter() -> AudioStreamWAV:
	# Terracotta ceramic impact + tumbling earthenware shards + dry soil spill
	var dur_sec: float = 0.64
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5201)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.80 + w * 0.20
		var impact: float = sin(TAU * 135.0 * t) * exp(-t * 36.0) * 0.72
		var crack: float = w * exp(-t * 68.0) * 0.55
		var soil: float = lp * exp(-t * 7.5) * 0.24
		buf[i] = impact + crack + soil
	# Ceramic shard clinks with resonant terracotta partials
	var shards: Array[float] = [0.008, 0.045, 0.095, 0.155, 0.220, 0.310, 0.410]
	for st_raw in shards:
		var st: float = float(st_raw)
		var start: int = int(st * float(MIX_RATE))
		var f1: float = rng.randf_range(950.0, 2350.0)
		var f2: float = f1 * rng.randf_range(1.42, 1.85)
		var amp: float = rng.randf_range(0.16, 0.38) * (1.0 - st * 1.1)
		var dur: int = int(0.085 * float(MIX_RATE))
		for j in range(dur):
			var idx: int = start + j
			if idx >= n:
				break
			var tj: float = float(j) / float(MIX_RATE)
			var env: float = exp(-tj * 54.0)
			buf[idx] += (sin(TAU * f1 * tj) * 0.6 + sin(TAU * f2 * tj) * 0.4) * env * amp
	return _encode_wav(buf, false, 0.82)


static func build_glass_shatter() -> AudioStreamWAV:
	# Crisp glass jar shatter + bright high tinkles + scattering seeds
	var dur_sec: float = 0.68
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5202)
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		var hp: float = w - hp_prev * 0.92
		hp_prev = w
		var snap: float = hp * exp(-t * 62.0) * 0.68
		var thud: float = sin(TAU * 180.0 * t) * exp(-t * 48.0) * 0.42
		buf[i] = snap + thud
	for k in range(14):
		var st: float = rng.randf_range(0.004, 0.44)
		var start: int = int(st * float(MIX_RATE))
		var f1: float = rng.randf_range(2100.0, 5200.0)
		var f2: float = f1 * 1.37
		var amp: float = rng.randf_range(0.10, 0.28) * (1.0 - st * 1.15)
		var dur: int = int(0.095 * float(MIX_RATE))
		for j in range(dur):
			var idx: int = start + j
			if idx >= n:
				break
			var tj: float = float(j) / float(MIX_RATE)
			var env: float = exp(-tj * 42.0)
			buf[idx] += (sin(TAU * f1 * tj) * 0.55 + sin(TAU * f2 * tj) * 0.45) * env * amp
	return _encode_wav(buf, false, 0.80)


static func build_box_crash() -> AudioStreamWAV:
	# Heavy hollow timber crate crash + lid bounce
	var dur_sec: float = 0.52
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5203)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.78 + w * 0.22
		var low: float = sin(TAU * 92.0 * t) * exp(-t * 20.0) * 0.72
		var hollow: float = (sin(TAU * 210.0 * t) * 0.45 + sin(TAU * 338.0 * t) * 0.28) * exp(-t * 28.0)
		var rattle: float = lp * exp(-t * 24.0) * 0.52
		buf[i] = low + hollow + rattle
	# Secondary wooden bounce at 0.14s
	var bounce_start: int = int(0.14 * float(MIX_RATE))
	for j in range(int(0.16 * float(MIX_RATE))):
		var idx: int = bounce_start + j
		if idx >= n:
			break
		var tj: float = float(j) / float(MIX_RATE)
		buf[idx] += (sin(TAU * 145.0 * tj) * 0.5 + sin(TAU * 285.0 * tj) * 0.3) * exp(-tj * 35.0) * 0.45
	return _encode_wav(buf, false, 0.82)


static func build_book_thud() -> AudioStreamWAV:
	# Dense leather-bound tome slap + quick page flutter
	var dur_sec: float = 0.36
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5204)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.86 + w * 0.14
		var hp: float = w - hp_prev * 0.88
		hp_prev = w
		var slap: float = (sin(TAU * 105.0 * t) * 0.75 + lp * 0.55) * exp(-t * 32.0)
		var pages: float = 0.0
		if t > 0.045:
			var tp: float = t - 0.045
			pages = hp * exp(-tp * 14.0) * (0.55 + 0.45 * sin(TAU * 28.0 * tp)) * 0.28
		buf[i] = slap + pages
	return _encode_wav(buf, false, 0.78)


static func build_metal_clank() -> AudioStreamWAV:
	# Heavy cast-iron counterweight / crank-bolt clang
	var dur_sec: float = 0.58
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5205)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		var strike: float = w * exp(-t * 85.0) * 0.55 + sin(TAU * 132.0 * t) * exp(-t * 24.0) * 0.52
		# Inharmonic iron modes
		var ring: float = sin(TAU * 412.0 * t) * 0.42 * exp(-t * 8.5)
		ring += sin(TAU * 718.0 * t) * 0.30 * exp(-t * 11.0)
		ring += sin(TAU * 1195.0 * t) * 0.20 * exp(-t * 15.0)
		ring += sin(TAU * 1940.0 * t) * 0.12 * exp(-t * 22.0)
		buf[i] = strike + ring
	return _encode_wav(buf, false, 0.82)


static func build_curtain_drop() -> AudioStreamWAV:
	# Heavy velvet curtain billow + soft muffled floor collapse
	var dur_sec: float = 0.48
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5206)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.88 + w * 0.12
		lp2 = lp2 * 0.94 + lp1 * 0.06
		var whoosh: float = lp1 * sin(u * PI) * 0.62
		var thump: float = sin(TAU * 74.0 * t) * exp(-t * 16.0) * 0.58 + lp2 * exp(-t * 10.0) * 0.55
		buf[i] = whoosh + thump
	return _encode_wav(buf, false, 0.74)


static func build_chest_creak() -> AudioStreamWAV:
	# Antique hinged chest latch click + warm hollow oak lid groan
	var dur_sec: float = 0.56
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	# Crisp latch pop at start
	for i in range(int(0.03 * float(MIX_RATE))):
		var t: float = float(i) / float(MIX_RATE)
		buf[i] = (sin(TAU * 920.0 * t) * 0.5 + sin(TAU * 1760.0 * t) * 0.35) * exp(-t * 140.0) * 0.6
	_add_wood_creak(buf, int(0.04 * float(MIX_RATE)), 0.46, 210.0, 310.0, 0.55)
	return _encode_wav(buf, false, 0.72)


static func build_ladder_slide() -> AudioStreamWAV:
	# Library rolling ladder gliding along brass rail + solid wooden bumper stop
	var dur_sec: float = 0.66
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5208)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.75 + w * 0.25
		var roll_env: float = sin(minf(u / 0.85, 1.0) * PI)
		var wheel_mod: float = 0.75 + 0.25 * sin(TAU * 24.0 * t)
		var rail: float = (lp * 0.55 + sin(TAU * 320.0 * t) * 0.14) * roll_env * wheel_mod
		buf[i] = rail
	# Solid wooden stop thump at 0.52s
	var stop_idx: int = int(0.52 * float(MIX_RATE))
	for j in range(n - stop_idx):
		var tj: float = float(j) / float(MIX_RATE)
		buf[stop_idx + j] += (sin(TAU * 135.0 * tj) * 0.7 + sin(TAU * 270.0 * tj) * 0.3) * exp(-tj * 36.0) * 0.75
	return _encode_wav(buf, false, 0.74)


static func build_lock_click() -> AudioStreamWAV:
	# Crisp antique brass lock tumbler release ("ka-clack")
	var dur_sec: float = 0.22
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5209)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		var c1: float = (sin(TAU * 1120.0 * t) * 0.55 + w * 0.35) * exp(-t * 150.0)
		var c2: float = 0.0
		if t > 0.055:
			var t2: float = t - 0.055
			c2 = (sin(TAU * 780.0 * t2) * 0.5 + sin(TAU * 1680.0 * t2) * 0.4 + w * 0.25) * exp(-t2 * 95.0)
		buf[i] = c1 * 0.65 + c2 * 0.85
	return _encode_wav(buf, false, 0.74)


static func build_vine_grow() -> AudioStreamWAV:
	# Organic woody stem unfurl + lush leafy swell
	var dur_sec: float = 0.72
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5210)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + w * 0.28
		var bp: float = lp - hp_prev * 0.70
		hp_prev = lp
		var env: float = sin(u * PI)
		var flutter: float = 0.68 + 0.32 * sin(TAU * 13.0 * t)
		buf[i] = bp * env * flutter * 0.58
	_add_wood_creak(buf, int(0.05 * float(MIX_RATE)), 0.45, 140.0, 215.0, 0.28)
	return _encode_wav(buf, false, 0.66)


static func build_blocked_knock() -> AudioStreamWAV:
	# Distinct double muffled wooden knock when a puzzle interaction is still locked/blocked
	var dur_sec: float = 0.28
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var hits: Array[float] = [0.0, 0.11]
	for hi in range(hits.size()):
		var start: int = int(hits[hi] * float(MIX_RATE))
		var hz: float = 175.0 if hi == 0 else 152.0
		var dur: int = int(0.095 * float(MIX_RATE))
		for j in range(dur):
			var idx: int = start + j
			if idx >= n:
				break
			var tj: float = float(j) / float(MIX_RATE)
			var env: float = exp(-tj * 52.0)
			buf[idx] += (sin(TAU * hz * tj) * 0.68 + sin(TAU * hz * 1.95 * tj) * 0.25) * env * 0.72
	return _encode_wav(buf, false, 0.66)


static func build_door_unlock(is_future: bool, room_id: String = "room1") -> AudioStreamWAV:
	# Room-specific harmonic payoff: heavy brass bolt release + warm/melancholic bell-harp arpeggio
	# Stanza 1: Re minore | Stanza 2: La minore | Stanza 3: Sol minore | Stanza 4: Do maggiore risolutivo
	var dur_sec: float = 1.75 if room_id == "room4" else 1.65
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	# Heavy mechanical bolt slide & release at 0.0s
	for i in range(int(0.14 * float(MIX_RATE))):
		var t: float = float(i) / float(MIX_RATE)
		var bolt: float = (sin(TAU * 150.0 * t) * 0.55 + sin(TAU * 760.0 * t) * 0.26) * smoothstep(0.0, 0.008, t) * exp(-t * 38.0)
		buf[i] += bolt * 0.58

	var notes := PackedFloat32Array()
	match room_id:
		"room2":
			# Stanza 2 (Lo Studio): La minore (A minor add9)
			if is_future:
				notes = PackedFloat32Array([220.00, 261.63, 329.63, 392.00, 493.88, 659.25])
			else:
				notes = PackedFloat32Array([220.00, 261.63, 329.63, 440.00, 493.88, 659.25])
		"room3":
			# Stanza 3 (La Cucina): Sol minore (G minor add9)
			if is_future:
				notes = PackedFloat32Array([196.00, 233.08, 293.66, 349.23, 440.00, 587.33])
			else:
				notes = PackedFloat32Array([196.00, 233.08, 293.66, 392.00, 440.00, 587.33])
		"room4":
			# Stanza 4 (Sala da Musica): Do maggiore risolutivo (C major 9)
			if is_future:
				notes = PackedFloat32Array([261.63, 329.63, 392.00, 493.88, 523.25, 659.25, 783.99])
			else:
				notes = PackedFloat32Array([261.63, 329.63, 392.00, 523.25, 587.33, 659.25, 783.99])
		_:
			# Stanza 1 (Il Salotto): Re minore (D minor add9)
			if is_future:
				notes = PackedFloat32Array([293.66, 349.23, 440.00, 523.25, 659.25, 880.00])
			else:
				notes = PackedFloat32Array([293.66, 349.23, 440.00, 587.33, 659.25, 880.00])

	var step_sec: float = 0.112 if is_future else 0.095
	var start_sec: float = 0.12 if is_future else 0.10
	var note_dur: float = 1.28 if is_future else 1.20
	var detune: float = 0.996 if is_future else 1.0
	for k in range(notes.size()):
		var onset: int = int((start_sec + float(k) * step_sec) * float(MIX_RATE))
		_add_soft_bell_note(buf, onset, notes[k], note_dur, 0.23, detune, is_future)
	return _encode_wav(buf, false, 0.80)


# ==============================================================================
# MICRO-INTERACTIONS, PIANO & MEMORIES
# ==============================================================================

static func build_piano_note(key_index: int, is_past: bool) -> AudioStreamWAV:
	var idx_clamped: int = clampi(key_index, 0, PIANO_SCALE_HZ.size() - 1)
	var base_hz: float = PIANO_SCALE_HZ[idx_clamped]
	var dur_sec: float = 1.45 if is_past else 1.80
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(7000 + idx_clamped * 13 + (0 if is_past else 500))

	if is_past:
		# 1956: Warm felt-hammer acoustic upright piano (soft felt attack, zero click)
		var hm_lp: float = 0.0
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var attack: float = smoothstep(0.0, 0.014, t)
			var env1: float = attack * exp(-t * 2.15)
			var env2: float = attack * exp(-t * 3.8)
			var env3: float = attack * exp(-t * 6.5)
			hm_lp = hm_lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
			var hammer: float = hm_lp * smoothstep(0.0, 0.008, t) * exp(-t * 140.0) * 0.09
			var s: float = sin(TAU * base_hz * t) * 0.62 * env1
			s += sin(TAU * base_hz * 2.0 * t) * 0.26 * env2
			s += sin(TAU * base_hz * 3.0 * t) * 0.12 * env3
			s += sin(TAU * base_hz * 4.006 * t) * 0.05 * env3
			buf[i] = s + hammer
	else:
		# 2056: Slightly detuned, ghostly crystalline aged piano with shimmering overtones
		var cents_shift: float = -16.0 + float((idx_clamped * 7) % 19) * 1.6
		var detune: float = pow(2.0, cents_shift / 1200.0)
		var f1: float = base_hz * detune
		var f2: float = f1 * 1.0045 # Slightly out-of-tune unison string beating
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var attack: float = smoothstep(0.0, 0.018, t)
			var env1: float = attack * exp(-t * 1.55)
			var env_hi: float = attack * exp(-t * 2.8)
			var s: float = (sin(TAU * f1 * t) * 0.42 + sin(TAU * f2 * t) * 0.30) * env1
			s += sin(TAU * f1 * 2.01 * t) * 0.18 * env_hi
			s += sin(TAU * f1 * 3.04 * t) * 0.14 * env_hi
			s += sin(TAU * f1 * 5.08 * t) * 0.06 * attack * exp(-t * 4.5)
			buf[i] = s
	return _encode_wav(buf, false, 0.70)


static func build_broken_string_twang() -> AudioStreamWAV:
	var dur_sec: float = 0.75
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(210.0, 96.0, minf(t * 2.6, 1.0)) + sin(TAU * 18.0 * t) * 9.0
		phase += TAU * freq / float(MIX_RATE)
		var env: float = exp(-t * 4.4)
		buf[i] = (sin(phase) * 0.55 + sin(phase * 2.7) * 0.30 + sin(phase * 4.1) * 0.15) * env
	return _encode_wav(buf, false, 0.70)


static func build_vinyl_scratch() -> AudioStreamWAV:
	# Soft warm vinyl needle drop (smooth 26ms fade-in + 2-pass low-pass, zero sharp puff/screech)
	var dur_sec: float = 0.24
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(7701)
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.84 + w * 0.16
		var hz: float = lerpf(780.0, 340.0, u)
		phase += TAU * hz / float(MIX_RATE)
		var atk: float = smoothstep(0.0, 0.026, t)
		var rel: float = smoothstep(dur_sec, dur_sec - 0.036, t)
		var env: float = atk * rel * sin(u * PI)
		buf[i] = (lp * 0.42 + sin(phase) * 0.28) * env * 0.65
	for _pass in range(2):
		var s_prev: float = 0.0
		for i in range(n):
			s_prev = s_prev + 0.26 * (buf[i] - s_prev)
			buf[i] = s_prev
	return _encode_wav(buf, false, 0.42)


static func build_clock_knock(is_future: bool) -> AudioStreamWAV:
	# Room 2 grandfather clock tap: 1956 warm mahogany chime vs 2056 damp wood + eerie loose spring
	var dur_sec: float = 0.85 if is_future else 0.75
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(int(0.08 * float(MIX_RATE))):
		var t: float = float(i) / float(MIX_RATE)
		var wood_hz: float = 165.0 if is_future else 210.0
		buf[i] += sin(TAU * wood_hz * t) * exp(-t * 58.0) * 0.62
	if is_future:
		# Loose metallic coiled spring ring
		_add_soft_bell_note(buf, int(0.02 * float(MIX_RATE)), 488.0, 0.76, 0.28, 0.98, true)
		_add_soft_bell_note(buf, int(0.03 * float(MIX_RATE)), 736.0, 0.68, 0.18, 1.02, true)
	else:
		# Warm brass Westminster-style chime rod resonance
		_add_soft_bell_note(buf, int(0.02 * float(MIX_RATE)), 392.0, 0.68, 0.28, 1.0, false)
		_add_soft_bell_note(buf, int(0.02 * float(MIX_RATE)), 587.33, 0.62, 0.18, 1.0, false)
	return _encode_wav(buf, false, 0.72)


static func build_spore_puff() -> AudioStreamWAV:
	# 2056 glowing mushroom puff: soft airy burst + tiny shimmering bioluminescent sparkle
	var dur_sec: float = 0.42
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(205677)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.84 + w * 0.16
		var puff_env: float = (1.0 - exp(-t * 180.0)) * exp(-t * 14.0)
		buf[i] = lp * puff_env * 0.65
	_add_soft_bell_note(buf, int(0.03 * float(MIX_RATE)), 1174.66, 0.32, 0.16, 1.0, true)
	_add_soft_bell_note(buf, int(0.09 * float(MIX_RATE)), 1567.98, 0.28, 0.12, 1.0, true)
	return _encode_wav(buf, false, 0.60)


static func build_prop_bump(kind: String, is_future: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.24
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(absi(kind.hash()) % 8000 + (300 if is_future else 100))
	var lp: float = 0.0
	match kind:
		"yarn", "wool", "cushion":
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.025, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.91 + w * 0.09
				buf[i] = (lp * 0.65 + sin(TAU * 96.0 * t) * 0.35) * atk * exp(-t * 24.0)
		"tin", "metal", "can":
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.022, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.80 + w * 0.20
				var clink: float = sin(TAU * 680.0 * t) * 0.45 + sin(TAU * 1160.0 * t) * 0.28 + lp * 0.20 * exp(-t * 48.0)
				buf[i] = clink * atk * exp(-t * 18.0)
		"cup", "ceramic", "shard", "pot":
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.022, t)
				var clink: float = sin(TAU * 1280.0 * t) * 0.50 + sin(TAU * 2120.0 * t) * 0.30
				buf[i] = clink * atk * exp(-t * 28.0)
		_:
			# Book, wooden toy, spool, general small prop
			for i in range(n):
				var t: float = float(i) / float(MIX_RATE)
				var atk: float = smoothstep(0.0, 0.026, t)
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.82 + w * 0.18
				var hz: float = 195.0 if is_future else 230.0
				buf[i] = (sin(TAU * hz * t) * 0.52 + lp * 0.38) * atk * exp(-t * 30.0)
	# Gentle low-pass to round off prop bump attack
	var s_prev: float = 0.0
	for i in range(n):
		s_prev = s_prev + 0.34 * (buf[i] - s_prev)
		buf[i] = s_prev
	return _encode_wav(buf, false, 0.52)


static func build_puddle_drip() -> AudioStreamWAV:
	# Subtle quiet water droplet plop for 2056 falling puddle drops
	var dur_sec: float = 0.22
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(205691)
	_add_water_drip(buf, int(0.012 * float(MIX_RATE)), 740.0, 0.42, true, rng)
	var s_prev: float = 0.0
	for i in range(n):
		s_prev = s_prev + 0.30 * (buf[i] - s_prev)
		buf[i] = s_prev
	return _encode_wav(buf, false, 0.42)


static func build_key_chime() -> AudioStreamWAV:
	var dur_sec: float = 0.55
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	_add_soft_bell_note(buf, 0, 1318.51, 0.45, 0.30, 1.0, false)
	_add_soft_bell_note(buf, int(0.045 * float(MIX_RATE)), 1760.00, 0.46, 0.26, 1.0, false)
	_add_soft_bell_note(buf, int(0.095 * float(MIX_RATE)), 2093.00, 0.42, 0.20, 1.0, false)
	return _encode_wav(buf, false, 0.68)


static func build_interaction_confirm(is_future: bool, room_id: String = "room1") -> AudioStreamWAV:
	var dur_sec: float = 0.36
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var f1: float = 440.00
	var f2: float = 659.25
	match room_id:
		"room2":
			# La minore: A4 -> E5 / C5 -> E5
			f1 = 440.00 if is_future else 523.25
			f2 = 659.25
		"room3":
			# Sol minore: G4 -> D5 / Bb4 -> D5
			f1 = 392.00 if is_future else 466.16
			f2 = 587.33
		"room4":
			# Do maggiore: C5 -> G5 / E5 -> G5
			f1 = 523.25 if is_future else 659.25
			f2 = 783.99
		_:
			# Re minore: D5 -> A5 / F5 -> A5
			f1 = 587.33 if is_future else 698.46
			f2 = 880.00
	_add_soft_bell_note(buf, 0, f1, 0.28, 0.26, 1.0, is_future)
	_add_soft_bell_note(buf, int(0.06 * float(MIX_RATE)), f2, 0.27, 0.23, 1.0, is_future)
	return _encode_wav(buf, false, 0.62)


static func build_memory_chime() -> AudioStreamWAV:
	# Unmistakable 3-note nostalgic celesta discovery chime (F5 -> A5 -> D6), softly low-passed <= 2000 Hz
	var dur_sec: float = 1.15
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	_add_soft_bell_note(buf, 0, 698.46, 0.85, 0.30, 1.0, false)                        # F5
	_add_soft_bell_note(buf, int(0.13 * float(MIX_RATE)), 880.00, 0.88, 0.28, 1.0, false) # A5
	_add_soft_bell_note(buf, int(0.27 * float(MIX_RATE)), 1174.66, 0.84, 0.28, 1.0, true) # D6 shimmer
	var rc: float = 1.0 / (TAU * 1950.0)
	var dt: float = 1.0 / float(MIX_RATE)
	var alpha: float = dt / (rc + dt)
	var lp: float = 0.0
	for i in range(n):
		lp += alpha * (buf[i] - lp)
		buf[i] = lp
	return _encode_wav(buf, false, 0.66)


static func build_memory_echo() -> AudioStreamWAV:
	# Poetic warm chordal shimmer when inspecting an unlocked memory card
	var dur_sec: float = 1.25
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	_add_soft_bell_note(buf, 0, 440.00, 1.10, 0.24, 1.0, true)
	_add_soft_bell_note(buf, int(0.09 * float(MIX_RATE)), 587.33, 1.05, 0.24, 1.0, true)
	_add_soft_bell_note(buf, int(0.20 * float(MIX_RATE)), 698.46, 0.98, 0.22, 1.0, true)
	return _encode_wav(buf, false, 0.64)


static func build_echo_mrrp() -> AudioStreamWAV:
	# Soft, affectionate rising trill ("mrrp") for the silent echo-cat guide
	var dur_sec: float = 0.29
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var env: float = smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.42, u)
		var f0: float = lerpf(360.0, 620.0, smoothstep(0.0, 0.85, u))
		var trill: float = 0.80 + 0.20 * sin(TAU * 28.0 * t)
		phase += TAU * f0 / float(MIX_RATE)
		var raw: float = (sin(phase) * 0.72 + sin(phase * 2.0) * 0.18 + sin(phase * 3.0) * 0.08) * trill * env
		lp += (raw - lp) * 0.16
		buf[i] = lp
	return _encode_wav(buf, false, 0.62)


static func build_epilogue_phrase() -> AudioStreamWAV:
	# Warm, airy 7-note resolving piano/celesta phrase for Room 4's epilogue (zero crackle)
	var dur_sec: float = 3.60
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[Array] = [
		[0.00, 261.63, 1.45, 0.20, false], # C4
		[0.34, 329.63, 1.35, 0.19, false], # E4
		[0.68, 392.00, 1.35, 0.21, true],  # G4
		[1.06, 493.88, 1.45, 0.22, true],  # B4
		[1.48, 587.33, 1.45, 0.22, false], # D5
		[1.92, 523.25, 1.55, 0.24, true],  # C5
		[2.38, 659.25, 1.20, 0.22, true],  # E5
	]
	for item in notes:
		var start_s: float = float(item[0])
		var freq: float = float(item[1])
		var note_dur: float = float(item[2])
		var amp: float = float(item[3])
		var bright: bool = bool(item[4])
		_add_soft_bell_note(buf, int(start_s * float(MIX_RATE)), freq, note_dur, amp, 1.0, bright)
	# Warm bass pedal root (C3)
	_add_soft_bell_note(buf, 0, 130.81, 2.80, 0.16, 1.0, false)
	return _encode_wav(buf, false, 0.72)


# ==============================================================================
# INTERACTIVE PROP FOLEY (MONDO VIVO SANDBOX)
# ==============================================================================

static func build_ceramic_clink(is_glass: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.26
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var f1: float = 2380.0 if is_glass else 1640.0
	var f2: float = 3820.0 if is_glass else 2740.0
	var f3: float = 5140.0 if is_glass else 3980.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * (22.0 if is_glass else 30.0))
		var s: float = sin(TAU * f1 * t) * 0.48 + sin(TAU * f2 * t) * 0.34 + sin(TAU * f3 * t) * 0.18
		buf[i] = s * env
	return _encode_wav(buf, false, 0.56)


static func build_ceramic_shatter(is_glass: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.62
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(9102 if is_glass else 9101)
	var hp_prev: float = 0.0
	# Initial crisp fracture crack
	for i in range(int(0.14 * float(MIX_RATE))):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		var hp: float = w - hp_prev * 0.82
		hp_prev = w
		var env: float = exp(-t * 36.0)
		var ring: float = sin(TAU * (2650.0 if is_glass else 1720.0) * t) * 0.42
		buf[i] += (hp * 0.55 + ring) * env
	# Bouncing micro-shards settling on wood/tile
	var shard_count: int = 11 if is_glass else 9
	for s_idx in range(shard_count):
		var onset_s: float = 0.015 + float(s_idx) * rng.randf_range(0.028, 0.052)
		var start_i: int = int(onset_s * float(MIX_RATE))
		var f_base: float = rng.randf_range(2100.0, 4800.0) if is_glass else rng.randf_range(1250.0, 3150.0)
		var amp: float = rng.randf_range(0.16, 0.34) * (1.0 - float(s_idx) / float(shard_count + 2))
		var seg_n: int = mini(n - start_i, int(0.11 * float(MIX_RATE)))
		for j in range(seg_n):
			var tj: float = float(j) / float(MIX_RATE)
			var e: float = exp(-tj * rng.randf_range(34.0, 52.0))
			buf[start_i + j] += (sin(TAU * f_base * tj) * 0.65 + sin(TAU * f_base * 1.62 * tj) * 0.35) * e * amp
	return _encode_wav(buf, false, 0.72)


static func build_wall_thud() -> AudioStreamWAV:
	var dur_sec: float = 0.24
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(4211)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.86 + w * 0.14
		var thud: float = sin(TAU * 132.0 * t) * 0.60 + sin(TAU * 248.0 * t) * 0.28 + lp * 0.35
		buf[i] = thud * exp(-t * 32.0)
	# Subtle second settle knock against plaster
	var second_i: int = int(0.095 * float(MIX_RATE))
	for j in range(mini(n - second_i, int(0.09 * float(MIX_RATE)))):
		var tj: float = float(j) / float(MIX_RATE)
		buf[second_i + j] += sin(TAU * 168.0 * tj) * exp(-tj * 42.0) * 0.26
	return _encode_wav(buf, false, 0.64)


static func build_lamp_switch(is_future: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.26 if is_future else 0.14
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(6056 if is_future else 6019)
	if is_future:
		# Dry mechanical click + brief weak electrical spark/buzz
		var hp_prev: float = 0.0
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var w: float = rng.randf_range(-1.0, 1.0)
			var hp: float = w - hp_prev * 0.88
			hp_prev = w
			var click: float = sin(TAU * 1120.0 * t) * exp(-t * 95.0) * 0.50
			var buzz_env: float = exp(-absf(t - 0.075) * 28.0) * 0.42
			var buzz: float = (sin(TAU * 100.0 * t) * 0.4 + hp * 0.6) * buzz_env
			buf[i] = click + buzz
	else:
		# Crisp vintage brass toggle/pull-chain double click
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var c1: float = (sin(TAU * 1480.0 * t) * 0.5 + sin(TAU * 2860.0 * t) * 0.3) * exp(-t * 110.0)
			var c2: float = 0.0
			if t >= 0.032:
				var t2: float = t - 0.032
				c2 = (sin(TAU * 1920.0 * t2) * 0.55 + sin(TAU * 3420.0 * t2) * 0.35) * exp(-t2 * 90.0)
			buf[i] = c1 * 0.72 + c2 * 0.88
	return _encode_wav(buf, false, 0.64)


static func build_radio_toggle(is_future: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.72 if is_future else 1.15
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(195644 if not is_future else 205644)
	var lp: float = 0.0
	if is_future:
		# Dead tube radio: knob click + faint hollow static hum dying out
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var w: float = rng.randf_range(-1.0, 1.0)
			lp = lp * 0.78 + w * 0.22
			var click: float = sin(TAU * 780.0 * t) * exp(-t * 85.0) * 0.45
			var static_env: float = (1.0 - exp(-t * 40.0)) * exp(-t * 4.2)
			var hum: float = sin(TAU * 118.0 * t) * 0.24 + lp * 0.52
			buf[i] = click + hum * static_env * 0.65
	else:
		# Warm 1956 band-limited vintage jazz/salon chord phrase + soft tube crackle
		var notes: Array[float] = [392.00, 493.88, 587.33, 739.99, 659.25]
		for ni in range(notes.size()):
			var onset: int = int((0.06 + float(ni) * 0.145) * float(MIX_RATE))
			_add_soft_bell_note(buf, onset, notes[ni], 0.55, 0.22, 1.0, false)
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var w: float = rng.randf_range(-1.0, 1.0)
			lp = lp * 0.85 + w * 0.15
			var click: float = sin(TAU * 980.0 * t) * exp(-t * 95.0) * 0.35
			var env: float = sin(clampf(t / dur_sec, 0.0, 1.0) * PI)
			buf[i] = buf[i] * 0.88 + lp * 0.16 * env + click
	return _encode_wav(buf, false, 0.64)


static func build_faucet_splash(is_future: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.52
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(3306 if is_future else 3301)
	if is_future:
		# Rusty tap squeak + 2 hollow drips
		for i in range(int(0.11 * float(MIX_RATE))):
			var t: float = float(i) / float(MIX_RATE)
			buf[i] += sin(TAU * lerpf(620.0, 740.0, t / 0.11) * t) * exp(-t * 24.0) * 0.28
		_add_water_drip(buf, int(0.14 * float(MIX_RATE)), 820.0, 0.34, true, rng)
		_add_water_drip(buf, int(0.32 * float(MIX_RATE)), 960.0, 0.26, true, rng)
	else:
		# Crisp faucet splash + bubbly sink runoff
		var lp: float = 0.0
		for i in range(n):
			var t: float = float(i) / float(MIX_RATE)
			var w: float = rng.randf_range(-1.0, 1.0)
			lp = lp * 0.72 + w * 0.28
			var splash_env: float = (1.0 - exp(-t * 55.0)) * exp(-t * 6.5)
			buf[i] = lp * splash_env * 0.58
		_add_water_drip(buf, int(0.08 * float(MIX_RATE)), 1180.0, 0.22, false, rng)
		_add_water_drip(buf, int(0.21 * float(MIX_RATE)), 1420.0, 0.18, false, rng)
		_add_water_drip(buf, int(0.34 * float(MIX_RATE)), 1040.0, 0.16, false, rng)
	return _encode_wav(buf, false, 0.64)


static func build_drawer_slide() -> AudioStreamWAV:
	var dur_sec: float = 0.38
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(5120)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.84 + w * 0.16
		var slide_env: float = sin(u * PI)
		var rub: float = lp * 0.52 + sin(TAU * 155.0 * t) * 0.18
		buf[i] = rub * slide_env * 0.70
	# Soft wood stop knock near end
	var stop_i: int = int(0.29 * float(MIX_RATE))
	for j in range(mini(n - stop_i, int(0.08 * float(MIX_RATE)))):
		var tj: float = float(j) / float(MIX_RATE)
		buf[stop_i + j] += sin(TAU * 142.0 * tj) * exp(-tj * 42.0) * 0.45
	return _encode_wav(buf, false, 0.62)


static func build_violin_pluck(pitch_idx: int) -> AudioStreamWAV:
	# Real violin pizzicato open strings: G3, D4, A4, E5
	var freqs: Array[float] = [196.00, 293.66, 440.00, 659.25]
	var f0: float = freqs[clampi(pitch_idx, 0, freqs.size() - 1)]
	var dur_sec: float = 0.85
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = minf(t / 0.004, 1.0)
		var s: float = sin(TAU * f0 * t) * 0.52 * exp(-t * 3.8)
		s += sin(TAU * f0 * 2.0 * t) * 0.28 * exp(-t * 6.2)
		s += sin(TAU * f0 * 3.0 * t) * 0.14 * exp(-t * 9.5)
		s += sin(TAU * f0 * 4.0 * t) * 0.06 * exp(-t * 14.0)
		buf[i] = s * attack
	return _encode_wav(buf, false, 0.68)


static func build_metronome_tick(accent: bool) -> AudioStreamWAV:
	var dur_sec: float = 0.09
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var f1: float = 1520.0 if accent else 1180.0
	var f2: float = 2640.0 if accent else 2080.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 72.0)
		buf[i] = (sin(TAU * f1 * t) * 0.62 + sin(TAU * f2 * t) * 0.38) * env
	return _encode_wav(buf, false, 0.58)


static func build_kibble_rattle() -> AudioStreamWAV:
	var dur_sec: float = 0.36
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(8422)
	for k in range(14):
		var onset_s: float = float(k) * rng.randf_range(0.014, 0.026)
		var start_i: int = int(onset_s * float(MIX_RATE))
		var hz: float = rng.randf_range(920.0, 2180.0)
		var amp: float = rng.randf_range(0.14, 0.30)
		var seg_n: int = mini(n - start_i, int(0.032 * float(MIX_RATE)))
		for j in range(seg_n):
			var tj: float = float(j) / float(MIX_RATE)
			buf[start_i + j] += sin(TAU * hz * tj) * exp(-tj * 95.0) * amp
	return _encode_wav(buf, false, 0.60)


static func build_globe_spin() -> AudioStreamWAV:
	var dur_sec: float = 0.68
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(6410)
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.88 + w * 0.12
		var hz: float = lerpf(320.0, 115.0, u)
		phase += TAU * hz / float(MIX_RATE)
		var env: float = (1.0 - exp(-t * 45.0)) * exp(-t * 3.8)
		buf[i] = (lp * 0.55 + sin(phase) * 0.32) * env
	return _encode_wav(buf, false, 0.56)


static func build_pot_lid_clank() -> AudioStreamWAV:
	var dur_sec: float = 0.44
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for hit in range(3):
		var onset: int = int((float(hit) * 0.095) * float(MIX_RATE))
		var amp: float = 0.58 if hit == 0 else (0.34 if hit == 1 else 0.18)
		var seg_n: int = mini(n - onset, int(0.18 * float(MIX_RATE)))
		for j in range(seg_n):
			var tj: float = float(j) / float(MIX_RATE)
			var s: float = sin(TAU * 720.0 * tj) * 0.46 + sin(TAU * 1390.0 * tj) * 0.32 + sin(TAU * 2180.0 * tj) * 0.22
			buf[onset + j] += s * exp(-tj * 22.0) * amp
	return _encode_wav(buf, false, 0.64)


static func _add_felt_piano_note(buf: PackedFloat32Array, start_sec: float, freq: float, dur_sec: float, amp: float) -> void:
	var start_i: int = int(start_sec * float(MIX_RATE))
	var seg_n: int = int(dur_sec * float(MIX_RATE))
	var n: int = buf.size()
	var end_i: int = mini(n, start_i + seg_n)
	if start_i >= n or end_i <= start_i:
		return
	var felt_decay: float = clampf(freq / 260.0, 0.85, 2.15)
	var ph1: float = 0.0
	var ph2: float = 0.0
	var ph3: float = 0.0
	var inv_sr: float = 1.0 / float(MIX_RATE)
	var d1: float = TAU * freq * inv_sr
	var d2: float = TAU * freq * 2.0012 * inv_sr
	var d3: float = TAU * freq * 3.0025 * inv_sr
	for idx in range(start_i, end_i):
		var t: float = float(idx - start_i) * inv_sr
		var attack: float = 1.0 - exp(-t * 48.0)
		var env: float = attack * exp(-t * (0.95 + 0.55 * felt_decay))
		var s: float = sin(ph1) * 0.72 + sin(ph2) * 0.20 * exp(-t * 2.4) + sin(ph3) * 0.06 * exp(-t * 4.2)
		ph1 += d1
		ph2 += d2
		ph3 += d3
		# Tiny soft felt hammer puff (no metallic click)
		if t < 0.018:
			s += sin(t * TAU * 195.0) * (1.0 - t / 0.018) * 0.09
		buf[idx] += s * env * amp


static func _add_celesta_lunar_note(buf: PackedFloat32Array, start_sec: float, freq: float, dur_sec: float, amp: float) -> void:
	var start_i: int = int(start_sec * float(MIX_RATE))
	var seg_n: int = int(dur_sec * float(MIX_RATE))
	var n: int = buf.size()
	var end_i: int = mini(n, start_i + seg_n)
	if start_i >= n or end_i <= start_i:
		return
	var inv_sr: float = 1.0 / float(MIX_RATE)
	var d1: float = TAU * freq * inv_sr
	var d2: float = TAU * freq * 2.0 * inv_sr
	var d3: float = TAU * freq * 4.006 * inv_sr
	var ph1: float = 0.0
	var ph2: float = 0.0
	var ph3: float = 0.0
	for idx in range(start_i, end_i):
		var t: float = float(idx - start_i) * inv_sr
		var attack: float = 1.0 - exp(-t * 28.0)
		var shimmer: float = 0.88 + 0.12 * sin(t * TAU * 3.1)
		var env: float = attack * exp(-t * 1.15) * shimmer
		var s: float = sin(ph1) * 0.68 + sin(ph2) * 0.22 * exp(-t * 1.8) + sin(ph3) * 0.08 * exp(-t * 3.5)
		ph1 += d1
		ph2 += d2
		ph3 += d3
		buf[idx] += s * env * amp


static func _add_lunar_pad_chord(buf: PackedFloat32Array, start_sec: float, freqs: Array[float], dur_sec: float, amp: float) -> void:
	var start_i: int = int(start_sec * float(MIX_RATE))
	var seg_n: int = int(dur_sec * float(MIX_RATE))
	var n: int = buf.size()
	var end_i: int = mini(n, start_i + seg_n)
	if start_i >= n or end_i <= start_i:
		return
	var inv_sr: float = 1.0 / float(MIX_RATE)
	var cnt: int = freqs.size()
	var phases := PackedFloat32Array()
	phases.resize(cnt)
	var detunes := PackedFloat32Array()
	detunes.resize(cnt)
	for fi in range(cnt):
		detunes[fi] = 1.0 + (float(fi) - 1.5) * 0.0014
	for idx in range(start_i, end_i):
		var t: float = float(idx - start_i) * inv_sr
		var u: float = t / maxf(dur_sec, 0.01)
		var env: float = sin(clampf(u, 0.0, 1.0) * PI)
		env = env * env
		var s: float = 0.0
		for fi in range(cnt):
			var ph: float = phases[fi]
			s += sin(ph) * 0.62 + sin(ph * 2.002) * 0.14
			phases[fi] = ph + TAU * freqs[fi] * detunes[fi] * inv_sr
		buf[idx] += (s / maxf(float(cnt), 1.0)) * env * amp


static func build_music_layer(room_id: String, is_future: bool) -> AudioStreamWAV:
	# Exact 14.0s loop length (after 1.2s equal-power crossfade) locked across both eras
	var loop_sec: float = 14.0
	var xfade_sec: float = 1.2
	var raw_len: int = int((loop_sec + xfade_sec) * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(raw_len)

	# Shared harmonic progression and sparse note timing per room (D minor / F major arc)
	var chords: Array[Array] = []
	var motif: Array[Array] = []
	match room_id:
		"room2":
			# Slow contemplative counterpoint
			chords = [
				[0.0, [146.83, 220.00, 261.63, 329.63]], # Dm9
				[3.5, [174.61, 220.00, 261.63, 329.63]], # Fmaj7
				[7.0, [130.81, 196.00, 261.63, 329.63]], # C
				[10.5, [196.00, 233.08, 293.66, 349.23]], # Gm7
			]
			motif = [
				[0.55, 523.25, 2.8, 0.36],
				[2.10, 440.00, 2.6, 0.30],
				[4.30, 392.00, 3.0, 0.34],
				[7.40, 440.00, 2.8, 0.32],
				[8.95, 523.25, 2.6, 0.28],
				[11.20, 349.23, 3.2, 0.34],
			]
		"room3":
			# Warmer, open harmony (F major)
			chords = [
				[0.0, [174.61, 261.63, 329.63, 440.00]], # Fmaj7
				[3.5, [220.00, 261.63, 329.63, 392.00]], # Am7
				[7.0, [116.54, 174.61, 233.08, 293.66]], # Bbmaj7
				[10.5, [130.81, 196.00, 261.63, 329.63]], # C6
			]
			motif = [
				[0.45, 523.25, 2.8, 0.34],
				[1.60, 587.33, 2.5, 0.30],
				[4.05, 659.25, 3.0, 0.32],
				[7.45, 587.33, 2.6, 0.34],
				[9.10, 440.00, 2.8, 0.30],
				[11.10, 523.25, 3.1, 0.32],
			]
		"room4":
			# Fuller tender motif preparing the Epilogue
			chords = [
				[0.0, [146.83, 220.00, 261.63, 329.63]], # Dm9
				[3.5, [116.54, 174.61, 233.08, 293.66]], # Bbmaj7
				[7.0, [174.61, 220.00, 261.63, 349.23]], # Fmaj7
				[10.5, [164.81, 220.00, 293.66, 392.00]], # A7sus4/E
			]
			motif = [
				[0.35, 587.33, 2.8, 0.38],
				[1.45, 659.25, 2.6, 0.34],
				[2.45, 523.25, 2.8, 0.30],
				[3.95, 587.33, 2.9, 0.36],
				[5.35, 440.00, 2.8, 0.30],
				[7.35, 523.25, 2.8, 0.36],
				[8.75, 659.25, 2.6, 0.34],
				[10.95, 587.33, 3.2, 0.36],
				[12.35, 440.00, 2.8, 0.28],
			]
		_:
			# room1 — intimate, essential, wide breathing silences
			chords = [
				[0.0, [146.83, 220.00, 261.63]], # Dm7
				[3.5, [116.54, 174.61, 233.08]], # Bb
				[7.0, [196.00, 233.08, 293.66]], # Gm
				[10.5, [220.00, 293.66, 329.63]], # Asus4
			]
			motif = [
				[0.85, 440.00, 2.9, 0.34],
				[4.35, 523.25, 2.8, 0.32],
				[7.95, 440.00, 2.7, 0.28],
				[11.40, 392.00, 3.0, 0.30],
			]

	if is_future:
		for ch in chords:
			var t0: float = float(ch[0])
			var notes_arr: Array = ch[1] as Array
			var freqs: Array[float] = []
			for nf in notes_arr:
				freqs.append(float(nf))
			_add_lunar_pad_chord(buf, t0, freqs, 4.3, 0.34)
		for mn in motif:
			var mt: float = float(mn[0])
			var mf: float = float(mn[1]) * 2.0 # airy octave-up celesta shimmer
			var md: float = float(mn[2])
			var ma: float = float(mn[3])
			_add_celesta_lunar_note(buf, mt, mf, md, ma * 0.48)
			# Soft distant echo reflection inside the room
			_add_celesta_lunar_note(buf, mt + 0.42, mf, md * 0.75, ma * 0.14)
	else:
		for ch in chords:
			var t0: float = float(ch[0])
			var notes_arr: Array = ch[1] as Array
			for ni in range(notes_arr.size()):
				var nf: float = float(notes_arr[ni])
				_add_felt_piano_note(buf, t0 + float(ni) * 0.16, nf, 3.9, 0.28 if ni == 0 else 0.20)
		for mn in motif:
			_add_felt_piano_note(buf, float(mn[0]), float(mn[1]), float(mn[2]), float(mn[3]) * 0.72)

	# Warm low-pass shaping: felt piano ~1800 Hz, muted celesta/pad ~3100 Hz
	var cutoff_hz: float = 3100.0 if is_future else 1800.0
	var rc: float = 1.0 / (TAU * cutoff_hz)
	var dt_s: float = 1.0 / float(MIX_RATE)
	var alpha: float = dt_s / (rc + dt_s)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(raw_len):
		lp1 += alpha * (buf[i] - lp1)
		lp2 += alpha * (lp1 - lp2)
		buf[i] = lp2

	var looped := _seamless_loop(buf, xfade_sec)
	return _encode_wav(looped, true, 0.62)


static func build_soft_meow(variant: int, is_sol: bool, is_echo: bool = false) -> AudioStreamWAV:
	# 4 delicate, warm, low-passed feline vocalizations (+70ms rounder body, 45ms gentle attack, smoother pitch curve, 1300 Hz LP)
	var v: int = posmod(variant, 4)
	var dur_sec: float = 1.05 if is_echo else (0.71 if v == 3 else 0.59)
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(7100 + v * 37 + (0 if is_sol else 19) + (113 if is_echo else 0))

	var base_pitch: float = 325.0 if is_sol else 390.0
	var phase: float = 0.0
	var inv_sr: float = 1.0 / float(MIX_RATE)
	var core_dur: float = 0.65 if v == 3 else 0.53
	var breath_lp: float = 0.0
	var lp1: float = 0.0
	var lp2: float = 0.0

	for i in range(n):
		var t: float = float(i) * inv_sr
		var sample: float = 0.0
		if t <= core_dur:
			var u: float = t / maxf(core_dur, 0.01)
			var atk: float = smoothstep(0.0, 0.045, t)
			var f_now: float = base_pitch
			var env: float = 0.0
			match v:
				0: # Gentle warm mrrp with soft rounded downward settle
					f_now = base_pitch * (0.94 + 0.16 * sin(u * PI * 0.80) - 0.09 * u)
					var trill: float = 0.84 + 0.16 * sin(t * TAU * 23.0)
					env = atk * pow(maxf(sin(u * PI), 0.0), 0.92) * trill
				1: # Soft classic meow with gentler natural downward glissando
					f_now = base_pitch * (1.03 - 0.17 * u + 0.06 * sin(u * PI))
					env = atk * exp(-maxf(0.0, u - 0.20) * 2.5) * smoothstep(1.0, 0.74, u)
				2: # Quiet sighing mew
					f_now = base_pitch * (1.02 - 0.18 * u)
					env = atk * pow(maxf(sin(u * PI), 0.0), 0.95) * 0.86
				_: # Two-part friendly soft trill-meow
					if u < 0.44:
						var u1: float = u / 0.44
						f_now = base_pitch * (0.93 + 0.10 * u1)
						env = atk * sin(u1 * PI) * 0.68
					else:
						var u2: float = (u - 0.44) / 0.56
						f_now = base_pitch * (1.04 - 0.16 * u2)
						env = smoothstep(0.44, 0.51, u) * sin(u2 * PI) * 0.88
			phase += TAU * f_now * inv_sr
			# Warm lower vocal formant (no shrill upper partials)
			var voice: float = sin(phase) * 0.72 + sin(phase * 2.0) * 0.18 * (1.0 - 0.35 * u) + sin(phase * 2.8) * 0.04
			var w: float = rng.randf_range(-1.0, 1.0)
			breath_lp = breath_lp * 0.91 + w * 0.09
			sample = (voice + breath_lp * 0.07) * env * 0.66
		buf[i] = sample

	# Smooth 2-pass low-pass strictly at 1300 Hz (1080 Hz for echo)
	var cutoff_hz: float = 1080.0 if is_echo else 1300.0
	var rc: float = 1.0 / (TAU * cutoff_hz)
	var alpha: float = inv_sr / (rc + inv_sr)
	for i in range(n):
		lp1 += alpha * (buf[i] - lp1)
		lp2 += alpha * (lp1 - lp2)
		buf[i] = lp2

	if is_echo:
		var taps_s: Array[float] = [0.16, 0.31, 0.47]
		var taps_g: Array[float] = [0.42, 0.24, 0.14]
		for ti in range(taps_s.size()):
			var d_i: int = int(taps_s[ti] * float(MIX_RATE))
			var g: float = taps_g[ti]
			for i in range(n - 1, d_i - 1, -1):
				buf[i] += buf[i - d_i] * g

	return _encode_wav(buf, false, 0.41 if is_echo else 0.47)


static func build_cello_pluck(pitch_idx: int) -> AudioStreamWAV:
	# Real cello pizzicato open strings: C2, G2, D3, A3
	var freqs: Array[float] = [65.41, 98.00, 146.83, 220.00]
	var f0: float = freqs[clampi(pitch_idx, 0, freqs.size() - 1)]
	var dur_sec: float = 1.25
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = smoothstep(0.0, 0.010, t)
		var s: float = sin(TAU * f0 * t) * 0.56 * exp(-t * 2.4)
		s += sin(TAU * f0 * 2.0 * t) * 0.30 * exp(-t * 4.2)
		s += sin(TAU * f0 * 3.0 * t) * 0.16 * exp(-t * 6.5)
		s += sin(TAU * f0 * 4.0 * t) * 0.08 * exp(-t * 10.0)
		# Soft wooden bridge resonance
		s += sin(TAU * (f0 * 1.5) * t) * 0.05 * exp(-t * 12.0)
		buf[i] = s * attack
	return _encode_wav(buf, false, 0.74)


static func build_radio_station(station_idx: int) -> AudioStreamWAV:
	# Warm band-limited looping vintage radio stations (1: '50s jazz/waltz, 2: weather murmur, 3: night shortwave)
	var dur_sec: float = 3.20
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(195600 + station_idx * 97)
	var lp: float = 0.0
	var lp2: float = 0.0
	var inv_sr: float = 1.0 / float(MIX_RATE)

	match station_idx:
		1:
			# Station 1: Muffled '50s salon waltz chords + gentle tube warmth
			var chords: Array = [
				[261.63, 329.63, 392.00, 493.88],
				[293.66, 349.23, 440.00, 523.25],
				[196.00, 293.66, 392.00, 493.88],
				[261.63, 329.63, 392.00, 493.88],
			]
			for ci in range(4):
				var t0: float = float(ci) * 0.80
				var ch: Array = chords[ci]
				for nj in range(ch.size()):
					_add_felt_piano_note(buf, t0 + float(nj) * 0.05, float(ch[nj]), 0.78, 0.14)
				_add_soft_bell_note(buf, int((t0 + 0.36) * float(MIX_RATE)), float(ch[3]) * 1.5, 0.42, 0.06, 1.0, false)
			for i in range(n):
				var t: float = float(i) * inv_sr
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.88 + w * 0.12
				var crackle: float = 0.0
				if rng.randf() > 0.9992:
					crackle = rng.randf_range(-0.18, 0.18)
				buf[i] = buf[i] * 0.65 + lp * 0.12 + crackle + sin(TAU * 60.0 * t) * 0.02
		2:
			# Station 2: Warm distant weather murmur (soft formant-swept noise + soft hum)
			var f_phase: float = 0.0
			for i in range(n):
				var t: float = float(i) * inv_sr
				var w: float = rng.randf_range(-1.0, 1.0)
				var cadence: float = 0.55 + 0.45 * sin(TAU * 1.85 * t + sin(TAU * 0.65 * t) * 2.2)
				var word_gate: float = clampf(sin(TAU * 3.1 * t) * 0.5 + 0.55, 0.15, 1.0) * clampf(sin(TAU * 0.45 * t) * 0.4 + 0.75, 0.2, 1.0)
				var cutoff: float = lerpf(0.06, 0.22, cadence)
				lp = lp * (1.0 - cutoff) + w * cutoff
				lp2 = lp2 * 0.86 + lp * 0.14
				f_phase += TAU * (138.0 + sin(TAU * 1.4 * t) * 24.0) * inv_sr
				var murmur: float = (lp2 * 0.78 + sin(f_phase) * 0.10) * word_gate
				buf[i] = murmur * 0.52 + lp * 0.08
		_:
			# Station 3: Nocturnal shortwave carrier sweep + soft rhythmic pulses
			var ph: float = 0.0
			for i in range(n):
				var t: float = float(i) * inv_sr
				var w: float = rng.randf_range(-1.0, 1.0)
				lp = lp * 0.82 + w * 0.18
				var sw_hz: float = 520.0 + sin(TAU * 0.3125 * t) * 220.0 + sin(TAU * 1.25 * t) * 28.0
				ph += TAU * sw_hz * inv_sr
				var pulse_gate: float = 1.0 if fmod(t, 0.80) < 0.14 or (fmod(t, 0.80) > 0.24 and fmod(t, 0.80) < 0.32) else 0.0
				var env_p: float = smoothstep(0.0, 0.02, fmod(t, 0.80))
				var tone: float = sin(ph) * 0.12 + sin(TAU * 784.0 * t) * pulse_gate * env_p * 0.12
				buf[i] = lp * 0.24 + tone

	# Crossfade loop seam softly (120ms)
	var fade_n: int = mini(n / 4, int(0.12 * float(MIX_RATE)))
	for fi in range(fade_n):
		var a: float = float(fi) / float(fade_n)
		buf[fi] = lerpf(buf[n - fade_n + fi], buf[fi], a)
	return _encode_wav(buf, true, 0.42)


static func build_faucet_stream() -> AudioStreamWAV:
	# Gentle looping running kitchen faucet water stream + soft sink bubbles
	var dur_sec: float = 2.40
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(3399)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.68 + w * 0.32
		var hp: float = lp - hp_prev * 0.55
		hp_prev = lp
		var shimmer: float = 0.82 + 0.18 * sin(TAU * 2.5 * t)
		buf[i] = hp * 0.34 * shimmer
	for b in range(18):
		var idx: int = int(rng.randf_range(0.04, dur_sec - 0.18) * float(MIX_RATE))
		_add_water_drip(buf, idx, rng.randf_range(920.0, 1680.0), rng.randf_range(0.06, 0.12), false, rng)
	var fade_n: int = mini(n / 4, int(0.12 * float(MIX_RATE)))
	for fi in range(fade_n):
		var a: float = float(fi) / float(fade_n)
		buf[fi] = lerpf(buf[n - fade_n + fi], buf[fi], a)
	return _encode_wav(buf, true, 0.36)


static func build_box_rustle(kind: String) -> AudioStreamWAV:
	var dur_sec: float = 0.34
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var seed_val: int = 9101
	var cutoff: float = 0.22
	var thump_hz: float = 115.0
	match kind:
		"wicker":
			seed_val = 9102
			cutoff = 0.34
			thump_hz = 165.0
		"velvet":
			seed_val = 9103
			cutoff = 0.12
			thump_hz = 96.0
		"wood":
			seed_val = 9104
			cutoff = 0.18
			thump_hz = 140.0
	var rng := _make_rng(seed_val)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur_sec
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * (1.0 - cutoff) + w * cutoff
		var env: float = sin(u * PI) * (0.72 + 0.28 * sin(TAU * 14.0 * t))
		var thump: float = sin(TAU * thump_hz * t) * exp(-t * 28.0) * 0.32
		var creak: float = (sin(TAU * 420.0 * t) * exp(-t * 36.0) * 0.16) if kind == "wicker" else 0.0
		buf[i] = lp * env * 0.68 + thump + creak
	return _encode_wav(buf, false, 0.56)


static func build_pendulum_echo_reverb() -> AudioStreamWAV:
	# Rintocco grave e cavernoso di pendola con coda riverberata 1956->2056
	var dur_sec: float = 2.80
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var taps: Array[float] = [0.0, 0.24, 0.52, 0.84, 1.22, 1.66]
	var gains: Array[float] = [1.0, 0.62, 0.42, 0.28, 0.18, 0.10]
	for ti in range(taps.size()):
		var start_idx: int = int(taps[ti] * float(MIX_RATE))
		var g: float = gains[ti]
		_add_soft_bell_note(buf, start_idx, 146.83, 1.35, 0.55 * g, 0.996, true)
		_add_soft_bell_note(buf, start_idx, 293.66, 1.05, 0.34 * g, 1.004, true)
		_add_soft_bell_note(buf, start_idx + int(0.02 * float(MIX_RATE)), 440.00, 0.72, 0.18 * g, 1.0, true)
	var lp: float = 0.0
	for i in range(n):
		lp = lp * 0.62 + buf[i] * 0.38
		buf[i] = lp
	return _encode_wav(buf, false, 0.72)


static func build_secret_chord_shimmer() -> AudioStreamWAV:
	# Accordo luminoso feltrato Fmaj9 per il segreto delle 4 note distinte sul pianoforte
	var dur_sec: float = 2.20
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var freqs: Array[float] = [261.63, 329.63, 392.00, 523.25, 659.25]
	for idx in range(freqs.size()):
		var t_on: float = float(idx) * 0.045
		_add_felt_piano_note(buf, t_on, freqs[idx], 1.75 - t_on * 0.3, 0.32 - float(idx) * 0.025)
		_add_soft_bell_note(buf, int((t_on + 0.02) * float(MIX_RATE)), freqs[idx] * 2.0, 0.95, 0.12, 1.002, false)
	return _encode_wav(buf, false, 0.68)


static func build_shutter_click() -> AudioStreamWAV:
	# Scatto otturatore meccanico vintage (doppia lamina + lieve molla smorzata in ottone)
	var dur_sec: float = 0.24
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(195655)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var w: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.64 + w * 0.36
		var c1: float = (sin(TAU * 1420.0 * t) * 0.42 + sin(TAU * 2680.0 * t) * 0.22 + lp * 0.56) * smoothstep(0.0, 0.004, t) * exp(-t * 135.0)
		var c2: float = 0.0
		if t > 0.048:
			var t2: float = t - 0.048
			c2 = (sin(TAU * 980.0 * t2) * 0.44 + sin(TAU * 1940.0 * t2) * 0.20 + lp * 0.38) * smoothstep(0.0, 0.005, t2) * exp(-t2 * 92.0)
		var spring: float = sin(TAU * 360.0 * t) * exp(-t * 32.0) * 0.22
		buf[i] = c1 * 0.72 + c2 * 0.64 + spring
	var s_prev: float = 0.0
	for i in range(n):
		s_prev = s_prev + 0.46 * (buf[i] - s_prev)
		buf[i] = s_prev
	return _encode_wav(buf, false, 0.62)


static func build_wood_creak() -> AudioStreamWAV:
	# Breve scricchiolio caldo di legno che si assesta (casa vecchia 2056, -22 dB sul bus SFX riverberato)
	var dur_sec: float = 0.72
	var n: int = int(dur_sec * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := _make_rng(205601)
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = smoothstep(0.0, 0.08, t) * smoothstep(dur_sec, 0.22, t)
		var rate: float = lerpf(118.0, 74.0, t / dur_sec) + sin(t * 21.0) * 14.0
		phase += TAU * rate / float(MIX_RATE)
		var stick_slip: float = pow(maxf(0.0, sin(phase)), 3.0)
		var noise: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.78 + noise * 0.22
		var body: float = sin(TAU * lerpf(210.0, 155.0, t / dur_sec) * t) * 0.42 + lp * 0.35
		buf[i] = body * stick_slip * env
	var s_prev: float = 0.0
	for i in range(n):
		s_prev = s_prev + 0.28 * (buf[i] - s_prev)
		buf[i] = s_prev
	return _encode_wav(buf, false, 0.48)


