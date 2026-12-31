class_name InteractiveProp
extends Node3D

## Sistema unificato e leggero di prop fisicamente reattivi ("Mondo Vivo" Cat Sandbox).
## Zero RigidBody3D, zero GPUParticles3D: cinematica deterministica + Tween + gravita' da bordo mobile.
## Compatibile con Desktop forward_plus, Android gl_compatibility (GLES3) e WebGL2.

signal shake_requested(intensity: float, duration: float)
signal fragile_shattered()
signal prop_loud_sound(world_pos: Vector3, is_shatter: bool)
signal prop_state_changed(link_id: String, record: Dictionary)
signal stain_created(world_pos: Vector3, kind: String, color: Color, radius: float, era_mode: String)
signal paper_burst_requested(world_pos: Vector3, count: int, is_future: bool)
signal drawer_toy_spawned(world_pos: Vector3, toy_kind: String, out_dir: Vector3)
signal faucet_toggled(is_open: bool, is_future: bool)
signal radio_station_changed(station_idx: int, is_future: bool)
signal clock_chimed(is_future: bool)

enum Behavior {
	FRAGILE,
	TUMBLE_ROLL,
	SWAY_TILT,
	TOGGLE_MECHANISM,
	SOFT_CAT,
	SPLASH_SPORE,
}

enum MassTier {
	LIGHT,
	MEDIUM,
	HEAVY,
}

static var _cached_shard_box: BoxMesh
static var _cached_shard_prism: PrismMesh
static var _cached_stain_cyl: CylinderMesh
static var _cached_particle_quad: QuadMesh
static var _cached_particle_cube: BoxMesh

var behavior: int = Behavior.TUMBLE_ROLL
var era_mode: String = "both" # "both", "past", "future"
var prop_link_id: String = ""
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
var collision_radius: float = 0.20
var mass_tier: int = MassTier.MEDIUM
var paw_radius: float = 1.18
var height_tolerance: float = 0.58
var allow_bump: bool = true

# Parametri per sottotipo
var roll_mode: bool = false
var is_paper: bool = false
var is_paper_pile: bool = false
var is_spawned_sheet: bool = false
var is_yarn_ball: bool = false
var yarn_color: Color = Color(0.76, 0.28, 0.22)
var fragile_kind: String = "ceramic" # "ceramic", "glass", "terracotta", "ink", "tea"
var stain_kind: String = "" # "", "ink", "tea", "water", "flour", "ash"
var shard_color: Color = Color(0.68, 0.63, 0.56)
var stain_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var stain_radius: float = 0.42
var sound_kind: String = "wood"
var sway_is_painting: bool = false
var toggle_kind: String = "lamp" # "lamp", "radio", "faucet", "drawer", "violin", "metronome", "globe", "pot_lid", "clock"
var string_instrument: String = "violin" # "violin" or "cello"
var slide_offset: Vector3 = Vector3(0.0, 0.0, 0.16)
var drawer_size: Vector3 = Vector3(0.58, 0.14, 0.44)
var drawer_toy_kind: String = "" # "", "cork", "marble", "bell", "fake_key"
var drawer_open_progress: float = 0.0
var drawer_top_offset_y: float = 0.07
var faucet_open: bool = false
var splash_kind: String = "kibble" # "kibble", "water", "spore", "embers"
var base_scale: Vector3 = Vector3.ONE
var base_rotation: Vector3 = Vector3.ZERO
var base_toggle_pos: Vector3 = Vector3.ZERO
var _base_pos: Vector3 = Vector3.ZERO
var _moved_from_base: bool = false
var _last_era_future: bool = false
var _shards_root: Node3D
var _shard_mat: StandardMaterial3D
var _moss_root: Node3D
var _echo_2056_root: Node3D
var _echo_shard_mat: StandardMaterial3D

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
var _teeter_active: bool = false
var _teeter_timer: float = 0.0
var _teeter_grace: float = 0.0
var _teeter_edge_dir: Vector2 = Vector2.ZERO
var _teeter_phase: float = 0.0
var _last_hit_power: float = 1.0
var _flutter_t: float = 0.0
var _violin_note_idx: int = 0
var _globe_ang_vel: float = 0.0
var _radio_station: int = 0
var _drawer_toy_spawned: bool = false
var _metro_phase: float = 0.0
var _metro_tick_acc: float = 0.0
var _metro_accent: bool = false
var _capture_native: bool = false
var _mischief_recorded: bool = false
var chain_depth: int = 0
var _paper_burst_done: bool = false
var _delayed_sfx_queue: Array[Dictionary] = []
var _yarn_points: Array[Vector3] = []
var _yarn_offsets: Array[Vector2] = []
var _yarn_wiggles: Array[float] = []
var _yarn_ground_y: Array[float] = []
var _yarn_mesh_inst: MeshInstance3D
var _yarn_array_mesh: ArrayMesh
var _yarn_mat: StandardMaterial3D
var _yarn_dist_acc: float = 0.0
var _yarn_unrolled_len: float = 0.0
var _yarn_last_pos: Vector3 = Vector3.ZERO
var _yarn_last_ball_anchor: Vector3 = Vector3.ZERO
var _yarn_dirty: bool = false
var _yarn_sway_cd: float = 0.0
var _yarn_init_done: bool = false
var _yarn_moss_2056: Node3D
var _drawer_nature_2056: Node3D
var _drawer_base_rot: Vector3 = Vector3.ZERO
var _drawer_base_rot_saved: bool = false


func _ready() -> void:
	_capture_native = OS.get_cmdline_args().has("--capture-native-screenshots")
	_base_pos = position
	base_scale = scale
	base_rotation = rotation
	if toggle_node != null:
		base_toggle_pos = toggle_node.position
	_on_floor = not has_surface
	_yarn_last_pos = position
	if era_mode == "future":
		visible = false


func get_mass_value() -> float:
	match mass_tier:
		MassTier.LIGHT:
			return 0.6
		MassTier.HEAVY:
			return 1.8
		_:
			return 1.0


func is_moving_for_chain() -> bool:
	if _broken or not visible or is_spawned_sheet:
		return false
	if behavior != Behavior.FRAGILE and behavior != Behavior.TUMBLE_ROLL:
		return false
	return _vel_xz.length_squared() > 0.09 or _falling


func is_near_surface_edge(margin: float = 0.24) -> bool:
	if _broken or _on_floor or _falling or not has_surface or not visible or not is_visible_in_tree():
		return false
	var gp: Vector3 = global_position
	var p_xz := Vector2(gp.x, gp.z)
	if not surface_bounds.has_point(p_xz):
		return false
	var d_min: float = minf(
		minf(p_xz.x - surface_bounds.position.x, surface_bounds.end.x - p_xz.x),
		minf(p_xz.y - surface_bounds.position.y, surface_bounds.end.y - p_xz.y)
	)
	return d_min < margin


func launch_flutter_sheet(vel_xz: Vector2, vel_y: float) -> void:
	is_spawned_sheet = true
	is_paper = true
	mass_tier = MassTier.LIGHT
	behavior = Behavior.TUMBLE_ROLL
	_vel_xz = vel_xz
	_vel_y = vel_y
	_falling = true
	_on_floor = false
	_flutter_t = randf() * TAU
	_hit_cd = 0.35


