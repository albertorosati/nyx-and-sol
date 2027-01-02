import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const GODOT_DIR = path.join(ROOT, 'godot');

const errors = [];

function walk(dir) {
  let out = [];
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.name === '.godot') continue;
    const full = path.join(dir, e.name);
    if (e.isDirectory()) out = out.concat(walk(full));
    else out.push(full);
  }
  return out;
}

const files = walk(GODOT_DIR);

// 1. Validate res:// paths
const resRe = /res:\/\/([A-Za-z0-9_./-]+)/g;
for (const file of files) {
  if (!/\.(gd|tscn|tres|godot|gdshader|cfg)$/.test(file)) continue;
  const txt = fs.readFileSync(file, 'utf8');
  for (const m of txt.matchAll(resRe)) {
    const target = path.join(GODOT_DIR, m[1]);
    if (!fs.existsSync(target)) {
      errors.push(`Missing res:// reference in ${path.relative(ROOT, file)}: res://${m[1]}`);
    }
  }
}

// 2. Validate input actions against project.godot
const projTxt = fs.readFileSync(path.join(GODOT_DIR, 'project.godot'), 'utf8');
const actRe = /Input\.[a-z_]+\(&"([a-z0-9_]+)"\)/g;
for (const file of files) {
  if (!file.endsWith('.gd')) continue;
  const txt = fs.readFileSync(file, 'utf8');
  for (const m of txt.matchAll(actRe)) {
    if (!projTxt.includes(`${m[1]}=`)) {
      errors.push(`Input action '${m[1]}' in ${path.relative(ROOT, file)} missing in project.godot`);
    }
  }
}

