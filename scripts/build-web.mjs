import { execFileSync, execSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import zlib from 'node:zlib';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const GODOT_DIR = path.join(ROOT, 'godot');
const DIST_DIR = path.join(ROOT, 'dist');

const GODOT_VERSION = '4.3-stable';
const GODOT_TPL_DIR = path.join(os.homedir(), '.local', 'share', 'godot', 'export_templates', '4.3.stable');
const TOOLCHAIN_DIR = '/tmp/godot-toolchain';
const GODOT_BIN = path.join(TOOLCHAIN_DIR, 'godot');

function latestMtime(dir) {
  let max = 0;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === '.godot') continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      max = Math.max(max, latestMtime(full));
    } else {
      max = Math.max(max, fs.statSync(full).mtimeMs);
    }
  }
  return max;
}

const CHUNK_SIZE = Math.floor(1.5 * 1024 * 1024); // 1.5 MB chunks (safe under any proxy/Cloud Run limit)

function isDistFresh() {
  const required = ['index.html', 'index.js', 'index.pck', 'wasm-chunks/manifest.json'];
  for (const file of required) {
    if (!fs.existsSync(path.join(DIST_DIR, file))) return false;
  }
  const html = fs.readFileSync(path.join(DIST_DIR, 'index.html'), 'utf8');
  if (html.includes('/*__WASM_MANIFEST__*/')) return false;
  const js = fs.readFileSync(path.join(DIST_DIR, 'index.js'), 'utf8');
  if (!js.includes('__loadChunkedWasm')) return false;
  const pckTime = fs.statSync(path.join(DIST_DIR, 'index.pck')).mtimeMs;
  return pckTime >= latestMtime(GODOT_DIR);
}

function precompressWebAssets() {
  const wasmPath = path.join(DIST_DIR, 'index.wasm');
  const wasmRaw = fs.readFileSync(wasmPath);
  const wasmGz = zlib.gzipSync(wasmRaw, { level: 6 });

  const chunksDir = path.join(DIST_DIR, 'wasm-chunks');
  fs.rmSync(chunksDir, { recursive: true, force: true });
  fs.mkdirSync(chunksDir, { recursive: true });

  const version = String(Date.now());
  const parts = [];
  for (let offset = 0, idx = 0; offset < wasmGz.length; offset += CHUNK_SIZE, idx++) {
    const slice = wasmGz.subarray(offset, Math.min(offset + CHUNK_SIZE, wasmGz.length));
    const name = `part-${idx}.bin`;
    fs.writeFileSync(path.join(chunksDir, name), slice);
    parts.push({ file: `wasm-chunks/${name}`, size: slice.length });
  }

  const manifestObj = { version, parts, gzipSize: wasmGz.length, rawSize: wasmRaw.length };
  fs.writeFileSync(path.join(chunksDir, 'manifest.json'), JSON.stringify(manifestObj, null, 2));

  // Patch Godot's loadFetch directly inside dist/index.js so it never depends on overriding window.fetch
  const jsPath = path.join(DIST_DIR, 'index.js');
  let js = fs.readFileSync(jsPath, 'utf8');
  const needle = 'return fetch(file).then(function (response) {';
  if (!js.includes(needle)) {
    throw new Error('Impossibile applicare la patch chunked WASM a dist/index.js: pattern loadFetch non trovato');
  }
  js = js.replace(
    needle,
    'return ((typeof file === "string" && file.endsWith(".wasm") && typeof window.__loadChunkedWasm === "function") ? window.__loadChunkedWasm() : fetch(file)).then(function (response) {'
  );
  fs.writeFileSync(jsPath, js, 'utf8');

  // Inline manifest directly into dist/index.html and cache-bust index.js
  const htmlPath = path.join(DIST_DIR, 'index.html');
  let html = fs.readFileSync(htmlPath, 'utf8');
  html = html.replace('/*__WASM_MANIFEST__*/null', JSON.stringify(manifestObj));
  html = html.replace('<script src="index.js"></script>', `<script src="index.js?v=${version}"></script>`);
  fs.writeFileSync(htmlPath, html, 'utf8');

  console.log(
    `  ✓ dist/index.wasm (${(wasmRaw.length / 1048576).toFixed(2)} MB) -> ${parts.length} gzip chunks (${(wasmGz.length / 1048576).toFixed(2)} MB total) + patched dist/index.js`
  );

  for (const file of ['index.wasm', 'index.pck', 'index.js']) {
    const full = path.join(DIST_DIR, file);
    if (!fs.existsSync(full)) continue;
    const raw = fs.readFileSync(full);
    const gz = zlib.gzipSync(raw, { level: 6 });
    fs.writeFileSync(`${full}.gz`, gz);
    const br = zlib.brotliCompressSync(raw, {
      params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 5 },
    });
    fs.writeFileSync(`${full}.br`, br);
  }
}

