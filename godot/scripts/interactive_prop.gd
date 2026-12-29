class_name InteractiveProp
extends Node3D

## Sistema unificato e leggero di prop fisicamente reattivi ("Mondo Vivo" Cat Sandbox).
## Zero RigidBody3D, zero GPUParticles3D: cinematica deterministica + Tween + gravita' da bordo mobile.
## Compatibile con Desktop forward_plus, Android gl_compatibility (GLES3) e WebGL2.

signal shake_requested(intensity: float, duration: float)
signal fragile_shattered()

enum Behavior {
	FRAGILE,
	TUMBLE_ROLL,
	SWAY_TILT,
	TOGGLE_MECHANISM,
	SOFT_CAT,
	SPLASH_SPORE,
}

static var _cached_shard_box: BoxMesh
static var _cached_shard_prism: PrismMesh
static var _cached_stain_cyl: CylinderMesh
static var _cached_particle_quad: QuadMesh
static var _cached_particle_cube: BoxMesh

var behavior: int = Behavior.TUMBLE_ROLL
var era_mode: String = "both" # "both", "past", "future"
var visual_root: Node3D
var toggle_node: Node3D
var toggle_light: Light3D
var toggle_halo: MeshInstance3D

# Geometria di appoggio e interazione
var has_surface: bool = false
var surface_bounds: Rect2 = Rect2()
var surface_y: float = 0.0
var floor_y: float = 0.0
var bump_radius: float = 0.24
var paw_radius: float = 1.18
var height_tolerance: float = 0.58
var allow_bump: bool = true

# Parametri per sottotipo
var roll_mode: bool = false
var is_paper: bool = false
var fragile_kind: String = "ceramic" # "ceramic", "glass", "terracotta", "ink", "tea"
var shard_color: Color = Color(0.68, 0.63, 0.56)
var stain_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var sound_kind: String = "wood"
var sway_is_painting: bool = false
var toggle_kind: String = "lamp" # "lamp", "radio", "faucet", "drawer", "violin", "metronome", "globe", "pot_lid", "clock"
var slide_offset: Vector3 = Vector3(0.0, 0.0, 0.16)
var splash_kind: String = "kibble" # "kibble", "water", "spore", "embers"
var base_scale: Vector3 = Vector3.ONE
var base_rotation: Vector3 = Vector3.ZERO
var base_toggle_pos: Vector3 = Vector3.ZERO

# Stato dinamico leggero
var _vel_xz: Vector2 = Vector2.ZERO
var _vel_y: float = 0.0
var _falling: bool = false
var _on_floor: bool = false
var _broken: bool = false
var _toggled: bool = false
var _tilt_dir: float = 1.0
var _paint_tilt_z: float = 0.0
var _hit_cd: float = 0.0
var _flutter_t: float = 0.0
var _violin_note_idx: int = 0
var _metro_phase: float = 0.0
var _metro_tick_acc: float = 0.0
var _metro_accent: bool = false
var _capture_native: bool = false
var _mischief_recorded: bool = false


func _ready() -> void:
	_capture_native = OS.get_cmdline_args().has("--capture-native-screenshots")
	base_scale = scale
	base_rotation = rotation
	if toggle_node != null:
		base_toggle_pos = toggle_node.position
	_on_floor = not has_surface
	if era_mode == "future":
		visible = false


static func _ensure_shared_meshes() -> void:
	if _cached_shard_box == null:
		_cached_shard_box = BoxMesh.new()
		_cached_shard_box.size = Vector3(0.062, 0.016, 0.052)
	if _cached_shard_prism == null:
		_cached_shard_prism = PrismMesh.new()
		_cached_shard_prism.size = Vector3(0.068, 0.018, 0.058)
	if _cached_stain_cyl == null:
		_cached_stain_cyl = CylinderMesh.new()
		_cached_stain_cyl.top_radius = 0.24
		_cached_stain_cyl.bottom_radius = 0.26
		_cached_stain_cyl.height = 0.005
		_cached_stain_cyl.radial_segments = 14
	if _cached_particle_quad == null:
		_cached_particle_quad = QuadMesh.new()
		_cached_particle_quad.size = Vector2(0.075, 0.075)
	if _cached_particle_cube == null:
		_cached_particle_cube = BoxMesh.new()
		_cached_particle_cube.size = Vector3(0.032, 0.024, 0.028)


