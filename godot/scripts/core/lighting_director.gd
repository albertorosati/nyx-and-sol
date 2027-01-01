class_name LightingDirector
extends RefCounted

## Regia unica di luce per le 4 stanze: ambiente, key dalla finestra, sorgenti pratiche e bounce.

const AMBIENT_ENERGY_PAST: float = 0.11
const AMBIENT_ENERGY_FUTURE: float = 0.13
const EXPOSURE_MIN: float = 0.95
const EXPOSURE_MAX: float = 1.05
const PRACTICAL_FIRE_COLOR := Color(1.0, 0.678, 0.40) # #ffad66
const PRACTICAL_TUNGSTEN_COLOR := Color(1.0, 0.745, 0.478) # #ffbe7a
const PRACTICAL_MOON_COLOR := Color(0.58, 0.76, 0.96)
const LIFTED_BLACK_COLOR := Color(0.051, 0.071, 0.102) # #0d121a


static func room_profile(room_id: String) -> Dictionary:
	match room_id:
		"room2":
			return {
				"room_index": 2,
				"past_sky_top": Color(0.36, 0.44, 0.68),
				"past_sky_mid": Color(0.70, 0.54, 0.50),
				"past_sky_low": Color(0.92, 0.66, 0.46),
				"past_sky_tint": Color(0.92, 0.85, 0.78),
				"shaft_past": Color(0.98, 0.84, 0.56),
				"amb_past": Color(0.56, 0.49, 0.36),
				"sun_past": Color(0.98, 0.85, 0.62),
				"sun_energy_past": 0.90,
				"fut_sky_top": Color(0.03, 0.08, 0.18),
				"fut_sky_mid": Color(0.11, 0.22, 0.38),
				"fut_sky_low": Color(0.24, 0.42, 0.64),
				"fut_sky_tint": Color(0.78, 0.88, 0.98),
				"shaft_fut": Color(0.68, 0.86, 1.00),
				"amb_fut": Color(0.20, 0.30, 0.44),
				"sun_fut": Color(0.78, 0.88, 0.98),
				"sun_energy_fut": 0.82,
				"exp_past": 1.00,
				"exp_fut": 1.01,
				"past_night": 0.0,
				"extra_stars": 0.05,
				"rain_intensity": 1.15,
				"moon_clarity": 1.24,
				"practical_bounce": Vector3(-0.52, 0.28, 0.88),
				"practical_bounce_color": Color(0.84, 0.90, 0.62),
			}
		"room3":
			return {
				"room_index": 3,
				"past_sky_top": Color(0.38, 0.50, 0.74),
				"past_sky_mid": Color(0.78, 0.62, 0.50),
				"past_sky_low": Color(0.98, 0.74, 0.46),
				"past_sky_tint": Color(0.95, 0.88, 0.78),
				"shaft_past": Color(1.0, 0.87, 0.58),
				"amb_past": Color(0.68, 0.56, 0.38),
				"sun_past": Color(1.0, 0.88, 0.64),
				"sun_energy_past": 1.18,
				"fut_sky_top": Color(0.03, 0.08, 0.18),
				"fut_sky_mid": Color(0.11, 0.22, 0.38),
				"fut_sky_low": Color(0.24, 0.42, 0.64),
				"fut_sky_tint": Color(0.78, 0.88, 0.98),
				"shaft_fut": Color(0.68, 0.86, 1.00),
				"amb_fut": Color(0.24, 0.35, 0.50),
				"sun_fut": Color(0.78, 0.88, 0.98),
				"sun_energy_fut": 1.08,
				"exp_past": 1.04,
				"exp_fut": 1.05,
				"past_night": 0.0,
				"extra_stars": 0.0,
				"rain_intensity": 1.34,
				"moon_clarity": 1.16,
				"practical_bounce": Vector3(-3.68, 0.26, -3.15),
				"practical_bounce_color": Color(1.0, 0.76, 0.44),
			}
		"room4":
			return {
				"room_index": 4,
				"past_sky_top": Color(0.38, 0.48, 0.72),
				"past_sky_mid": Color(0.76, 0.60, 0.48),
				"past_sky_low": Color(0.96, 0.70, 0.44),
				"past_sky_tint": Color(0.94, 0.87, 0.78),
				"shaft_past": Color(1.0, 0.86, 0.56),
				"amb_past": Color(0.68, 0.55, 0.38),
				"sun_past": Color(1.0, 0.87, 0.63),
				"sun_energy_past": 1.20,
				"fut_sky_top": Color(0.03, 0.08, 0.18),
				"fut_sky_mid": Color(0.11, 0.22, 0.38),
				"fut_sky_low": Color(0.24, 0.42, 0.64),
				"fut_sky_tint": Color(0.78, 0.88, 0.98),
				"shaft_fut": Color(0.70, 0.86, 1.00),
				"amb_fut": Color(0.24, 0.35, 0.50),
				"sun_fut": Color(0.80, 0.90, 1.00),
				"sun_energy_fut": 1.12,
				"exp_past": 1.05,
				"exp_fut": 1.05,
				"past_night": 0.0,
				"extra_stars": 0.0,
				"rain_intensity": 0.30,
				"moon_clarity": 1.38,
				"practical_bounce": Vector3(0.20, 0.30, -3.42),
				"practical_bounce_color": Color(1.0, 0.78, 0.48),
			}
		_:
			return {
				"room_index": 1,
				"past_sky_top": Color(0.38, 0.48, 0.72),
				"past_sky_mid": Color(0.76, 0.58, 0.48),
				"past_sky_low": Color(0.98, 0.70, 0.43),
				"past_sky_tint": Color(0.94, 0.86, 0.78),
				"shaft_past": Color(1.0, 0.86, 0.56),   # Luce tardo pomeriggio caldo dorato dalla finestra
				"amb_past": Color(0.66, 0.53, 0.34),    # Riempimento ambientale caldo ocra/seppia (nessun angolo nero)
				"sun_past": Color(1.0, 0.87, 0.62),     # Sole caldo tardo pomeriggio
				"sun_energy_past": 0.96,
				"fut_sky_top": Color(0.03, 0.08, 0.18),
				"fut_sky_mid": Color(0.11, 0.22, 0.38),
				"fut_sky_low": Color(0.24, 0.42, 0.64),
				"fut_sky_tint": Color(0.78, 0.88, 0.98),
				"shaft_fut": Color(0.68, 0.86, 1.00),
				"amb_fut": Color(0.21, 0.31, 0.45),
				"sun_fut": Color(0.78, 0.88, 0.98),
				"sun_energy_fut": 0.86,
				"exp_past": 1.00,
				"exp_fut": 1.01,
				"past_night": 0.0,
				"extra_stars": 0.0,
				"rain_intensity": 0.42,
				"moon_clarity": 1.32,
				"practical_bounce": Vector3(3.05, 0.30, -3.15),
				"practical_bounce_color": PRACTICAL_FIRE_COLOR,
			}


