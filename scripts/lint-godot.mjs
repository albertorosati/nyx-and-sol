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
  // 3b. Catch Godot 4.3 runtime/parse errors: ternary untyped Array literal to Array[T] or := on untyped array literal subscript
  if (/Array\[[^\]]+\]\s*=.*\]\s+if\s+.*\s+else\s+\[/.test(txt)) {
    errors.push(`Typed Array ternary literal assignment in ${path.relative(ROOT, file)} (breaks in Godot 4.3)`);
  }
  if (/var\s+[a-zA-Z0-9_]+\s*:=\s*\[[^\]]+\]\s*\[/.test(txt)) {
    errors.push(`Untyped array literal subscript with ':=' in ${path.relative(ROOT, file)} (parse error in Godot 4.3)`);
  }
}

// 3c. Validate method calls on autoloads & static helper classes
const classFiles = {
  AudioEngine: path.join(GODOT_DIR, 'scripts', 'autoload', 'audio_engine.gd'),
  AudioSynth: path.join(GODOT_DIR, 'scripts', 'core', 'audio_synth.gd'),
  GameState: path.join(GODOT_DIR, 'scripts', 'autoload', 'game_state.gd'),
  NetworkCoop: path.join(GODOT_DIR, 'scripts', 'autoload', 'network_coop.gd'),
  PuzzleLogic: path.join(GODOT_DIR, 'scripts', 'core', 'puzzle_logic.gd'),
  MeshKit: path.join(GODOT_DIR, 'scripts', 'core', 'mesh_kit.gd'),
  SceneryKit: path.join(GODOT_DIR, 'scripts', 'core', 'scenery_kit.gd'),
  BotanyKit: path.join(GODOT_DIR, 'scripts', 'botany_kit.gd'),
  DailiesDirector: path.join(GODOT_DIR, 'scripts', 'dailies_director.gd'),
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