func is_active_in_era(is_future: bool) -> bool:
	if era_mode == "both":
		return true
	if era_mode == "past":
		return not is_future
	return is_future


func set_surface_rect(center_x: float, center_z: float, half_w: float, half_d: float, top_y: float) -> void:
	has_surface = true
	surface_bounds = Rect2(center_x - half_w, center_z - half_d, half_w * 2.0, half_d * 2.0)
	surface_y = top_y
	_on_floor = false


func can_interact_with_paw(cat_pos: Vector3, is_future: bool) -> bool:
	if _broken or not visible or not is_active_in_era(is_future):
		return false
	if not is_visible_in_tree():
		return false
	var target_pos: Vector3 = global_position
	var dist_xz: float = Vector2(cat_pos.x - target_pos.x, cat_pos.z - target_pos.z).length()
	if dist_xz > paw_radius:
		return false
	var dy: float = absf(cat_pos.y - target_pos.y)
	# Quadri/tende/calendari appesi rispondono anche se il gatto zampetta da sotto o salta vicino
	var tol: float = height_tolerance
	if behavior == Behavior.SWAY_TILT or behavior == Behavior.TOGGLE_MECHANISM:
		tol = maxf(tol, 1.85)
	return dy <= tol


func get_paw_distance(cat_pos: Vector3) -> float:
	var target_pos: Vector3 = global_position
	var dxz: float = Vector2(cat_pos.x - target_pos.x, cat_pos.z - target_pos.z).length()
	var dy: float = absf(cat_pos.y - target_pos.y)
	return dxz + dy * 0.28


func trigger_paw(cat_pos: Vector3, cat_rot_y: float, is_future: bool) -> Dictionary:
	if _broken or not is_active_in_era(is_future):
		return {"handled": false}
	_hit_cd = 0.26
	_mark_mischief()
	var target_pos: Vector3 = global_position
	var away := Vector2(target_pos.x - cat_pos.x, target_pos.z - cat_pos.z)
	if away.length_squared() < 0.002:
		away = Vector2(sin(cat_rot_y), cos(cat_rot_y))
	else:
		away = away.normalized()

	match behavior:
		Behavior.FRAGILE:
			if _on_floor:
				_shatter_now(is_future)
			else:
				_vel_xz += away * randf_range(2.15, 2.85)
				_play_fragile_clink()
				_trigger_micro_haptic(10)
				_spawn_tiny_puff(target_pos + Vector3(0.0, 0.05, 0.0), shard_color, 4, false)
			return {"handled": true, "kind": "prop_swipe", "pos": target_pos}

		Behavior.TUMBLE_ROLL:
			var push_mag: float = 1.65 if is_paper else randf_range(2.35, 3.15)
			_vel_xz += away * push_mag
			if is_paper:
				_flutter_t = 0.55
				AudioEngine.play_paper_rustle()
			else:
				_play_tumble_sound(is_future, 1.0)
			_trigger_micro_haptic(10)
			_spawn_tiny_puff(target_pos + Vector3(0.0, 0.04, 0.0), Color(0.84, 0.78, 0.66), 4, false)
			return {"handled": true, "kind": "prop_swipe", "pos": target_pos}

		Behavior.SWAY_TILT:
			_trigger_sway(away, is_future, true)
			return {"handled": true, "kind": "prop_sway", "pos": target_pos}

		Behavior.TOGGLE_MECHANISM:
			_trigger_toggle(is_future)
			return {"handled": true, "kind": "prop_toggle", "pos": target_pos}

		Behavior.SOFT_CAT:
			_trigger_soft_cat(is_future)
			return {"handled": true, "kind": "prop_soft", "pos": target_pos}

		Behavior.SPLASH_SPORE:
			_trigger_splash_spore(is_future)
			return {"handled": true, "kind": "prop_splash", "pos": target_pos}

	return {"handled": false}