static func setup_environment(
	env: Environment,
	hemi_sky: ProceduralSkyMaterial,
	sun: DirectionalLight3D,
	fill: DirectionalLight3D,
	desktop_forward: bool
) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = LIFTED_BLACK_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = Color(0.235, 0.306, 0.420)
	env.ambient_light_energy = AMBIENT_ENERGY_PAST
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if desktop_forward else Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = desktop_forward
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.0
	env.adjustment_saturation = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.12, 0.16)
	env.fog_density = 0.012
	env.fog_aerial_perspective = 0.06

	if hemi_sky != null:
		hemi_sky.sky_top_color = Color(0.24, 0.29, 0.42)
		hemi_sky.sky_horizon_color = Color(0.18, 0.22, 0.30)
		hemi_sky.ground_horizon_color = Color(0.14, 0.16, 0.22)
		hemi_sky.ground_bottom_color = Color(0.08, 0.10, 0.15)
		hemi_sky.sky_energy_multiplier = 0.0
		hemi_sky.ground_energy_multiplier = 0.0

	sun.set_meta(&"is_physical_source", true)
	sun.light_specular = 0.30
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 22.0
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 2.8
	sun.shadow_opacity = 0.84
	if fill != null:
		fill.visible = false
		fill.light_energy = 0.0
		fill.light_specular = 0.0

	if desktop_forward:
		env.ssao_enabled = true
		env.ssao_radius = 0.70
		env.ssao_intensity = 1.45
		env.ssao_detail = 0.50
		env.ssil_enabled = true
		env.ssil_radius = 2.5
		env.ssil_intensity = 0.42
		env.glow_enabled = true
		env.glow_hdr_threshold = 1.0
		env.glow_intensity = 0.30
		env.glow_bloom = 0.12
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_anisotropy = 0.62
		env.volumetric_fog_detail_spread = 1.5
		env.volumetric_fog_length = 26.0
		env.volumetric_fog_gi_inject = 0.30
	else:
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.glow_enabled = false
		env.volumetric_fog_enabled = false