func apply_chain_impulse(vel_xz: Vector2, incoming_depth: int, is_future: bool) -> void:
	if _broken or incoming_depth >= 5 or not is_active_in_era(is_future):
		return
	if behavior == Behavior.SOFT_CAT and stain_kind == "flour":
		_hit_cd = 0.28
		_trigger_soft_cat(is_future)
		return
	if behavior != Behavior.FRAGILE and behavior != Behavior.TUMBLE_ROLL:
		return
	chain_depth = mini(incoming_depth + 1, 5)
	if chain_depth >= 2:
		AchievementsManager.record_domino_chain(chain_depth)
	_hit_cd = 0.16
	_mark_mischief()
	_vel_xz += vel_xz
	if is_paper_pile and not _paper_burst_done:
		_trigger_paper_burst(is_future)
	elif is_paper:
		_flutter_t = 0.50
	_delayed_sfx_queue.append({
		"delay": randf_range(0.030, 0.060),
		"kind": "fragile" if behavior == Behavior.FRAGILE else ("paper" if is_paper else "tumble"),
		"is_future": is_future,
		"strength": clampf(vel_xz.length() / 2.2, 0.65, 1.25),
	})
	_spawn_tiny_puff(global_position + Vector3(0.0, 0.05, 0.0), shard_color if behavior == Behavior.FRAGILE else Color(0.84, 0.78, 0.66), 3, false)


func _trigger_paper_burst(is_future: bool) -> void:
	if _paper_burst_done:
		return
	_paper_burst_done = true
	var count: int = randi_range(4, 6)
	AudioEngine.play_paper_rustle()
	_spawn_tiny_puff(global_position + Vector3(0.0, 0.08, 0.0), Color(0.88, 0.84, 0.74), 6, false)
	paper_burst_requested.emit(global_position, count, is_future)
	if visual_root != null:
		var tw := visual_root.create_tween()
		tw.tween_property(visual_root, "scale", Vector3(1.0, 0.42, 1.0), 0.18).set_ease(Tween.EASE_OUT)


func trigger_flour_burst(is_future: bool) -> void:
	if behavior != Behavior.SOFT_CAT or stain_kind != "flour":
		return
	_trigger_soft_cat(is_future)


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


func is_teetering() -> bool:
	return _teeter_active and not _broken and not _falling and not _on_floor and visible


func _tip_off_from_teeter(is_future: bool, speed_mult: float = 1.0) -> void:
	_teeter_active = false
	_teeter_timer = 0.0
	var dir: Vector2 = _teeter_edge_dir if _teeter_edge_dir.length_squared() > 0.1 else Vector2(0.0, 1.0)
	_vel_xz = dir * clampf(1.25 * speed_mult, 1.10, 2.40)
	_falling = true
	_vel_y = -0.35
	if is_paper:
		_flutter_t = 0.65
	if behavior == Behavior.FRAGILE:
		_play_fragile_clink()
	else:
		_play_tumble_sound(is_future, 0.72)


func trigger_paw(cat_pos: Vector3, cat_rot_y: float, is_future: bool, power: float = 1.0) -> Dictionary:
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

	var p_mult: float = clampf(power, 0.75, 2.4)
	_last_hit_power = p_mult
	match behavior:
		Behavior.FRAGILE:
			if _on_floor:
				_shatter_now(is_future)
			elif _teeter_active:
				_tip_off_from_teeter(is_future, p_mult)
				_trigger_micro_haptic(10)
			else:
				_vel_xz += away * randf_range(2.15, 2.85) * p_mult
				_play_fragile_clink()
				_trigger_micro_haptic(10)
				_spawn_tiny_puff(target_pos + Vector3(0.0, 0.05, 0.0), shard_color, 4, false)
			return {"handled": true, "kind": "prop_swipe", "pos": target_pos}

		Behavior.TUMBLE_ROLL:
			chain_depth = 0
			if _teeter_active:
				_tip_off_from_teeter(is_future, p_mult)
				_trigger_micro_haptic(10)
				return {"handled": true, "kind": "prop_swipe", "pos": target_pos}
			var push_mag: float = (1.65 if is_paper else randf_range(2.35, 3.15)) * p_mult
			_vel_xz += away * push_mag
			if is_paper_pile and not _paper_burst_done:
				_trigger_paper_burst(is_future)
			elif is_paper:
				_flutter_t = 0.55
				AudioEngine.play_paper_rustle()
			else:
				_play_tumble_sound(is_future, clampf(p_mult, 0.85, 1.35))
			_trigger_micro_haptic(10)
			_spawn_tiny_puff(target_pos + Vector3(0.0, 0.04, 0.0), Color(0.84, 0.78, 0.66), 4, false)
			return {"handled": true, "kind": "prop_swipe", "pos": target_pos}

		Behavior.SWAY_TILT:
			_trigger_sway(away, is_future, true)
			return {"handled": true, "kind": "prop_sway", "pos": target_pos}

		Behavior.TOGGLE_MECHANISM:
			_trigger_toggle(is_future, p_mult)
			prop_loud_sound.emit(target_pos, false)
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

	# Coda SFX sfalsata (30-60ms) per reazioni a catena senza Timer extra
	if not _delayed_sfx_queue.is_empty():
		var si: int = _delayed_sfx_queue.size() - 1
		while si >= 0:
			var entry: Dictionary = _delayed_sfx_queue[si]
			var rem: float = float(entry.get("delay", 0.0)) - dt
			if rem <= 0.0:
				var ek: String = String(entry.get("kind", "tumble"))
				var efut: bool = bool(entry.get("is_future", is_future))
				var estr: float = float(entry.get("strength", 0.85))
				if ek == "fragile":
					_play_fragile_clink()
				elif ek == "paper":
					AudioEngine.play_paper_rustle()
				else:
					_play_tumble_sound(efut, estr)
				_delayed_sfx_queue.remove_at(si)
			else:
				entry["delay"] = rem
				_delayed_sfx_queue[si] = entry
			si -= 1

	var active: bool = is_active_in_era(is_future)
	if is_future != _last_era_future:
		_last_era_future = is_future
		_sync_era_continuity(is_future)
	if era_mode != "both":
		visible = active
		if _yarn_mesh_inst != null:
			_yarn_mesh_inst.visible = active or (is_future and _yarn_points.size() >= 2)
		if _yarn_moss_2056 != null:
			_yarn_moss_2056.visible = is_future and _yarn_points.size() >= 2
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

	# Mappamondo inerziale: decelera realisticamente in 3-4s proporzionalmente alla forza del colpo
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "globe" and absf(_globe_ang_vel) > 0.02 and toggle_node != null:
		toggle_node.rotation.y += _globe_ang_vel * dt
		_globe_ang_vel *= exp(-0.92 * dt)
		if absf(_globe_ang_vel) < 0.025:
			_globe_ang_vel = 0.0

	# Cassetti apribili: sincronizza avanzamento fisico usato come gradino scalabile
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "drawer":
		var target_prog: float = 1.0 if _toggled else 0.0
		if absf(drawer_open_progress - target_prog) > 0.002:
			drawer_open_progress = move_toward(drawer_open_progress, target_prog, dt * 3.6)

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
					_last_hit_power = 0.95
					if _teeter_active and _teeter_grace <= 0.0:
						_tip_off_from_teeter(is_future, 1.0)
					else:
						_vel_xz += push_dir * clampf(cat_speed * 0.72, 1.05, 2.25)
						_play_fragile_clink()
						_trigger_micro_haptic(8)
				Behavior.TUMBLE_ROLL:
					chain_depth = 0
					_last_hit_power = 0.95
					if _teeter_active and _teeter_grace <= 0.0:
						_tip_off_from_teeter(is_future, 1.0)
					else:
						_vel_xz += push_dir * clampf(cat_speed * 0.85, 1.20, 2.75)
						if is_paper_pile and not _paper_burst_done:
							_trigger_paper_burst(is_future)
						elif is_paper:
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

	if is_yarn_ball:
		_update_yarn_trail(dt, cat_pos, cat_speed)

	# Suspense del bordo: oscillazione in bilico & caduta se il gatto fa vibrare il mobile o tocca ancora
	if _teeter_active and not _falling and not _on_floor:
		if _teeter_grace > 0.0:
			_teeter_grace = maxf(0.0, _teeter_grace - dt)
		if _teeter_timer > 0.0:
			_teeter_timer = maxf(0.0, _teeter_timer - dt)
			_teeter_phase += dt * 18.0
			var env_t: float = clampf(_teeter_timer / 0.45, 0.0, 1.0)
			var rock: float = sin(_teeter_phase) * 0.22 * env_t + 0.08
			rotation.z = -_teeter_edge_dir.x * rock
			rotation.x = _teeter_edge_dir.y * rock
		var gp_t: Vector3 = global_position
		var dist_cat_t: float = Vector2(gp_t.x - cat_pos.x, gp_t.z - cat_pos.z).length()
		var dy_t: float = absf(cat_pos.y - gp_t.y)
		if _teeter_grace <= 0.0 and cat_speed > 1.75 and dist_cat_t < 0.95 and dy_t < 0.42:
			_tip_off_from_teeter(is_future, 1.05)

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

	# Verifica se l'oggetto e' scivolato oltre il bordo del mobile/mensola (con "suspense" a bassa velocita')
	if has_surface and not _on_floor and not _falling:
		var world_xz := Vector2(global_position.x + (p.x - position.x), global_position.z + (p.z - position.z))
		var b_min_x: float = surface_bounds.position.x
		var b_max_x: float = surface_bounds.position.x + surface_bounds.size.x
		var b_min_z: float = surface_bounds.position.y
		var b_max_z: float = surface_bounds.position.y + surface_bounds.size.y
		var d_left: float = world_xz.x - b_min_x
		var d_right: float = b_max_x - world_xz.x
		var d_top: float = world_xz.y - b_min_z
		var d_bot: float = b_max_z - world_xz.y
		var min_d: float = d_left
		var out_dir := Vector2(-1.0, 0.0)
		if d_right < min_d:
			min_d = d_right
			out_dir = Vector2(1.0, 0.0)
		if d_top < min_d:
			min_d = d_top
			out_dir = Vector2(0.0, -1.0)
		if d_bot < min_d:
			min_d = d_bot
			out_dir = Vector2(0.0, 1.0)

		var spd_xz: float = _vel_xz.length()
		var heading_out: bool = _vel_xz.dot(out_dir) > 0.04
		if not is_spawned_sheet and not _teeter_active and spd_xz < 3.05 and _last_hit_power < 1.35 and min_d <= 0.08 and (heading_out or min_d < 0.0):
			var clamped_xz: Vector2 = world_xz
			if absf(out_dir.x) > 0.5:
				clamped_xz.x = (b_min_x - 0.024) if out_dir.x < 0.0 else (b_max_x + 0.024)
			else:
				clamped_xz.y = (b_min_z - 0.024) if out_dir.y < 0.0 else (b_max_z + 0.024)
			p.x += clamped_xz.x - world_xz.x
			p.z += clamped_xz.y - world_xz.y
			_vel_xz = Vector2.ZERO
			_teeter_active = true
			_teeter_timer = 0.45
			_teeter_grace = 0.16
			_teeter_edge_dir = out_dir
			_teeter_phase = 0.0
			if behavior == Behavior.FRAGILE:
				_play_fragile_clink()
			else:
				_play_tumble_sound(is_future, 0.55)
		elif min_d < -0.04 or (not surface_bounds.has_point(world_xz) and (spd_xz >= 3.05 or _last_hit_power >= 1.35 or is_spawned_sheet or _teeter_active)):
			_teeter_active = false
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
			p.x = clampf(p.x, -lim_x, lim_x)
			p.z = clampf(p.z, -lim_z, lim_z)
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
					prop_loud_sound.emit(global_position, false)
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
						prop_loud_sound.emit(global_position, false)
					_moved_from_base = _moved_from_base or position.distance_to(_base_pos) > 0.04
					_emit_trace_change()
					_sync_era_continuity(is_future)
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
			chain_depth = 0
			if position.distance_to(_base_pos) > 0.04:
				_moved_from_base = true
				_emit_trace_change()
				_sync_era_continuity(is_future)

	position = p
	if is_yarn_ball:
		_record_yarn_motion()