func step_prop(
	dt: float,
	cat_pos: Vector3,
	cat_speed: float,
	is_future: bool,
	room_half_w: float,
	room_half_d: float
) -> void:
	if _hit_cd > 0.0:
		_hit_cd = maxf(0.0, _hit_cd - dt)

	var active: bool = is_active_in_era(is_future)
	if era_mode != "both":
		visible = active
	if not active:
		return
	if not is_visible_in_tree():
		return

	# Metronomo secondario cliccabile: oscillazione continua + ticchettio ritmico quando acceso
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "metronome" and _toggled and toggle_node != null:
		_metro_phase += dt * 5.2
		toggle_node.rotation.z = sin(_metro_phase) * 0.42
		_metro_tick_acc += dt
		if _metro_tick_acc >= 0.60:
			_metro_tick_acc -= 0.60
			_metro_accent = not _metro_accent
			AudioEngine.play_metronome_tick(_metro_accent)

	if _broken:
		return

	# 1. Reazione al passaggio fisico del gatto (bump non bloccante)
	if allow_bump and _hit_cd <= 0.0 and cat_speed > 0.28:
		var gp: Vector3 = global_position
		var diff_xz := Vector2(gp.x - cat_pos.x, gp.z - cat_pos.z)
		var dist_xz: float = diff_xz.length()
		var dy: float = absf(cat_pos.y - gp.y)
		if dist_xz < bump_radius + 0.28 and dy < 0.46:
			var push_dir := diff_xz.normalized() if dist_xz > 0.001 else Vector2(1.0, 0.0)
			_hit_cd = 0.34
			_mark_mischief()
			match behavior:
				Behavior.FRAGILE:
					_vel_xz += push_dir * clampf(cat_speed * 0.72, 1.05, 2.25)
					_play_fragile_clink()
					_trigger_micro_haptic(8)
				Behavior.TUMBLE_ROLL:
					_vel_xz += push_dir * clampf(cat_speed * 0.85, 1.20, 2.75)
					if is_paper:
						_flutter_t = 0.45
						AudioEngine.play_paper_rustle()
					else:
						_play_tumble_sound(is_future, 0.8)
				Behavior.SWAY_TILT:
					if not sway_is_painting:
						_trigger_sway(push_dir, is_future, false)
				Behavior.SOFT_CAT:
					_trigger_soft_cat(is_future)
				Behavior.SPLASH_SPORE:
					_trigger_splash_spore(is_future)

	# 2. Integrazione cinematica per oggetti mobili (FRAGILE / TUMBLE_ROLL)
	if behavior != Behavior.FRAGILE and behavior != Behavior.TUMBLE_ROLL:
		return

	var moving_xz: bool = _vel_xz.length_squared() > 0.0005
	if not moving_xz and not _falling:
		return

	var lim_x: float = maxf(1.2, room_half_w - 0.55)
	var lim_z: float = maxf(1.2, room_half_d - 0.55)

	var p: Vector3 = position
	p.x += _vel_xz.x * dt
	p.z += _vel_xz.y * dt

	if p.x < -lim_x or p.x > lim_x:
		p.x = clampf(p.x, -lim_x, lim_x)
		_vel_xz.x = -_vel_xz.x * 0.42
	if p.z < -lim_z or p.z > lim_z:
		p.z = clampf(p.z, -lim_z, lim_z)
		_vel_xz.y = -_vel_xz.y * 0.42

	# Verifica se l'oggetto e' scivolato oltre il bordo del mobile/mensola
	if has_surface and not _on_floor and not _falling:
		var world_xz := Vector2(global_position.x + (p.x - position.x), global_position.z + (p.z - position.z))
		if not surface_bounds.has_point(world_xz):
			_falling = true
			_vel_y = -0.35
			if is_paper:
				_flutter_t = 0.65

	if _falling:
		if is_paper:
			_vel_y = maxf(_vel_y - 4.4 * dt, -1.65)
			_flutter_t += dt * 7.5
			p.x += sin(_flutter_t) * 0.24 * dt
			p.z += cos(_flutter_t * 0.85) * 0.20 * dt
			rotation.x = sin(_flutter_t) * 0.34
			rotation.z = cos(_flutter_t * 0.9) * 0.38
		else:
			_vel_y -= 15.8 * dt
			rotation.x += (_vel_xz.y * 3.8 + 4.2) * dt
			rotation.z -= (_vel_xz.x * 3.8 - 2.6) * dt
		p.y += _vel_y * dt

		var target_y: float = floor_y
		if p.y <= target_y:
			p.y = target_y
			if behavior == Behavior.FRAGILE:
				position = p
				_falling = false
				_on_floor = true
				_vel_xz = Vector2.ZERO
				_vel_y = 0.0
				_shatter_now(is_future)
				return
			else:
				if not is_paper and absf(_vel_y) > 2.4:
					_vel_y = -_vel_y * 0.26
					_vel_xz *= 0.72
					_play_tumble_sound(is_future, 0.95)
					_spawn_tiny_puff(global_position + Vector3(0.0, 0.04, 0.0), Color(0.80, 0.74, 0.62), 4, false)
				else:
					_falling = false
					_on_floor = true
					_vel_y = 0.0
					if is_paper:
						rotation.x = 0.0
						rotation.z = 0.0
						AudioEngine.play_paper_rustle()
					else:
						_play_tumble_sound(is_future, 0.65)
	else:
		# Attrito morbido su tavolo o pavimento
		if roll_mode:
			rotation.x += _vel_xz.y * dt * 4.4
			rotation.z -= _vel_xz.x * dt * 4.4
		else:
			rotation.y += (_vel_xz.x - _vel_xz.y) * dt * 1.65
		var drag: float = exp(-3.4 * dt) if roll_mode else exp(-5.8 * dt)
		_vel_xz *= drag
		if _vel_xz.length() < 0.045:
			_vel_xz = Vector2.ZERO

	position = p