static func apply_room_environment(
	env: Environment,
	hemi_sky: ProceduralSkyMaterial,
	sun: DirectionalLight3D,
	fill: DirectionalLight3D,
	room_id: String,
	blend: float,
	desktop_forward: bool
) -> Dictionary:
	var profile := room_profile(room_id)
	var b := clampf(blend, 0.0, 1.0)
	var amb_past: Color = profile["amb_past"]
	var amb_fut: Color = profile["amb_fut"]
	var sun_past: Color = profile["sun_past"]
	var sun_fut: Color = profile["sun_fut"]

	env.background_color = LIFTED_BLACK_COLOR.lerp(Color(0.038, 0.055, 0.088), b)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = amb_past.lerp(amb_fut, b)
	var amb_past_e: float = 0.25 if room_id == "room1" else (0.24 if room_id == "room2" else 0.36)
	var amb_fut_e: float = 0.25 if room_id == "room1" else (0.23 if room_id == "room2" else 0.34)
	env.ambient_light_energy = lerpf(amb_past_e, amb_fut_e, b)
	env.fog_light_color = Color(0.10, 0.12, 0.16).lerp(Color(0.035, 0.08, 0.15), b)
	env.fog_density = 0.012
	env.tonemap_exposure = clampf(lerpf(float(profile["exp_past"]), float(profile["exp_fut"]), b), EXPOSURE_MIN, EXPOSURE_MAX)
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = lerpf(1.02, 0.98, b)

	if hemi_sky != null:
		hemi_sky.sky_energy_multiplier = 0.0
		hemi_sky.ground_energy_multiplier = 0.0

	sun.light_color = sun_past.lerp(sun_fut, b)
	sun.light_energy = lerpf(float(profile["sun_energy_past"]), float(profile["sun_energy_fut"]), b)
	sun.light_specular = lerpf(0.28, 0.32, b)
	if fill != null:
		fill.visible = false
		fill.light_energy = 0.0
		fill.light_specular = 0.0

	if desktop_forward:
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.64, 0.68, 0.76).lerp(Color(0.26, 0.40, 0.60), b)
		env.volumetric_fog_emission = Color(0.04, 0.05, 0.07).lerp(Color(0.025, 0.05, 0.10), b)
		env.volumetric_fog_emission_energy = 0.04
		env.glow_hdr_threshold = 1.0
		env.glow_intensity = 0.30
		env.glow_bloom = 0.12
	return profile


static func calibrate_warm_light(light: Light3D, color: Color, is_fire: bool, specular: float) -> void:
	light.light_color = PRACTICAL_FIRE_COLOR.lerp(color, 0.18) if is_fire else color
	light.light_specular = clampf(specular, 0.26, 0.32) if specular > 0.0 else 0.0
	if light is OmniLight3D:
		var omni := light as OmniLight3D
		omni.omni_attenuation = clampf(omni.omni_attenuation, 1.8, 2.2)
	elif light is SpotLight3D:
		var spot := light as SpotLight3D
		spot.spot_attenuation = clampf(spot.spot_attenuation, 1.8, 2.2)


static func setup_room_bounces(room: RoomBase, room_id: String) -> void:
	if not room.bounce_lights.is_empty():
		return
	var profile := room_profile(room_id)
	var source_bounce := _add_bounce_light(room, "PracticalBounce", profile["practical_bounce"] as Vector3, 6.4, 0.24)
	room.bounce_lights.append(source_bounce)
	room.bounce_kinds.append("practical")

	if not room.window_rigs.is_empty():
		var rig: Dictionary = room.window_rigs[0]
		var root: Node3D = rig.get("root") as Node3D
		var pool_local: Vector3 = rig.get("pool_local", Vector3(0.0, 0.20, 2.6)) as Vector3
		if root != null:
			var pool_pos := root.to_global(pool_local)
			pool_pos.y += 0.26
			var window_bounce := _add_bounce_light(room, "WindowBounce", pool_pos, 7.2, 0.20)
			room.bounce_lights.append(window_bounce)
			room.bounce_kinds.append("window")


static func update_room_bounces(room: RoomBase, room_id: String, blend: float) -> void:
	var profile := room_profile(room_id)
	var window_past: Color = profile["shaft_past"]
	var window_fut: Color = profile["shaft_fut"]
	var practical_past: Color = profile.get("practical_bounce_color", PRACTICAL_TUNGSTEN_COLOR) as Color
	var warm_f: float = clampf(1.0 - blend * 1.45, 0.0, 1.0)
	for i in range(room.bounce_lights.size()):
		var light := room.bounce_lights[i]
		if light == null:
			continue
		if room.bounce_kinds[i] == "window":
			light.light_color = window_past.lerp(window_fut, blend)
			var win_past_e: float = 0.0 if room_id in ["room1", "room2"] else 0.42
			var win_fut_e: float = 0.28 if room_id == "room1" else (0.20 if room_id == "room2" else 0.38)
			light.light_energy = lerpf(win_past_e, win_fut_e, blend)
		else:
			light.light_color = practical_past
			var prac_past_e: float = 0.0 if room_id in ["room1", "room2"] else 0.32
			light.light_energy = prac_past_e * warm_f
		light.visible = light.light_energy > 0.005


static func _add_bounce_light(room: RoomBase, label: String, pos: Vector3, range_val: float, energy: float) -> OmniLight3D:
	var bounce := OmniLight3D.new()
	bounce.name = label
	bounce.position = pos
	bounce.light_energy = energy
	bounce.light_specular = 0.0
	bounce.omni_range = range_val
	bounce.omni_attenuation = 2.0
	bounce.shadow_enabled = false
	room.add_child(bounce)
	return bounce