function ensureGodotToolchain() {
  fs.mkdirSync(TOOLCHAIN_DIR, { recursive: true });
  fs.mkdirSync(GODOT_TPL_DIR, { recursive: true });

  if (!fs.existsSync(GODOT_BIN)) {
    console.log(`[godot] Scarico Godot ${GODOT_VERSION} Linux headless...`);
    const zipPath = path.join(TOOLCHAIN_DIR, 'godot.zip');
    execSync(
      `curl -fSL "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" -o "${zipPath}"`,
      { stdio: 'inherit' }
    );
    execSync(`unzip -q -o "${zipPath}" -d "${TOOLCHAIN_DIR}"`, { stdio: 'inherit' });
    fs.renameSync(path.join(TOOLCHAIN_DIR, `Godot_v${GODOT_VERSION}_linux.x86_64`), GODOT_BIN);
    fs.chmodSync(GODOT_BIN, 0o755);
    fs.rmSync(zipPath, { force: true });
  }

  const webReleaseTpl = path.join(GODOT_TPL_DIR, 'web_nothreads_release.zip');
  if (!fs.existsSync(webReleaseTpl)) {
    console.log(`[godot] Scarico template ufficiali Web (single-thread) ${GODOT_VERSION}...`);
    const tpzPath = path.join(TOOLCHAIN_DIR, 'templates.tpz');
    execSync(
      `curl -fSL "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz" -o "${tpzPath}"`,
      { stdio: 'inherit' }
    );
    execSync(
      `unzip -q -o -j "${tpzPath}" "templates/web_nothreads_release.zip" "templates/web_nothreads_debug.zip" "templates/version.txt" -d "${GODOT_TPL_DIR}"`,
      { stdio: 'inherit' }
    );
    fs.rmSync(tpzPath, { force: true });
  }
}

const force = process.argv.includes('--force');
if (!force && isDistFresh()) {
  console.log('[godot] Export WebAssembly già aggiornato in dist/.');
  process.exit(0);
}

ensureGodotToolchain();
fs.rmSync(DIST_DIR, { recursive: true, force: true });
fs.mkdirSync(DIST_DIR, { recursive: true });

console.log('[godot] Importazione risorse Godot...');
try {
  execFileSync(GODOT_BIN, ['--headless', '--path', GODOT_DIR, '--import', '--quit'], {
    stdio: 'inherit',
  });
} catch {
  // Godot 4.3 --import can exit cleanly or return non-zero on first headless cache warm; continue to export
}

console.log('[godot] Esportazione release WebAssembly (single-thread WebGL2)...');
execFileSync(
  GODOT_BIN,
  ['--headless', '--path', GODOT_DIR, '--export-release', 'Web', path.join(DIST_DIR, 'index.html')],
  { stdio: 'inherit' }
);

for (const file of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  const full = path.join(DIST_DIR, file);
  if (!fs.existsSync(full)) {
    throw new Error(`Export Web incompleto: manca ${file}`);
  }
}

precompressWebAssets();
console.log('[godot] Export WebAssembly completato con successo!');