func _shatter_now(is_future: bool) -> void:
	if _broken:
		return
	_broken = true
	_ensure_shared_meshes()
	if visual_root != null:
		visual_root.visible = false
	else:
		for ch in get_children():
			if ch is Node3D:
				(ch as Node3D).visible = false

	# 5 cocci persistenti a terra senza collider e senza ombra costosa
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = shard_color if not is_future else shard_color.darkened(0.24)
	shard_mat.roughness = 0.34 if fragile_kind == "glass" else 0.74
	if fragile_kind == "glass":
		shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shard_mat.albedo_color.a = 0.68

	var shards_root := Node3D.new()
	shards_root.name = "BrokenShards"
	add_child(shards_root)
	# Resetta rotazione contenitore cocci rispetto al pavimento
	shards_root.rotation = -rotation

	for i in range(5):
		var ang: float = float(i) * (TAU / 5.0) + randf_range(-0.35, 0.35)
		var rad: float = randf_range(0.08, 0.34)
		var mi := MeshInstance3D.new()
		mi.mesh = _cached_shard_box if (i % 2 == 0) else _cached_shard_prism
		mi.material_override = shard_mat
		mi.position = Vector3(cos(ang) * rad, 0.011, sin(ang) * rad)
		mi.rotation = Vector3(randf_range(-0.22, 0.22), randf_range(0.0, TAU), randf_range(-0.24, 0.24))
		var sc: float = randf_range(0.75, 1.28)
		mi.scale = Vector3(sc, sc * 0.85, sc)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shards_root.add_child(mi)

	# Macchia persistente sul pavimento (te', inchiostro, acqua) se configurata
	if stain_color.a > 0.02:
		var stain_mat := StandardMaterial3D.new()
		stain_mat.albedo_color = stain_color
		stain_mat.roughness = 0.24
		stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var smi := MeshInstance3D.new()
		smi.mesh = _cached_stain_cyl
		smi.material_override = stain_mat
		smi.position = Vector3(0.0, 0.006, 0.0)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shards_root.add_child(smi)

	_spawn_tiny_puff(global_position + Vector3(0.0, 0.06, 0.0), shard_color, 9, true)
	if fragile_kind == "terracotta":
		AudioEngine.play_pot_shatter()
	else:
		AudioEngine.play_ceramic_shatter(fragile_kind == "glass")
	_trigger_micro_haptic(20)
	_mark_mischief()
	fragile_shattered.emit()
	shake_requested.emit(0.042, 0.12)