// 3. Validate room_state keys
const gsTxt = fs.readFileSync(path.join(GODOT_DIR, 'scripts', 'autoload', 'game_state.gd'), 'utf8');
const initBlock = gsTxt.split('func create_initial_room_state')[1].split('func get_room_id')[0];
const validKeys = new Set([...initBlock.matchAll(/"([a-z0-9_]+)":/g)].map((m) => m[1]));
for (const file of files) {
  if (!file.endsWith('.gd')) continue;
  const txt = fs.readFileSync(file, 'utf8');
  for (const m of txt.matchAll(/(?:state|room_state|st)\["([a-z0-9_]+)"\]/g)) {
    if (!validKeys.has(m[1])) {
      errors.push(`Undefined room_state key '${m[1]}' in ${path.relative(ROOT, file)}`);
    }
  }
  // 3b. Catch Godot 4.3 runtime/parse errors
  if (/Array\[[^\]]+\]\s*=.*\]\s+if\s+.*\s+else\s+\[/.test(txt)) {
    errors.push(`Typed Array ternary literal assignment in ${path.relative(ROOT, file)} (breaks in Godot 4.3)`);
  }
  if (/var\s+[a-zA-Z0-9_]+\s*:=\s*\[[^\]]+\]\s*\[/.test(txt)) {
    errors.push(`Untyped array literal subscript with ':=' in ${path.relative(ROOT, file)} (parse error in Godot 4.3)`);
  }
  if (/\bhas_shader_parameter\s*\(/.test(txt)) {
    errors.push(`Forbidden has_shader_parameter() call in ${path.relative(ROOT, file)} (removed in Godot 4.3)`);
  }
  if (/\bget_current_rendering_method\s*\(/.test(txt)) {
    errors.push(`Forbidden get_current_rendering_method() call in ${path.relative(ROOT, file)} (Godot 4.4+ only; use RenderingServer.get_rendering_device() + ProjectSettings.get_setting_with_override)`);
  }
  if (/\bDETAIL_BLEND_MODE_/.test(txt)) {
    errors.push(`Invalid BaseMaterial3D.DETAIL_BLEND_MODE_* constant in ${path.relative(ROOT, file)} (use BaseMaterial3D.BLEND_MODE_MUL / BLEND_MODE_MIX in Godot 4.3)`);
  }
  if (/\.blend_distance\s*=/.test(txt)) {
    errors.push(`Forbidden ReflectionProbe.blend_distance in ${path.relative(ROOT, file)} (Godot 4.4+ only, not in Godot 4.3)`);
  }
  if (/(?:get|set)_surface_override_material\s*\(/.test(txt) && !/\bget_surface_override_material_count\s*\(/.test(txt)) {
    errors.push(`Unbounded get/set_surface_override_material() without get_surface_override_material_count() in ${path.relative(ROOT, file)}`);
  }
}

// 3c. Validate method calls on autoloads & static helper classes
const classFiles = {
  AudioEngine: path.join(GODOT_DIR, 'scripts', 'autoload', 'audio_engine.gd'),
  AudioSynth: path.join(GODOT_DIR, 'scripts', 'core', 'audio_synth.gd'),
  GameState: path.join(GODOT_DIR, 'scripts', 'autoload', 'game_state.gd'),
  NetworkCoop: path.join(GODOT_DIR, 'scripts', 'autoload', 'network_coop.gd'),
  PuzzleLogic: path.join(GODOT_DIR, 'scripts', 'core', 'puzzle_logic.gd'),
  AmbientInteractables: path.join(GODOT_DIR, 'scripts', 'core', 'ambient_interactables.gd'),
  AntiPlasticPass: path.join(GODOT_DIR, 'scripts', 'core', 'anti_plastic_pass.gd'),
  MeshKit: path.join(GODOT_DIR, 'scripts', 'core', 'mesh_kit.gd'),
  ModelKit: path.join(GODOT_DIR, 'scripts', 'core', 'model_kit.gd'),
  ModelMaterialAdapter: path.join(GODOT_DIR, 'scripts', 'core', 'model_material_adapter.gd'),
  CraftedMeshes: path.join(GODOT_DIR, 'scripts', 'core', 'crafted_meshes.gd'),
  PostApocKit: path.join(GODOT_DIR, 'scripts', 'core', 'post_apoc_kit.gd'),
  ProcTextures: path.join(GODOT_DIR, 'scripts', 'core', 'proc_textures.gd'),
  SceneryKit: path.join(GODOT_DIR, 'scripts', 'core', 'scenery_kit.gd'),
  Scratchable: path.join(GODOT_DIR, 'scripts', 'core', 'scratchable.gd'),
  PushableProp: path.join(GODOT_DIR, 'scripts', 'core', 'pushable_prop.gd'),
  InteractionResolver: path.join(GODOT_DIR, 'scripts', 'core', 'interaction_resolver.gd'),
  InputPromptGlyphs: path.join(GODOT_DIR, 'scripts', 'core', 'input_prompt_glyphs.gd'),
  BotanyKit: path.join(GODOT_DIR, 'scripts', 'botany_kit.gd'),
  DailiesDirector: path.join(GODOT_DIR, 'scripts', 'dailies_director.gd'),
  PlaythroughVerifier: path.join(GODOT_DIR, 'scripts', 'tools', 'playthrough_verifier.gd'),
  WorkbenchRunner: path.join(GODOT_DIR, 'scripts', 'tools', 'workbench_runner.gd'),
  CaptureStanza1: path.join(GODOT_DIR, 'tools', 'capture_stanza1.gd'),
  NyxSolStyleApplier: path.join(GODOT_DIR, 'scripts', 'core', 'nyx_sol_style_applier.gd'),
  RuinTransforms: path.join(GODOT_DIR, 'scripts', 'core', 'ruin_transforms.gd'),
  Room1RuinKit: path.join(GODOT_DIR, 'scenes', 'ruin_kit', 'room1_ruin_kit.gd'),
  Room2RuinKit: path.join(GODOT_DIR, 'scenes', 'ruin_kit', 'room2_ruin_kit.gd'),
  EraProps: path.join(GODOT_DIR, 'scripts', 'rooms', 'era_props.gd'),
};
const builtinMethods = new Set(['new', 'connect', 'disconnect', 'emit', 'has_method', 'call', 'get', 'set']);
const classFuncs = {};
for (const [cls, fp] of Object.entries(classFiles)) {
  if (!fs.existsSync(fp)) continue;
  const src = fs.readFileSync(fp, 'utf8');
  classFuncs[cls] = new Set([...src.matchAll(/^(?:static\s+)?func\s+([a-zA-Z0-9_]+)\s*\(/gm)].map((m) => m[1]));
}
for (const file of files) {
  if (!file.endsWith('.gd')) continue;
  const lines = fs.readFileSync(file, 'utf8').split('\n');
  lines.forEach((line, idx) => {
    const code = line.split('#')[0];
    for (const [cls, fnSet] of Object.entries(classFuncs)) {
      const re = new RegExp(`\\b${cls}\\.([a-zA-Z0-9_]+)\\s*\\(`, 'g');
      for (const m of code.matchAll(re)) {
        if (!fnSet.has(m[1]) && !builtinMethods.has(m[1])) {
          errors.push(`Nonexistent method ${cls}.${m[1]}() in ${path.relative(ROOT, file)}:${idx + 1}`);
        }
      }
    }
  });
}

// 3d. Check undeclared local/member identifiers across all .gd files (catches parse/compile errors like undeclared vars)
{
  const gdFiles = files.filter((f) => f.endsWith('.gd'));
  const topDeclRe = /^(?:@(?:export\w*|onready|rpc|warning_ignore)(?:\([^)]*\))?\s+)*(?:static\s+)?(?:var|const)\s+(\w+)/;
  const classMeta = new Map();
  const classProps = new Map();
  for (const gf of gdFiles) {
    const lines = fs.readFileSync(gf, 'utf8').split(/\r?\n/);
    let cname = null;
    let ext = null;
    const props = new Set();
    let inEnum = false;
    for (const l of lines) {
      let m;
      if ((m = l.match(/^class_name\s+(\w+)/))) cname = m[1];
      if ((m = l.match(/^extends\s+(\w+)/))) ext = m[1];
      if ((m = l.match(/^class\s+(\w+)/))) props.add(m[1]);
      if ((m = l.match(topDeclRe))) props.add(m[1]);
      if ((m = l.match(/^signal\s+(\w+)/))) props.add(m[1]);
      if ((m = l.match(/^(?:static\s+)?func\s+(\w+)/))) props.add(m[1]);
      if ((m = l.match(/^enum\s+(\w+)\s*\{([^}]*)\}/))) {
        props.add(m[1]);
        for (const k of m[2].split(',')) { const kk = k.trim().split('=')[0].trim(); if (kk) props.add(kk); }
      } else if ((m = l.match(/^enum\s+(\w+)\s*\{/))) {
        props.add(m[1]); inEnum = true;
      } else if ((m = l.match(/^enum\s*\{([^}]*)\}/))) {
        for (const k of m[1].split(',')) { const kk = k.trim().split('=')[0].trim(); if (kk) props.add(kk); }
      } else if (inEnum) {
        if (l.includes('}')) inEnum = false;
        for (const k of l.replace(/#.*$/, '').replace(/[{}]/g, '').split(',')) {
          const kk = k.trim().split('=')[0].trim();
          if (kk) props.add(kk);
        }
      }
    }
    const key = cname || path.basename(gf, '.gd');
    classMeta.set(gf, { key, ext, lines });
    classProps.set(key, props);
  }
  const builtins = new Set([
    'true','false','null','self','super','PI','TAU','INF','NAN','OS','Engine','Time','Input','DisplayServer',
    'RenderingServer','PhysicsServer3D','ProjectSettings','ResourceLoader','DirAccess','FileAccess','JSON','Marshalls',
    'JavaScriptBridge','Performance','WorkerThreadPool','AudioServer','Geometry2D','Geometry3D','IP','Crypto',
    'Vector2','Vector2i','Vector3','Vector3i','Vector4','Vector4i','Color','Transform2D','Transform3D','Basis',
    'Quaternion','AABB','Plane','Rect2','Rect2i','NodePath','StringName','Callable','Signal','RID','PackedByteArray',
    'PackedInt32Array','PackedInt64Array','PackedFloat32Array','PackedFloat64Array','PackedStringArray','PackedVector2Array',
    'PackedVector3Array','PackedColorArray','Array','Dictionary','String','int','float','bool','Variant','Object','Node',
    'Node3D','Node2D','Control','CanvasLayer','MeshInstance3D','MultiMeshInstance3D','MultiMesh','StaticBody3D','CollisionShape3D','Area3D','CharacterBody3D',
    'RigidBody3D','Camera3D','CameraAttributes','CameraAttributesPractical','CameraAttributesPhysical','DirectionalLight3D','OmniLight3D','SpotLight3D','ReflectionProbe','WorldEnvironment','Environment','Sky',
    'ProceduralSkyMaterial','StandardMaterial3D','ShaderMaterial','Material','BaseMaterial3D','Shader','Mesh','ArrayMesh',
    'SurfaceTool','BoxMesh','SphereMesh','CylinderMesh','CapsuleMesh','PlaneMesh','QuadMesh','PrismMesh','TorusMesh',
    'TubeTrailMesh','RibbonTrailMesh','ImmediateMesh','BoxShape3D','SphereShape3D','CylinderShape3D','CapsuleShape3D',
    'ConvexPolygonShape3D','ConcavePolygonShape3D','CPUParticles3D','GPUParticles3D','Curve','Gradient','GradientTexture1D',
    'GradientTexture2D','NoiseTexture2D','FastNoiseLite','Image','ImageTexture','Texture2D','AudioStreamWAV',
    'AudioStreamPlayer','AudioStreamPlayer3D','AudioEffectReverb','AudioEffectLowPassFilter','AudioEffectDelay',
    'AudioEffectChorus','AudioEffectCompressor','AudioEffectLimiter','Tween','Timer','SubViewport','Viewport','SceneTree','Window','Label',
    'RichTextLabel','Button','Panel','PanelContainer','ColorRect','TextureRect','MarginContainer','VBoxContainer',
    'HBoxContainer','CenterContainer','GridContainer','ScrollContainer','BoxContainer','StyleBoxFlat','StyleBoxEmpty',
    'Theme','Font','SystemFont','FontVariation','FontFile','PackedScene','Resource','Script','GDScript','HTTPRequest',
    'MultiplayerAPI','ENetMultiplayerPeer','WebSocketMultiplayerPeer','RenderingDevice','TextureLayered','Animation',
    'AnimationMixer','AnimationTree','AnimationNodeBlendTree','AnimationNodeStateMachine','AnimationNodeStateMachinePlayback',
    'AnimationNodeStateMachineTransition','AnimationNodeAnimation','AnimationNodeTimeScale','BoneAttachment3D','Label3D',
    'RandomNumberGenerator','TextServer','CanvasItem','ShaderGlobalsOverride','Shape3D','PhysicsDirectSpaceState3D','InputMap',
    'PhysicsRayQueryParameters3D','PhysicsShapeQueryParameters3D','GeometryInstance3D','InputEvent','InputEventKey',
    'InputEventMouseButton','InputEventMouseMotion','InputEventScreenTouch','InputEventScreenDrag','InputEventJoypadButton',
    'InputEventJoypadMotion','FileDialog','HSlider','CheckButton','OptionButton','LineEdit','AcceptDialog','PopupMenu',
    'AudioStreamGenerator','AudioStreamPlayback','AudioStreamGeneratorPlayback','AudioBusLayout','AudioEffect',
    'print','prints','printt','printraw','printerr','push_error','push_warning','assert','preload','load',
    'abs','absf','absi','acos','acosh','asin','asinh','atan','atan2','atanh','bezier_derivative','bezier_interpolate',
    'bytes_to_var','bytes_to_var_with_objects','ceil','ceilf','ceili','clamp','clampf','clampi','cos','cosh',
    'cubic_interpolate','cubic_interpolate_angle','cubic_interpolate_angle_in_time','cubic_interpolate_in_time',
    'db_to_linear','deg_to_rad','ease','error_string','exp','floor','floorf','floori','fmod','fposmod','hash',
    'instance_from_id','inverse_lerp','is_equal_approx','is_finite','is_inf','is_instance_id_valid','is_instance_valid',
    'is_nan','is_same','is_zero_approx','lerp','lerp_angle','lerpf','linear_to_db','log','max','maxf','maxi','min',
    'minf','mini','move_toward','nearest_po2','pingpong','posmod','pow','rad_to_deg','rand_from_seed','randf','randf_range',
    'randfn','randi','randi_range','randomize','range','remap','rid_allocate_id','rid_from_int64','rotate_toward','round',
    'roundf','roundi','seed','sign','signf','signi','sin','sinh','smoothstep','snapped','snappedf','snappedi','sqrt',
    'step_decimals','str','str_to_var','tan','tanh','type_convert','type_string','typeof','var_to_bytes',
    'var_to_bytes_with_objects','var_to_str','weakref','wrap','wrapf','wrapi','rpc',
    'position','rotation','rotation_degrees','scale','global_position','global_rotation','global_transform','transform',
    'basis','visible','name','process_mode','multiplayer','layer','owner','text','color','value','min_value','max_value',
    'step','disabled','pressed','toggled','focus_mode','grow_horizontal','grow_vertical','layout_mode','anchors_preset',
    'mouse_default_cursor_shape','tooltip_text','clip_contents','size_flags_horizontal','size_flags_vertical',
    'mouse_filter','size','custom_minimum_size','pivot_offset','z_index','top_level','material_override','cast_shadow',
    'transparency','modulate','self_modulate','anchor_left','anchor_top','anchor_right','anchor_bottom','offset_left',
    'offset_top','offset_right','offset_bottom','light_color','light_energy','shadow_enabled','fov','environment','current',
    'mesh','shape','one_shot','wait_time','autostart','stream','volume_db','pitch_scale','playing','bus','emitting',
    'amount','lifetime','velocity','up_direction','floor_max_angle','collision_layer','collision_mask',
    'floor_stop_on_slope','floor_snap_length','safe_margin','motion_mode','texture','stretch_mode','expand_mode',
    'alignment','autowrap_mode','vertical_alignment','horizontal_alignment','fit_content','bbcode_enabled','theme',
    'get_tree','get_viewport','get_parent','get_node','get_node_or_null','get_children','get_child','get_child_count',
    'add_child','remove_child','queue_free','free','is_inside_tree','create_tween','set_process','set_physics_process',
    'set_process_input','set_process_unhandled_input','call_deferred','set_deferred','connect','disconnect','is_connected',
    'emit_signal','has_method','call','get','set','duplicate','to_local','to_global','look_at','rotate_y','rotate_x',
    'rotate_z','translate','move_and_slide','is_on_floor','is_on_wall','is_on_ceiling','get_slide_collision_count',
    'get_slide_collision','add_to_group','is_in_group','get_groups','add_theme_font_size_override',
    'add_theme_color_override','add_theme_stylebox_override','add_theme_constant_override','add_theme_font_override',
    'get_theme_font','start','stop','is_stopped','play','get_world_3d','get_last_motion','get_real_velocity',
    'set_meta','get_meta','has_meta','remove_meta','get_class','is_class','find_child','find_children','get_index',
    'move_child','unique_name_in_owner','get_path','is_queued_for_deletion','request_ready','notification',
    'propagate_call','draw_rect','draw_circle','draw_line','draw_arc','draw_string','draw_polygon','draw_polyline',
    'draw_colored_polygon','queue_redraw','get_size','get_rect','show','hide','grab_focus','release_focus','has_focus',
    'is_visible_in_tree','set_anchors_preset',
    'KEY_NONE','KEY_W','KEY_A','KEY_S','KEY_D','KEY_E','KEY_Q','KEY_R','KEY_F','KEY_C','KEY_P','KEY_H','KEY_M','KEY_L','KEY_T',
    'KEY_SPACE','KEY_SHIFT','KEY_CTRL','KEY_ESCAPE','KEY_TAB','KEY_ENTER','KEY_KP_ENTER','KEY_LEFT','KEY_RIGHT',
    'KEY_UP','KEY_DOWN','KEY_1','KEY_2','KEY_3','KEY_4','KEY_5','KEY_6','KEY_7','KEY_8','KEY_9','KEY_0',
    'MOUSE_BUTTON_LEFT','MOUSE_BUTTON_RIGHT','MOUSE_BUTTON_WHEEL_UP','MOUSE_BUTTON_WHEEL_DOWN',
    'JOY_BUTTON_A','JOY_BUTTON_B','JOY_BUTTON_X','JOY_BUTTON_Y','OK','ERR_OK','ERR_FILE_NOT_FOUND',
    'TYPE_BOOL','TYPE_INT','TYPE_FLOAT','TYPE_STRING','TYPE_VECTOR2','TYPE_VECTOR3','TYPE_COLOR','TYPE_DICTIONARY',
    'TYPE_ARRAY','TYPE_OBJECT','HORIZONTAL_ALIGNMENT_CENTER','HORIZONTAL_ALIGNMENT_LEFT','HORIZONTAL_ALIGNMENT_RIGHT',
    'VERTICAL_ALIGNMENT_CENTER','VERTICAL_ALIGNMENT_TOP','VERTICAL_ALIGNMENT_BOTTOM','PROPERTY_HINT_NONE',
    'PROCESS_MODE_ALWAYS','PROCESS_MODE_INHERIT','PROCESS_MODE_DISABLED','PRESET_FULL_RECT','PRESET_CENTER',
    'PRESET_TOP_LEFT','PRESET_TOP_RIGHT','PRESET_BOTTOM_LEFT','PRESET_BOTTOM_RIGHT','SIZE_EXPAND_FILL',
    'SIZE_SHRINK_CENTER','SIZE_FILL','MOUSE_FILTER_IGNORE','MOUSE_FILTER_STOP','MOUSE_FILTER_PASS',
    'SHADOW_CASTING_SETTING_OFF','SHADOW_CASTING_SETTING_ON','SHADOW_CASTING_SETTING_DOUBLE_SIDED',
    'EASE_IN','EASE_OUT','EASE_IN_OUT','TRANS_SINE','TRANS_QUAD','TRANS_CUBIC','TRANS_BACK','TRANS_ELASTIC','TRANS_LINEAR',
    'NOTIFICATION_APPLICATION_FOCUS_OUT','NOTIFICATION_WM_WINDOW_FOCUS_OUT','NOTIFICATION_APPLICATION_PAUSED',
    'NOTIFICATION_APPLICATION_FOCUS_IN','NOTIFICATION_WM_WINDOW_FOCUS_IN','NOTIFICATION_APPLICATION_RESUMED',
  ]);
  for (const c of classProps.keys()) builtins.add(c);
  for (const m of projTxt.matchAll(/^(\w+)="\*?res:\/\/([^"]+)"/gm)) builtins.add(m[1]);
  const kw = new Set(['if','elif','else','for','in','while','match','break','continue','pass','return','var','const','func','static','class','enum','signal','and','or','not','is','as','await','yield','true','false','null','self','super','PI','TAU','INF','NAN','void','when','breakpoint','extends','class_name']);
  const parseParams = (sig) => {
    const open = sig.indexOf('(');
    let depth = 0, close = -1;
    for (let i = open; i < sig.length; i++) {
      if (sig[i] === '(') depth++;
      else if (sig[i] === ')') { depth--; if (depth === 0) { close = i; break; } }
    }
    if (close <= open) return [];
    const res = [];
    let cur = '', d = 0;
    for (const ch of sig.slice(open + 1, close)) {
      if ('([{'.includes(ch)) d++; else if (')]}'.includes(ch)) d--;
      if (ch === ',' && d === 0) { res.push(cur); cur = ''; } else cur += ch;
    }
    if (cur.trim()) res.push(cur);
    return res.map((x) => { const mm = x.trim().match(/^(\w+)/); return mm ? mm[1] : null; }).filter(Boolean);
  };
  for (const [gf, info] of classMeta) {
    const members = new Set(classProps.get(info.key) || []);
    let curExt = info.ext;
    while (curExt && classProps.has(curExt)) {
      for (const p of classProps.get(curExt)) members.add(p);
      const pEntry = [...classMeta.values()].find((v) => v.key === curExt);
      curExt = pEntry ? pEntry.ext : null;
    }
    let inFunc = false, inInner = false, innerMembers = new Set(), locals = [], parenDepth = 0, collecting = false, sigBuf = '';
    for (let i = 0; i < info.lines.length; i++) {
      const raw = info.lines[i];
      const trimmed = raw.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const indent = raw.match(/^(\s*)/)[1].length;
      if (/^class\s+\w+/.test(raw)) { inInner = true; inFunc = false; innerMembers = new Set(); continue; }
      if (inInner && indent > 0) { const im = trimmed.match(/^(?:var|const)\s+(\w+)/); if (im) innerMembers.add(im[1]); }
      const fm = raw.match(/^(\t*|\s*)(?:static\s+)?func\s+(\w+)\s*\(/);
      if (fm && (indent === 0 || inInner)) {
        inFunc = true; locals = []; parenDepth = 0; collecting = true;
        sigBuf = raw.replace(/#.*$/, '');
        if (/:\s*$/.test(sigBuf)) { collecting = false; for (const p of parseParams(sigBuf)) locals.push({ name: p, indent: 0 }); }
        continue;
      }
      if (collecting) {
        sigBuf += ' ' + raw.replace(/#.*$/, '').trim();
        if (/:\s*$/.test(sigBuf)) { collecting = false; for (const p of parseParams(sigBuf)) locals.push({ name: p, indent: 0 }); }
        continue;
      }
      if (indent === 0 && !raw.startsWith(' ') && !raw.startsWith('\t') && !trimmed.startsWith('@')) { inFunc = false; inInner = false; continue; }
      if (!inFunc) continue;
      if (parenDepth === 0) locals = locals.filter((l) => l.indent <= indent);
      let code = raw.replace(/#.*$/, '').replace(/"([^"\\]|\\.)*"/g, '""').replace(/'([^'\\]|\\.)*'/g, "''");
      const vm = code.match(/^\s*var\s+(\w+)/); if (vm) locals.push({ name: vm[1], indent });
      const form = code.match(/^\s*for\s+(\w+)\s+in\b/); if (form) locals.push({ name: form[1], indent: indent + 1 });
      for (const lm of code.matchAll(/\bfunc\s*\(([^)]*)\)/g)) {
        if (lm[1].trim()) for (const p of lm[1].split(',')) { const pm = p.trim().match(/^(\w+)/); if (pm) locals.push({ name: pm[1], indent: indent + 1 }); }
      }
      const tokRe = /\b([A-Za-z_]\w*)\b/g;
      let tok;
      while ((tok = tokRe.exec(code)) !== null) {
        const id = tok[1];
        if (/^\d/.test(id) || kw.has(id) || builtins.has(id) || members.has(id) || (inInner && innerMembers.has(id)) || locals.some((l) => l.name === id)) continue;
        const before = code.slice(0, tok.index);
        const after = code.slice(tok.index + id.length);
        if (/\.\s*$/.test(before) || /^\s*:[^=]/.test(after) || /^\s*:$/.test(after) || /:\s*$/.test(before) || /->\s*$/.test(before)) continue;
        if (/\b(?:as|is|var|for|const|func)\s+$/.test(before) || before.endsWith('$')) continue;
        if (/\{[^}]*$/.test(before) && /^\s*=[^=]/.test(after)) continue;
        errors.push(`Undeclared identifier '${id}' in ${path.relative(ROOT, gf)}:${i + 1}`);
      }
      for (const ch of code) {
        if (ch === '(' || ch === '[' || ch === '{') parenDepth++;
        else if (ch === ')' || ch === ']' || ch === '}') parenDepth = Math.max(0, parenDepth - 1);
      }
    }
  }
}

// 4. Validate required export presets and CI workflow
const presetsPath = path.join(GODOT_DIR, 'export_presets.cfg');
if (!fs.existsSync(presetsPath)) {
  errors.push('Missing godot/export_presets.cfg');
} else {
  const presets = fs.readFileSync(presetsPath, 'utf8');
  for (const name of ['Web', 'Linux/Ubuntu', 'Windows Desktop']) {
    if (!presets.includes(`name="${name}"`)) {
      errors.push(`Missing export preset "${name}" in godot/export_presets.cfg`);
    }
  }
}

const ciPath = path.join(ROOT, '.github', 'workflows', 'build-godot.yml');
if (!fs.existsSync(ciPath)) {
  errors.push('Missing .github/workflows/build-godot.yml');
}

// 5. Verify server.ts exists
if (!fs.existsSync(path.join(ROOT, 'server.ts'))) {
  errors.push('Missing server.ts');
}

if (errors.length > 0) {
  console.error('Godot lint failed:');
  for (const err of errors) console.error(' -', err);
  process.exit(1);
}

console.log(`Godot lint OK (${files.length} files checked, 0 errors).`);