func _shatter_now(is_future: bool) -> void:
	if _broken:
		return
	_broken = true
	_moved_from_base = true
	_build_shards_visual(is_future, false)
	_spawn_tiny_puff(global_position + Vector3(0.0, 0.06, 0.0), shard_color, 9, true)
	if fragile_kind == "terracotta":
		AudioEngine.play_pot_shatter()
	else:
		AudioEngine.play_ceramic_shatter(fragile_kind == "glass")
	_trigger_micro_haptic(20)
	_mark_mischief()
	_emit_trace_change()
	_sync_era_continuity(is_future)
	if stain_color.a > 0.02 or not stain_kind.is_empty():
		var eff_kind: String = stain_kind if not stain_kind.is_empty() else (fragile_kind if fragile_kind == "ink" or fragile_kind == "tea" else "water")
		var eff_col: Color = stain_color
		if eff_col.a <= 0.02:
			if eff_kind == "ink":
				eff_col = Color(0.06, 0.09, 0.20, 0.84)
			elif eff_kind == "tea":
				eff_col = Color(0.46, 0.26, 0.11, 0.68)
			else:
				eff_col = Color(0.56, 0.72, 0.86, 0.56)
		stain_created.emit(global_position, eff_kind, eff_col, stain_radius, "both")
	fragile_shattered.emit()
	prop_loud_sound.emit(global_position, true)
	shake_requested.emit(0.042, 0.12)


func _build_shards_visual(is_future: bool, deterministic: bool) -> void:
	_ensure_shared_meshes()
	if visual_root != null:
		visual_root.visible = false
	else:
		for ch in get_children():
			if ch is Node3D and ch != _shards_root:
				(ch as Node3D).visible = false
	if _shards_root != null:
		_apply_shard_era_tint(is_future)
		return

	# 5 cocci persistenti a terra senza collider e senza ombra costosa
	var shard_mat := StandardMaterial3D.new()
	var base_scol := shard_color.darkened(0.24) if is_future else shard_color
	shard_mat.albedo_color = Color(minf(base_scol.r, 0.96), minf(base_scol.g, 0.96), minf(base_scol.b, 0.96), 1.0)
	shard_mat.roughness = 0.34 if fragile_kind == "glass" else 0.76
	if fragile_kind == "glass":
		shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shard_mat.albedo_color.a = 0.68
	_shard_mat = shard_mat

	var shards_root := Node3D.new()
	shards_root.name = "BrokenShards"
	add_child(shards_root)
	# Resetta rotazione contenitore cocci rispetto al pavimento
	shards_root.rotation = -rotation
	_shards_root = shards_root

	for i in range(5):
		var seed_f: float = float(i) * 1.9 + _base_pos.x * 3.1 + _base_pos.z * 2.3
		var ang: float = float(i) * (TAU / 5.0) + (sin(seed_f) * 0.25 if deterministic else randf_range(-0.35, 0.35))
		var rad: float = (0.14 + fmod(absf(cos(seed_f)), 1.0) * 0.18) if deterministic else randf_range(0.08, 0.34)
		var mi := MeshInstance3D.new()
		mi.mesh = _cached_shard_box if (i % 2 == 0) else _cached_shard_prism
		mi.material_override = shard_mat
		mi.position = Vector3(cos(ang) * rad, 0.011, sin(ang) * rad)
		mi.rotation = Vector3(0.0, seed_f, 0.0) if deterministic else Vector3(randf_range(-0.22, 0.22), randf_range(0.0, TAU), randf_range(-0.24, 0.24))
		var sc: float = 0.96 if deterministic else randf_range(0.75, 1.28)
		mi.scale = Vector3(sc, sc * 0.85, sc)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shards_root.add_child(mi)

	# Macchia persistente sul pavimento (te', inchiostro, acqua) se configurata
	if stain_color.a > 0.02:
		var stain_mat := StandardMaterial3D.new()
		stain_mat.albedo_color = Color(minf(stain_color.r, 0.92), minf(stain_color.g, 0.92), minf(stain_color.b, 0.92), stain_color.a)
		stain_mat.roughness = 0.24
		stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var smi := MeshInstance3D.new()
		smi.mesh = _cached_stain_cyl
		smi.material_override = stain_mat
		smi.position = Vector3(0.0, 0.006, 0.0)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shards_root.add_child(smi)

	# Piccoli ciuffi di muschio visibili solo nel 2056 attorno ai cocci invecchiati
	var moss_root := Node3D.new()
	moss_root.name = "ShardsMoss2056"
	moss_root.visible = is_future
	shards_root.add_child(moss_root)
	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.20, 0.30, 0.17, 0.92)
	moss_mat.roughness = 0.96
	for m_i in range(3):
		var mang: float = float(m_i) * 2.15 + 0.4
		var mmi := MeshInstance3D.new()
		mmi.mesh = _cached_stain_cyl
		mmi.material_override = moss_mat
		mmi.position = Vector3(cos(mang) * 0.14, 0.004, sin(mang) * 0.14)
		mmi.scale = Vector3(0.32, 1.8, 0.28)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moss_root.add_child(mmi)
	if fragile_kind == "terracotta" or prop_link_id.contains("vase") or prop_link_id.contains("terracotta"):
		_add_mini_fern_tuft(moss_root, Vector3(0.02, 0.012, -0.02), 1.0)
	_moss_root = moss_root