func _mark_mischief() -> void:
	if _mischief_recorded or _capture_native:
		return
	_mischief_recorded = true
	GameState.record_mischief()


func _trigger_sway(away: Vector2, is_future: bool, is_paw: bool) -> void:
	if sway_is_painting:
		var target_node: Node3D = toggle_node if toggle_node != null else self
		var angle_deg: float = randf_range(13.0, 20.0) * _tilt_dir
		_tilt_dir = -_tilt_dir
		_paint_tilt_z = deg_to_rad(angle_deg)
		target_node.set_meta(&"cat_tilt_z", _paint_tilt_z)
		var tw := target_node.create_tween()
		tw.tween_property(target_node, "rotation:z", _paint_tilt_z * 1.24, 0.11).set_ease(Tween.EASE_OUT)
		tw.tween_property(target_node, "rotation:z", _paint_tilt_z, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		AudioEngine.play_wall_thud()
		_spawn_tiny_puff(global_position + Vector3(0.0, -0.15, 0.08), Color(0.76, 0.72, 0.64), 5, false)
		_trigger_micro_haptic(12)
		return

	var target_s: Node3D = toggle_node if toggle_node != null else self
	var amt: float = 0.24 if is_paw else 0.15
	var orig: Vector3 = base_rotation
	var bent := orig + Vector3(away.y * amt, 0.0, -away.x * amt)
	var tw2 := target_s.create_tween()
	tw2.tween_property(target_s, "rotation", bent, 0.12).set_ease(Tween.EASE_OUT)
	tw2.tween_property(target_s, "rotation", orig, 0.62).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var pcol: Color = Color(0.42, 0.56, 0.34) if sound_kind == "foliage" else Color(0.78, 0.74, 0.66)
	_spawn_tiny_puff(global_position + Vector3(0.0, 0.18, 0.0), pcol, 4, false)
	if sound_kind == "foliage":
		AudioEngine.play_foliage_rustle()
	elif sound_kind == "paper":
		AudioEngine.play_paper_rustle()
	else:
		AudioEngine.play_prop_bump(sound_kind, is_future, 0.85)
	_trigger_micro_haptic(8)


func _trigger_toggle(is_future: bool) -> void:
	_toggled = not _toggled
	var target: Node3D = toggle_node if toggle_node != null else self
	match toggle_kind:
		"lamp":
			AudioEngine.play_lamp_switch(is_future)
			_trigger_micro_haptic(12)
			var tw_l := target.create_tween()
			tw_l.tween_property(target, "rotation:z", 0.09, 0.08).set_ease(Tween.EASE_OUT)
			tw_l.tween_property(target, "rotation:z", 0.0, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			if is_future:
				# 2056: breve scintilla elettrica fioca e spenta
				_spawn_tiny_puff(global_position + Vector3(0.0, 0.65, 0.0), Color(0.95, 0.78, 0.44), 5, true)
				if toggle_light != null:
					toggle_light.set_meta(&"spark_energy", 1.35)
					var tw_sp := create_tween()
					tw_sp.tween_interval(0.09)
					tw_sp.tween_callback(func() -> void:
						if toggle_light != null:
							toggle_light.set_meta(&"spark_energy", 0.0)
					)
			else:
				# 1956: accende / spegne davvero la luce locale secondaria
				var dim_val: float = 0.0 if _toggled else 1.0
				if toggle_light != null:
					toggle_light.set_meta(&"user_dim", dim_val)
				if toggle_halo != null:
					toggle_halo.set_meta(&"user_dim", dim_val)

		"radio":
			AudioEngine.play_radio_toggle(is_future)
			_trigger_micro_haptic(12)
			var tw_r := target.create_tween()
			tw_r.tween_property(target, "scale", base_scale * Vector3(1.04, 0.96, 1.04), 0.09).set_ease(Tween.EASE_OUT)
			tw_r.tween_property(target, "scale", base_scale, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			if not is_future:
				_spawn_tiny_puff(global_position + Vector3(0.0, 0.24, 0.06), Color(0.96, 0.78, 0.42), 5, false)

		"faucet":
			AudioEngine.play_faucet_splash(is_future)
			_trigger_micro_haptic(10)
			if toggle_node != null:
				var tw_f := toggle_node.create_tween()
				tw_f.tween_property(toggle_node, "rotation:y", toggle_node.rotation.y + 0.9, 0.18).set_ease(Tween.EASE_OUT)
			var drop_col: Color = Color(0.56, 0.76, 0.92) if not is_future else Color(0.46, 0.62, 0.78)
			_spawn_tiny_puff(global_position + Vector3(0.0, -0.05, 0.12), drop_col, 8, true)

		"drawer":
			AudioEngine.play_drawer_slide()
			_trigger_micro_haptic(12)
			var dest: Vector3 = base_toggle_pos + (slide_offset if _toggled else Vector3.ZERO)
			var tw_d := target.create_tween()
			tw_d.tween_property(target, "position", dest, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		"violin":
			AudioEngine.play_violin_pluck(_violin_note_idx)
			_violin_note_idx = (_violin_note_idx + 1) % 4
			_trigger_micro_haptic(12)
			var tw_v := target.create_tween()
			tw_v.tween_property(target, "rotation:z", base_rotation.z + 0.09, 0.08).set_ease(Tween.EASE_OUT)
			tw_v.tween_property(target, "rotation:z", base_rotation.z, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.36, 0.0), Color(0.95, 0.80, 0.46), 5, false)

		"metronome":
			AudioEngine.play_metronome_tick(true)
			_metro_tick_acc = 0.0
			_trigger_micro_haptic(10)
			if not _toggled and toggle_node != null:
				var tw_m := toggle_node.create_tween()
				tw_m.tween_property(toggle_node, "rotation:z", 0.0, 0.22).set_ease(Tween.EASE_OUT)

		"globe":
			AudioEngine.play_globe_spin()
			_trigger_micro_haptic(10)
			var tw_g := target.create_tween()
			tw_g.tween_property(target, "rotation:y", target.rotation.y + TAU * 2.5, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		"pot_lid":
			AudioEngine.play_pot_lid_clank()
			_trigger_micro_haptic(12)
			var tw_p := target.create_tween()
			tw_p.tween_property(target, "position:y", base_toggle_pos.y + 0.11, 0.10).set_ease(Tween.EASE_OUT)
			tw_p.parallel().tween_property(target, "rotation:z", 0.26, 0.10).set_ease(Tween.EASE_OUT)
			tw_p.tween_property(target, "position:y", base_toggle_pos.y, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw_p.parallel().tween_property(target, "rotation:z", 0.0, 0.22).set_ease(Tween.EASE_OUT)
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.14, 0.0), Color(0.86, 0.84, 0.78), 6, false)

		_:
			# "clock"
			AudioEngine.play_clock_knock(is_future)
			_trigger_micro_haptic(12)
			var tw_c := target.create_tween()
			tw_c.tween_property(target, "rotation:z", 0.05, 0.09).set_ease(Tween.EASE_OUT)
			tw_c.tween_property(target, "rotation:z", 0.0, 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _trigger_soft_cat(is_future: bool) -> void:
	var target: Node3D = toggle_node if toggle_node != null else self
	var orig_s: Vector3 = base_scale
	var tw := target.create_tween()
	tw.tween_property(target, "scale", Vector3(orig_s.x * 1.07, orig_s.y * 0.86, orig_s.z * 1.07), 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", orig_s, 0.38).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_spawn_tiny_puff(global_position + Vector3(0.0, 0.14, 0.0), shard_color, 5, false)
	if sound_kind == "scratch":
		AudioEngine.play_scratch()
	else:
		AudioEngine.play_prop_bump("cushion", is_future, 0.85)
	_trigger_micro_haptic(10)


func _trigger_splash_spore(is_future: bool) -> void:
	var target: Node3D = toggle_node if toggle_node != null else self
	var tw := target.create_tween()
	tw.tween_property(target, "scale", base_scale * Vector3(1.06, 0.92, 1.06), 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", base_scale, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	match splash_kind:
		"kibble":
			AudioEngine.play_kibble_rattle()
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.08, 0.0), Color(0.54, 0.36, 0.20), 7, true)
		"water":
			AudioEngine.play_faucet_splash(is_future)
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.08, 0.0), Color(0.56, 0.78, 0.94), 8, true)
		"embers":
			AudioEngine.play_prop_bump("wood", is_future, 0.9)
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.18, 0.0), Color(0.95, 0.56, 0.18), 8, false)
		_:
			# "spore"
			AudioEngine.play_spore_puff()
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.14, 0.0), Color(0.52, 0.86, 0.92), 8, false)
	_trigger_micro_haptic(10)