func _apply_shard_era_tint(is_future: bool) -> void:
	if _shard_mat != null:
		var c: Color = shard_color.darkened(0.28) if is_future else shard_color
		_shard_mat.albedo_color = Color(minf(c.r, 0.96), minf(c.g, 0.96), minf(c.b, 0.96), 0.64 if fragile_kind == "glass" else 1.0)
		_shard_mat.roughness = 0.88 if (is_future and fragile_kind != "glass") else (0.46 if (is_future and fragile_kind == "glass") else (0.34 if fragile_kind == "glass" else 0.76))
	if _moss_root != null:
		_moss_root.visible = is_future


func _sync_era_continuity(is_future: bool) -> void:
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "radio" and is_future and _radio_station != 0:
		_radio_station = 0
		radio_station_changed.emit(0, true)
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "faucet":
		faucet_toggled.emit(faucet_open and (not is_future), is_future)
		if not is_future and faucet_open:
			AudioEngine.set_faucet_running(true)
	if _shards_root != null:
		_apply_shard_era_tint(is_future)
	if is_yarn_ball:
		_sync_yarn_era_visual(is_future)
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "drawer":
		_sync_drawer_era_visual(is_future)
	if prop_link_id.is_empty():
		return
	# Per prop presenti solo nel 1956 (era_mode == "past"): crea un'eco leggera e polverosa nel 2056 nello stesso XZ
	if era_mode == "past":
		if is_future and (_broken or _moved_from_base) and not is_yarn_ball:
			_ensure_2056_echo_node()
			if _echo_2056_root != null:
				_echo_2056_root.visible = true
				_echo_2056_root.position = Vector3(position.x, floor_y if _broken else position.y, position.z)
				if _echo_shard_mat != null:
					var dc := shard_color.darkened(0.34)
					_echo_shard_mat.albedo_color = Color(minf(dc.r, 0.86), minf(dc.g, 0.86), minf(dc.b, 0.86), 0.66 if fragile_kind == "glass" else 1.0)
		elif _echo_2056_root != null:
			_echo_2056_root.visible = false