func _play_fragile_clink() -> void:
	AudioEngine.play_ceramic_clink(fragile_kind == "glass")


func _play_tumble_sound(is_future: bool, strength: float) -> void:
	if sound_kind == "book":
		AudioEngine.play_book_thud()
	elif sound_kind == "ceramic" or sound_kind == "glass":
		AudioEngine.play_ceramic_clink(sound_kind == "glass")
	else:
		AudioEngine.play_prop_bump(sound_kind, is_future, strength)


func _trigger_micro_haptic(ms: int) -> void:
	if _capture_native:
		return
	AudioEngine.trigger_haptic(ms)


func _spawn_tiny_puff(world_pos: Vector3, col: Color, amount: int, use_chunks: bool) -> void:
	if _capture_native or get_parent() == null:
		return
	_ensure_shared_meshes()
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = clampi(amount, 3, 10)
	p.lifetime = 0.52
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.09
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 78.0
	p.gravity = Vector3(0.0, -7.2, 0.0) if use_chunks else Vector3(0.0, -1.2, 0.0)
	p.initial_velocity_min = 0.65 if use_chunks else 0.28
	p.initial_velocity_max = 1.85 if use_chunks else 0.82
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.15
	p.mesh = _cached_particle_cube if use_chunks else _cached_particle_quad
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(clampf(col.r, 0.0, 0.96), clampf(col.g, 0.0, 0.96), clampf(col.b, 0.0, 0.96), 0.78 if not use_chunks else 1.0)
	if not use_chunks:
		m.albedo_texture = MeshKit.get_radial_shadow_texture()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	else:
		m.roughness = 0.78
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(p)
	p.global_position = world_pos
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(0.75)
	tw.tween_callback(p.queue_free)