func _ensure_2056_echo_node() -> void:
	if _echo_2056_root != null or get_parent() == null:
		return
	_ensure_shared_meshes()
	var echo := Node3D.new()
	echo.name = "Echo2056_%s" % prop_link_id
	echo.visible = false
	get_parent().add_child(echo)
	if _broken:
		var sm := StandardMaterial3D.new()
		var dc := shard_color.darkened(0.34)
		sm.albedo_color = Color(minf(dc.r, 0.86), minf(dc.g, 0.86), minf(dc.b, 0.86), 0.66 if fragile_kind == "glass" else 1.0)
		sm.roughness = 0.88
		if fragile_kind == "glass":
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_echo_shard_mat = sm
		for i in range(5):
			var seed_f: float = float(i) * 1.9 + _base_pos.x * 3.1
			var ang: float = float(i) * (TAU / 5.0) + sin(seed_f) * 0.25
			var rad: float = 0.14 + fmod(absf(cos(seed_f)), 1.0) * 0.18
			var mi := MeshInstance3D.new()
			mi.mesh = _cached_shard_box if (i % 2 == 0) else _cached_shard_prism
			mi.material_override = sm
			mi.position = Vector3(cos(ang) * rad, 0.011, sin(ang) * rad)
			mi.rotation = Vector3(0.0, seed_f, 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			echo.add_child(mi)
		var moss_mat := StandardMaterial3D.new()
		moss_mat.albedo_color = Color(0.19, 0.28, 0.16, 0.90)
		moss_mat.roughness = 0.96
		var mmi := MeshInstance3D.new()
		mmi.mesh = _cached_stain_cyl
		mmi.material_override = moss_mat
		mmi.position = Vector3(0.04, 0.004, -0.03)
		mmi.scale = Vector3(0.62, 1.5, 0.56)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		echo.add_child(mmi)
		if fragile_kind == "terracotta" or prop_link_id.contains("vase") or prop_link_id.contains("terracotta"):
			_add_mini_fern_tuft(echo, Vector3(0.03, 0.012, -0.02), 1.05)
		if stain_color.a > 0.02:
			var st_m := StandardMaterial3D.new()
			var sc := stain_color.darkened(0.32)
			st_m.albedo_color = Color(minf(sc.r, 0.72), minf(sc.g, 0.72), minf(sc.b, 0.72), minf(stain_color.a, 0.52))
			st_m.roughness = 0.88
			st_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var st_mi := MeshInstance3D.new()
			st_mi.mesh = _cached_stain_cyl
			st_mi.material_override = st_m
			st_mi.position = Vector3(0.0, 0.005, 0.0)
			st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			echo.add_child(st_mi)
	elif visual_root != null:
		# Copia visiva sbiadita/polverosa senza collider per prop spostati nel 1956
		var dup := visual_root.duplicate() as Node3D
		if dup != null:
			dup.visible = true
			_apply_dusty_echo_mat(dup)
			echo.add_child(dup)
	_echo_2056_root = echo


func _apply_dusty_echo_mat(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dm := StandardMaterial3D.new()
		var base_c := shard_color.lerp(Color(0.34, 0.36, 0.40), 0.58)
		dm.albedo_color = Color(minf(base_c.r, 0.78), minf(base_c.g, 0.78), minf(base_c.b, 0.82), 0.88)
		dm.roughness = 0.94
		mi.material_override = dm
	for ch in node.get_children():
		_apply_dusty_echo_mat(ch)


func get_trace_record() -> Dictionary:
	var rec: Dictionary = {
		"broken": _broken,
		"x": position.x,
		"y": position.y,
		"z": position.z,
		"tilt_z": _paint_tilt_z,
		"moved": _moved_from_base,
		"on_floor": _on_floor,
	}
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "drawer":
		rec["open"] = _toggled
	if is_yarn_ball and _yarn_points.size() >= 2:
		var flat: Array = []
		for pt in _yarn_points:
			flat.append(pt.x)
			flat.append(pt.y)
			flat.append(pt.z)
		rec["yarn_pts"] = flat
	return rec


func apply_trace_record(record: Dictionary, is_future: bool) -> void:
	if record.is_empty():
		return
	var tilt_z: float = float(record.get("tilt_z", 0.0))
	if sway_is_painting and absf(tilt_z) > 0.001:
		_paint_tilt_z = tilt_z
		var target_node: Node3D = toggle_node if toggle_node != null else self
		target_node.set_meta(&"cat_tilt_z", _paint_tilt_z)
		target_node.rotation.z = _paint_tilt_z
	if behavior == Behavior.TOGGLE_MECHANISM and toggle_kind == "drawer" and record.has("open"):
		_toggled = bool(record.get("open", false))
		drawer_open_progress = 1.0 if _toggled else 0.0
		var d_target: Node3D = toggle_node if toggle_node != null else self
		if not _drawer_base_rot_saved:
			_drawer_base_rot = d_target.rotation
			_drawer_base_rot_saved = true
		d_target.position = base_toggle_pos + (slide_offset if _toggled else Vector3.ZERO)
		ensure_drawer_nature_2056()
		_sync_drawer_era_visual(is_future)
	var was_moved: bool = bool(record.get("moved", false))
	var was_broken: bool = bool(record.get("broken", false))
	if (behavior == Behavior.FRAGILE or behavior == Behavior.TUMBLE_ROLL) and (was_moved or was_broken):
		var nx: float = float(record.get("x", position.x))
		var ny: float = float(record.get("y", position.y))
		var nz: float = float(record.get("z", position.z))
		position = Vector3(nx, floor_y if was_broken else ny, nz)
		_on_floor = bool(record.get("on_floor", _on_floor)) or was_broken
		_moved_from_base = true
	if is_yarn_ball and record.has("yarn_pts"):
		var raw_pts: Variant = record.get("yarn_pts", [])
		if raw_pts is Array and (raw_pts as Array).size() >= 6:
			_ensure_yarn_trail()
			_yarn_points.clear()
			_yarn_offsets.clear()
			_yarn_wiggles.clear()
			_yarn_ground_y.clear()
			var arr: Array = raw_pts as Array
			var idx_p: int = 0
			var pt_i: int = 0
			while idx_p + 2 < arr.size() and _yarn_points.size() < 33:
				var px: float = float(arr[idx_p])
				var py: float = float(arr[idx_p + 1])
				var pz: float = float(arr[idx_p + 2])
				var gy: float = _resolve_yarn_ground_y(px, pz, py)
				_yarn_points.append(Vector3(px, gy + 0.0125, pz))
				_yarn_offsets.append(Vector2.ZERO)
				_yarn_wiggles.append(_yarn_deterministic_wiggle(pt_i))
				_yarn_ground_y.append(gy)
				idx_p += 3
				pt_i += 1
			_yarn_last_ball_anchor = Vector3(position.x, _resolve_yarn_ground_y(position.x, position.z, position.y) + 0.0125, position.z)
			_yarn_dirty = true
			_update_yarn_trail(0.0, Vector3(999.0, 0.0, 999.0), 0.0)
			_sync_yarn_era_visual(is_future)
	if was_broken and not _broken:
		_broken = true
		_build_shards_visual(is_future, true)
	_last_era_future = is_future
	_sync_era_continuity(is_future)


func try_echo_bounce_toward(echo_pos: Vector3, player_pos: Vector3, is_future: bool) -> bool:
	if _broken or behavior != Behavior.TUMBLE_ROLL or not is_active_in_era(is_future):
		return false
	if not (is_yarn_ball or roll_mode or is_paper or mass_tier == MassTier.LIGHT):
		return false
	if _vel_xz.length_squared() < 0.06:
		return false
	var gp: Vector3 = global_position
	if Vector2(gp.x - echo_pos.x, gp.z - echo_pos.z).length() > 0.96 or absf(gp.y - echo_pos.y) > 0.58:
		return false
	var to_player := Vector2(player_pos.x - gp.x, player_pos.z - gp.z)
	if to_player.length_squared() < 0.01:
		to_player = Vector2(0.0, 1.0)
	else:
		to_player = to_player.normalized()
	_vel_xz = to_player * (1.85 if is_paper else randf_range(2.45, 2.95))
	if is_paper:
		_flutter_t = 0.55
		AudioEngine.play_paper_rustle()
	else:
		_play_tumble_sound(is_future, 0.95)
	_hit_cd = 0.50
	_spawn_tiny_puff(gp + Vector3(0.0, 0.06, 0.0), Color(0.66, 0.86, 0.98) if is_future else Color(0.96, 0.82, 0.48), 5, false)
	return true


func _emit_trace_change() -> void:
	if prop_link_id.is_empty() or _capture_native:
		return
	prop_state_changed.emit(prop_link_id, get_trace_record())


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
		_emit_trace_change()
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


func get_drawer_platform() -> Dictionary:
	if behavior != Behavior.TOGGLE_MECHANISM or toggle_kind != "drawer" or not visible:
		return {}
	if drawer_open_progress < 0.35:
		return {}
	var target: Node3D = toggle_node if toggle_node != null else self
	var center: Vector3 = target.global_position
	var ext_x: float = drawer_size.x
	var ext_z: float = drawer_size.z
	var eff_slide := slide_offset.normalized() if slide_offset.length_squared() > 0.001 else Vector3(0.0, 0.0, 1.0)
	if absf(eff_slide.x) > absf(eff_slide.z):
		ext_x = drawer_size.z
		ext_z = drawer_size.x
		center.x -= eff_slide.x * (drawer_size.z * 0.42)
	else:
		center.z -= eff_slide.z * (drawer_size.z * 0.42)
	return {
		"x": center.x,
		"z": center.z,
		"w": ext_x + 0.14,
		"d": ext_z + 0.14,
		"top_y": center.y + drawer_top_offset_y,
	}


func _trigger_toggle(is_future: bool, power: float = 1.0) -> void:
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
			_trigger_micro_haptic(12)
			var tw_r := target.create_tween()
			tw_r.tween_property(target, "scale", base_scale * Vector3(1.04, 0.96, 1.04), 0.09).set_ease(Tween.EASE_OUT)
			tw_r.tween_property(target, "scale", base_scale, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			if is_future:
				_radio_station = 0
				AudioEngine.play_radio_station(0, true)
				radio_station_changed.emit(0, true)
				_spawn_tiny_puff(global_position + Vector3(0.0, 0.20, 0.06), Color(0.68, 0.74, 0.84), 3, false)
			else:
				_radio_station = (_radio_station + 1) % 4
				AudioEngine.play_radio_station(_radio_station, false)
				radio_station_changed.emit(_radio_station, false)
				if _radio_station > 0:
					_spawn_tiny_puff(global_position + Vector3(0.0, 0.24, 0.06), Color(0.96, 0.78, 0.42), 5, false)

		"faucet":
			if is_future:
				faucet_open = false
				AudioEngine.set_faucet_running(false)
				AudioEngine.play_faucet_splash(true)
			else:
				faucet_open = not faucet_open
				AudioEngine.play_faucet_splash(false)
				AudioEngine.set_faucet_running(faucet_open)
			faucet_toggled.emit(faucet_open and (not is_future), is_future)
			_trigger_micro_haptic(10)
			if toggle_node != null:
				var tw_f := toggle_node.create_tween()
				tw_f.tween_property(toggle_node, "rotation:y", toggle_node.rotation.y + 0.9, 0.18).set_ease(Tween.EASE_OUT)
			var drop_col: Color = Color(0.56, 0.76, 0.92) if not is_future else Color(0.46, 0.62, 0.78)
			_spawn_tiny_puff(global_position + Vector3(0.0, -0.05, 0.12), drop_col, 8, true)

		"drawer":
			AudioEngine.play_drawer_slide()
			_trigger_micro_haptic(12)
			if not _drawer_base_rot_saved:
				_drawer_base_rot = target.rotation
				_drawer_base_rot_saved = true
			ensure_drawer_nature_2056()
			var dest: Vector3 = base_toggle_pos + (slide_offset if _toggled else Vector3.ZERO)
			var tw_d := target.create_tween()
			tw_d.tween_property(target, "position", dest, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if is_future:
				_spawn_tiny_puff(global_position + slide_offset * 0.5 + Vector3(0.0, 0.08, 0.0), Color(0.62, 0.64, 0.68), 6, false)
			if _toggled and not _drawer_toy_spawned and not drawer_toy_kind.is_empty():
				_drawer_toy_spawned = true
				var out_d := slide_offset.normalized() if slide_offset.length_squared() > 0.001 else Vector3(0.0, 0.0, 1.0)
				drawer_toy_spawned.emit(global_position + out_d * 0.34 + Vector3(0.0, 0.08, 0.0), drawer_toy_kind, out_d)
			_sync_drawer_era_visual(is_future)
			_emit_trace_change()

		"violin":
			if string_instrument == "cello":
				AudioEngine.play_cello_pluck(_violin_note_idx)
			else:
				AudioEngine.play_violin_pluck(_violin_note_idx)
			_violin_note_idx = (_violin_note_idx + 1) % 4
			_trigger_micro_haptic(12)
			var tw_v := target.create_tween()
			tw_v.tween_property(target, "rotation:z", base_rotation.z + 0.095, 0.06).set_ease(Tween.EASE_OUT)
			tw_v.tween_property(target, "rotation:z", base_rotation.z - 0.05, 0.10).set_ease(Tween.EASE_IN_OUT)
			tw_v.tween_property(target, "rotation:z", base_rotation.z, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			var note_col: Color = Color(0.95, 0.80, 0.46) if not is_future else Color(0.64, 0.84, 0.96)
			_spawn_tiny_puff(global_position + Vector3(0.0, 0.42, 0.0), note_col, 3, false)

		"metronome":
			AudioEngine.play_metronome_tick(true)
			_metro_tick_acc = 0.0
			_trigger_micro_haptic(10)
			if not _toggled and toggle_node != null:
				var tw_m := toggle_node.create_tween()
				tw_m.tween_property(toggle_node, "rotation:z", 0.0, 0.22).set_ease(Tween.EASE_OUT)

		"globe":
			var spin_gain: float = clampf(power, 0.75, 2.2)
			_globe_ang_vel = clampf(_globe_ang_vel + spin_gain * 9.5, -24.0, 24.0)
			AudioEngine.play_globe_spin(spin_gain)
			_trigger_micro_haptic(10)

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
			clock_chimed.emit(is_future)
			var tw_c := target.create_tween()
			tw_c.tween_property(target, "rotation:z", 0.05, 0.09).set_ease(Tween.EASE_OUT)
			tw_c.tween_property(target, "rotation:z", 0.0, 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _trigger_soft_cat(is_future: bool) -> void:
	var target: Node3D = toggle_node if toggle_node != null else self
	var orig_s: Vector3 = base_scale
	var tw := target.create_tween()
	tw.tween_property(target, "scale", Vector3(orig_s.x * 1.07, orig_s.y * 0.86, orig_s.z * 1.07), 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", orig_s, 0.38).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if stain_kind == "flour":
		var flour_col := Color(0.92, 0.89, 0.82, 0.74)
		_spawn_tiny_puff(global_position + Vector3(0.0, 0.22, 0.0), flour_col, 10, false)
		stain_created.emit(global_position, "flour", flour_col, 0.58, "both")
	else:
		_spawn_tiny_puff(global_position + Vector3(0.0, 0.14, 0.0), shard_color, 5, false)
	if sound_kind == "scratch":
		AudioEngine.play_scratch()
	else:
		AudioEngine.play_prop_bump("cushion", is_future, 0.85)
	_trigger_micro_haptic(10)


const YARN_CORD_RADIUS: float = 0.0068


func _yarn_deterministic_wiggle(idx: int) -> float:
	var h: float = sin(float(idx) * 1.65 + _base_pos.x * 1.25 + _base_pos.z * 2.15)
	var h2: float = cos(float(idx) * 2.95 + _base_pos.x * 0.75 - _base_pos.z * 1.65)
	return clampf((h * 0.65 + h2 * 0.35) * 0.012, -0.012, 0.012)


func _resolve_yarn_ground_y(wx: float, wz: float, approx_y: float) -> float:
	var ground_y: float = 0.0
	var world_ref: World3D = get_world_3d()
	if world_ref != null and world_ref.direct_space_state != null:
		var origin := Vector3(wx, maxf(approx_y, 0.14) + 0.25, wz)
		var target := Vector3(wx, -0.25, wz)
		var query := PhysicsRayQueryParameters3D.create(origin, target)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit: Dictionary = world_ref.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hp: Vector3 = hit.get("position", Vector3.ZERO) as Vector3
			ground_y = maxf(0.0, hp.y)
	# I tappeti persiani hanno spessore visivo y = 0.018m sopra il collider del pavimento
	if ground_y < 0.016 and get_parent() != null and get_parent().has_method("detect_surface"):
		var surf: String = str(get_parent().call("detect_surface", Vector3(wx, 0.02, wz), "sol", {}))
		if surf == "carpet":
			ground_y = 0.018
	return ground_y


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _ensure_yarn_trail() -> void:
	if _yarn_init_done or get_parent() == null:
		return
	_yarn_init_done = true
	_yarn_array_mesh = ArrayMesh.new()
	_yarn_mat = StandardMaterial3D.new()
	_yarn_mat.albedo_color = Color(0.92, 0.88, 0.86, 1.0)
	_yarn_mat.albedo_texture = ProcTextures.yarn_cord_tex(yarn_color, false)
	_yarn_mat.roughness = 0.97
	_yarn_mat.metallic = 0.0
	_yarn_mat.metallic_specular = 0.03
	_yarn_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_yarn_mesh_inst = MeshInstance3D.new()
	_yarn_mesh_inst.name = "YarnTrail"
	_yarn_mesh_inst.mesh = _yarn_array_mesh
	_yarn_mesh_inst.material_override = _yarn_mat
	_yarn_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(_yarn_mesh_inst)
	var gy: float = _resolve_yarn_ground_y(position.x, position.z, position.y)
	var start_pt := Vector3(position.x, gy + 0.008, position.z)
	_yarn_points.append(start_pt)
	_yarn_offsets.append(Vector2.ZERO)
	_yarn_wiggles.append(0.0)
	_yarn_ground_y.append(gy)
	_yarn_last_pos = position
	_yarn_last_ball_anchor = start_pt
	if _yarn_moss_2056 == null:
		_yarn_moss_2056 = Node3D.new()
		_yarn_moss_2056.name = "YarnMoss2056"
		_yarn_moss_2056.visible = false
		get_parent().add_child(_yarn_moss_2056)
		for ti in range(2):
			var tuft := Node3D.new()
			tuft.name = "Tuft_%d" % ti
			_add_mini_fern_tuft(tuft, Vector3.ZERO, 0.65)
			_yarn_moss_2056.add_child(tuft)


func _sync_yarn_era_visual(is_future: bool) -> void:
	if _yarn_mat != null:
		_yarn_mat.albedo_texture = ProcTextures.yarn_cord_tex(yarn_color, is_future)
		_yarn_mat.albedo_color = Color(0.58, 0.62, 0.72, 1.0) if is_future else Color(0.92, 0.88, 0.86, 1.0)
		_yarn_mat.roughness = 0.98 if is_future else 0.97
		_yarn_mat.metallic_specular = 0.02
	if _yarn_mesh_inst != null:
		var active: bool = is_active_in_era(is_future)
		_yarn_mesh_inst.visible = active or (is_future and _yarn_points.size() >= 2)
	if _yarn_moss_2056 != null:
		var show_moss: bool = is_future and _yarn_points.size() >= 2
		_yarn_moss_2056.visible = show_moss
		if show_moss:
			var n: int = _yarn_points.size()
			var idxs: Array[int] = [clampi(int(round(float(n - 1) * 0.33)), 0, n - 1), clampi(int(round(float(n - 1) * 0.68)), 0, n - 1)]
			for ti in range(mini(2, _yarn_moss_2056.get_child_count())):
				var ch := _yarn_moss_2056.get_child(ti) as Node3D
				if ch != null:
					var pt: Vector3 = _yarn_points[idxs[ti]]
					ch.position = Vector3(pt.x, pt.y + 0.004, pt.z)


func ensure_drawer_nature_2056() -> void:
	if _drawer_nature_2056 != null:
		return
	var target: Node3D = toggle_node if toggle_node != null else self
	if not _drawer_base_rot_saved:
		_drawer_base_rot = target.rotation
		_drawer_base_rot_saved = true
	var nat := Node3D.new()
	nat.name = "DrawerNature2056"
	nat.visible = false
	nat.position = Vector3(0.0, drawer_top_offset_y + 0.01, 0.0)
	target.add_child(nat)
	var cap_m := StandardMaterial3D.new()
	cap_m.albedo_color = Color(0.32, 0.72, 0.68, 1.0)
	cap_m.emission_enabled = true
	cap_m.emission = Color(0.28, 0.72, 0.66)
	cap_m.emission_energy_multiplier = 0.55
	cap_m.roughness = 0.62
	var stem_m := StandardMaterial3D.new()
	stem_m.albedo_color = Color(0.58, 0.62, 0.56, 1.0)
	stem_m.roughness = 0.90
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.010
	stem_mesh.bottom_radius = 0.014
	stem_mesh.height = 0.055
	stem_mesh.radial_segments = 8
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.028
	cap_mesh.height = 0.032
	cap_mesh.radial_segments = 8
	cap_mesh.rings = 5
	for mi_idx in range(2):
		var ox: float = -0.07 + float(mi_idx) * 0.11
		var oz: float = -0.02 + float(mi_idx) * 0.06
		var sc_m: float = 1.0 if mi_idx == 0 else 0.74
		var stem := MeshInstance3D.new()
		stem.mesh = stem_mesh
		stem.material_override = stem_m
		stem.position = Vector3(ox, 0.025 * sc_m, oz)
		stem.scale = Vector3.ONE * sc_m
		stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nat.add_child(stem)
		var cap := MeshInstance3D.new()
		cap.mesh = cap_mesh
		cap.material_override = cap_m
		cap.position = Vector3(ox, 0.052 * sc_m, oz)
		cap.scale = Vector3.ONE * sc_m
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nat.add_child(cap)
	_add_mini_fern_tuft(nat, Vector3(0.06, 0.0, -0.03), 0.78)
	_drawer_nature_2056 = nat


func _sync_drawer_era_visual(is_future: bool) -> void:
	var target: Node3D = toggle_node if toggle_node != null else self
	if not _drawer_base_rot_saved:
		_drawer_base_rot = target.rotation
		_drawer_base_rot_saved = true
	if _drawer_nature_2056 != null:
		_drawer_nature_2056.visible = is_future and _toggled
	if is_future and _toggled:
		target.rotation = _drawer_base_rot + Vector3(0.0, 0.045, 0.055)
	else:
		target.rotation = _drawer_base_rot


func _add_mini_fern_tuft(parent_node: Node3D, base_pos: Vector3, scale_f: float = 1.0) -> void:
	_ensure_shared_meshes()
	var leaf_m := StandardMaterial3D.new()
	leaf_m.albedo_color = Color(0.20, 0.36, 0.19, 1.0)
	leaf_m.roughness = 0.90
	leaf_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var moss_m := StandardMaterial3D.new()
	moss_m.albedo_color = Color(0.18, 0.30, 0.16, 0.94)
	moss_m.roughness = 0.96
	var disc := MeshInstance3D.new()
	disc.mesh = _cached_stain_cyl
	disc.material_override = moss_m
	disc.position = base_pos + Vector3(0.0, 0.004, 0.0)
	disc.scale = Vector3(0.28 * scale_f, 1.4, 0.28 * scale_f)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(disc)
	var leaf_quad := QuadMesh.new()
	leaf_quad.size = Vector2(0.048 * scale_f, 0.115 * scale_f)
	for li in range(3):
		var yaw: float = float(li) * (TAU / 3.0) + 0.35
		var lmi := MeshInstance3D.new()
		lmi.mesh = leaf_quad
		lmi.material_override = leaf_m
		lmi.position = base_pos + Vector3(sin(yaw) * 0.03 * scale_f, 0.045 * scale_f, cos(yaw) * 0.03 * scale_f)
		lmi.rotation = Vector3(-0.62, yaw, 0.0)
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent_node.add_child(lmi)


func _record_yarn_motion() -> void:
	_ensure_yarn_trail()
	var step_d: float = Vector2(position.x - _yarn_last_pos.x, position.z - _yarn_last_pos.z).length()
	if step_d < 0.002:
		return
	_yarn_last_pos = position
	_yarn_dist_acc += step_d
	_yarn_unrolled_len += step_d
	var live_gy: float = _resolve_yarn_ground_y(position.x, position.z, position.y)
	_yarn_last_ball_anchor = Vector3(position.x, live_gy + 0.008, position.z)
	_yarn_dirty = true
	if _yarn_dist_acc >= 0.26:
		_yarn_dist_acc = 0.0
		var pt := Vector3(position.x, live_gy + 0.008, position.z)
		# Evita cappi o gomiti secchi quando il gomitolo inverte marcia vicino alle zampe
		if _yarn_points.size() >= 2:
			var p_prev: Vector3 = _yarn_points[_yarn_points.size() - 1]
			var p_prev2: Vector3 = _yarn_points[_yarn_points.size() - 2]
			var v_old := Vector2(p_prev.x - p_prev2.x, p_prev.z - p_prev2.z)
			var v_new := Vector2(pt.x - p_prev.x, pt.z - p_prev.z)
			if v_old.length() > 0.04 and v_new.length() > 0.04:
				if v_old.normalized().dot(v_new.normalized()) < -0.15:
					_yarn_points[_yarn_points.size() - 1] = p_prev.lerp(pt, 0.45)
					_yarn_points[_yarn_points.size() - 1].y = live_gy + 0.008
					_yarn_ground_y[_yarn_ground_y.size() - 1] = live_gy
					return
		_yarn_points.append(pt)
		_yarn_offsets.append(Vector2.ZERO)
		_yarn_wiggles.append(_yarn_deterministic_wiggle(_yarn_points.size()) * 0.42)
		_yarn_ground_y.append(live_gy)
		# Limite morbido: max 9 punti ben distanziati per curva pulita senza zig-zag
		if _yarn_points.size() > 9:
			_yarn_points.remove_at(0)
			_yarn_offsets.remove_at(0)
			_yarn_wiggles.remove_at(0)
			_yarn_ground_y.remove_at(0)
	if visual_root != null:
		var shrink: float = clampf(1.0 - _yarn_unrolled_len * 0.036, 0.72, 1.0)
		visual_root.scale = Vector3.ONE * shrink


func _update_yarn_trail(dt: float, cat_pos: Vector3, cat_speed: float) -> void:
	if _yarn_points.size() < 1:
		return
	_yarn_sway_cd = maxf(0.0, _yarn_sway_cd - dt)
	var any_sway: bool = false
	for i in range(_yarn_offsets.size()):
		var off: Vector2 = _yarn_offsets[i]
		if off.length_squared() > 0.00001:
			_yarn_offsets[i] = off * exp(-3.5 * dt)
			any_sway = true
	# Se il gatto cammina sul filo, lo scosta dolcemente senza creare anelli stretti sulle zampe
	if cat_speed > 0.25 and cat_pos.y < 0.25:
		for i in range(_yarn_points.size()):
			var pt: Vector3 = _yarn_points[i]
			var d_xz := Vector2(pt.x - cat_pos.x, pt.z - cat_pos.z)
			var dist := d_xz.length()
			if dist < 0.26 and dist > 0.001:
				var push := d_xz.normalized() * clampf((0.26 - dist) * 0.26, 0.0, 0.065)
				_yarn_offsets[i] = (_yarn_offsets[i] + push).limit_length(0.075)
				any_sway = true
	var anchor_dist: float = Vector2(position.x - _yarn_last_ball_anchor.x, position.z - _yarn_last_ball_anchor.z).length()
	if anchor_dist > 0.008 and _yarn_points.size() >= 1:
		var gy_live: float = _resolve_yarn_ground_y(position.x, position.z, position.y)
		_yarn_last_ball_anchor = Vector3(position.x, gy_live + 0.008, position.z)
		_yarn_dirty = true
	if not _yarn_dirty and not any_sway:
		return
	_yarn_dirty = false
	if _yarn_array_mesh == null:
		return
	var ctrl_pts: Array[Vector3] = []
	var ctrl_gys: Array[float] = []
	var n: int = _yarn_points.size()
	for i in range(n):
		var cur: Vector3 = _yarn_points[i]
		var gy_i: float = _yarn_ground_y[i] if i < _yarn_ground_y.size() else maxf(0.0, cur.y - 0.008)
		var off: Vector2 = _yarn_offsets[i]
		var wig: float = _yarn_wiggles[i] if i < _yarn_wiggles.size() else 0.0
		var prev_p: Vector3 = _yarn_points[maxi(0, i - 1)]
		var next_p: Vector3 = _yarn_points[mini(n - 1, i + 1)]
		var tang := Vector2(next_p.x - prev_p.x, next_p.z - prev_p.z)
		if tang.length_squared() < 0.00001:
			tang = Vector2(1.0, 0.0)
		else:
			tang = tang.normalized()
		var perp := Vector2(-tang.y, tang.x)
		var wig_off: Vector2 = perp * wig if i > 0 and i < n - 1 else Vector2.ZERO
		ctrl_pts.append(Vector3(cur.x + off.x + wig_off.x, gy_i + 0.008, cur.z + off.y + wig_off.y))
		ctrl_gys.append(gy_i)
	# Ancora viva alla base del gomitolo (piatta a gy + 0.008, zero picchi verticali)
	if visible and ctrl_pts.size() >= 1:
		var last_cp: Vector3 = ctrl_pts[ctrl_pts.size() - 1]
		if Vector2(_yarn_last_ball_anchor.x - last_cp.x, _yarn_last_ball_anchor.z - last_cp.z).length() > 0.04:
			var gy_ball: float = maxf(0.0, _yarn_last_ball_anchor.y - 0.008)
			ctrl_pts.append(Vector3(_yarn_last_ball_anchor.x, gy_ball + 0.008, _yarn_last_ball_anchor.z))
			ctrl_gys.append(gy_ball)
	if ctrl_pts.size() < 2:
		return
	# Passata morbida di rilassamento Laplaciano sui punti interni: raggio di curvatura sempre naturale e pulito
	if ctrl_pts.size() >= 3:
		var relaxed: Array[Vector3] = ctrl_pts.duplicate()
		for ri in range(1, ctrl_pts.size() - 1):
			var avg_xz: Vector3 = ctrl_pts[ri - 1] * 0.22 + ctrl_pts[ri] * 0.56 + ctrl_pts[ri + 1] * 0.22
			relaxed[ri] = Vector3(avg_xz.x, ctrl_gys[ri] + 0.008, avg_xz.z)
		ctrl_pts = relaxed

	# Campionamento spline Catmull-Rom morbida schiacciata rigidamente su gy + 0.008
	var samples: Array[Vector3] = []
	var c_len: int = ctrl_pts.size()
	var subs: int = 5
	for ci in range(c_len - 1):
		var p0: Vector3 = ctrl_pts[maxi(0, ci - 1)]
		var p1: Vector3 = ctrl_pts[ci]
		var p2: Vector3 = ctrl_pts[ci + 1]
		var p3: Vector3 = ctrl_pts[mini(c_len - 1, ci + 2)]
		var gy1: float = ctrl_gys[ci]
		var gy2: float = ctrl_gys[ci + 1]
		for si in range(subs):
			var t: float = float(si) / float(subs)
			var sp: Vector3 = _catmull_rom(p0, p1, p2, p3, t)
			sp.y = lerpf(gy1, gy2, t) + 0.008
			samples.append(sp)
	var end_pt: Vector3 = ctrl_pts[c_len - 1]
	end_pt.y = ctrl_gys[c_len - 1] + 0.008
	samples.append(end_pt)
	if samples.size() < 2:
		return

	# Costruzione tubo cilindrico 3D a 6 facce con normali lisce e UV elicoidale ripetuta
	var sides: int = 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings_v: Array = []
	var rings_n: Array = []
	var arc_lens: Array[float] = []
	var total_len: float = 0.0
	var s_count: int = samples.size()
	for i in range(s_count):
		if i > 0:
			total_len += samples[i].distance_to(samples[i - 1])
		arc_lens.append(total_len)
		var prev_s: Vector3 = samples[maxi(0, i - 1)]
		var next_s: Vector3 = samples[mini(s_count - 1, i + 1)]
		var fwd: Vector3 = next_s - prev_s
		if fwd.length_squared() < 0.000001:
			fwd = Vector3.FORWARD
		else:
			fwd = fwd.normalized()
		var up_ref := Vector3.UP
		if absf(fwd.dot(up_ref)) > 0.92:
			up_ref = Vector3.RIGHT
		var right: Vector3 = fwd.cross(up_ref).normalized()
		var up_b: Vector3 = right.cross(fwd).normalized()
		# Leggero assottigliamento sulla punta del codino libero
		var rad: float = YARN_CORD_RADIUS
		if i == 0:
			rad *= 0.62
		elif i == 1:
			rad *= 0.82
		var rv: Array[Vector3] = []
		var rn: Array[Vector3] = []
		for si in range(sides + 1):
			var ang: float = (float(si) / float(sides)) * TAU
			var nrm: Vector3 = (right * cos(ang) + up_b * sin(ang)).normalized()
			rn.append(nrm)
			rv.append(samples[i] + nrm * rad)
		rings_v.append(rv)
		rings_n.append(rn)

	var uv_scale_x: float = 16.0
	for i in range(s_count - 1):
		var u0: float = arc_lens[i] * uv_scale_x
		var u1: float = arc_lens[i + 1] * uv_scale_x
		var rv0: Array[Vector3] = rings_v[i] as Array[Vector3]
		var rv1: Array[Vector3] = rings_v[i + 1] as Array[Vector3]
		var rn0: Array[Vector3] = rings_n[i] as Array[Vector3]
		var rn1: Array[Vector3] = rings_n[i + 1] as Array[Vector3]
		for si in range(sides):
			var v0: float = float(si) / float(sides)
			var v1: float = float(si + 1) / float(sides)
			# Triangolo A
			st.set_normal(rn0[si])
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(rv0[si])
			st.set_normal(rn1[si])
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(rv1[si])
			st.set_normal(rn1[si + 1])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(rv1[si + 1])
			# Triangolo B
			st.set_normal(rn0[si])
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(rv0[si])
			st.set_normal(rn1[si + 1])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(rv1[si + 1])
			st.set_normal(rn0[si + 1])
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(rv0[si + 1])

	_yarn_array_mesh.clear_surfaces()
	st.commit(_yarn_array_mesh)
	if _yarn_moss_2056 != null and _yarn_moss_2056.visible:
		_sync_yarn_era_visual(_last_era_future)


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
