import express from 'express';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DIST_DIR = path.resolve(__dirname, 'dist');
const PORT = Number(process.env.PORT || 3000);

const app = express();
app.use(express.json({ limit: '16kb' }));
app.post('/api/client-log', (req, res) => {
  const level = typeof req.body?.level === 'string' ? req.body.level.slice(0, 16) : 'log';
  const msg = typeof req.body?.msg === 'string' ? req.body.msg.slice(0, 2000) : '';
  const extra = typeof req.body?.extra === 'string' ? req.body.extra.slice(0, 600) : '';
  if (msg) console.error(`[CLIENT:${level}] ${msg}${extra ? ` | ${extra}` : ''}`);
  res.status(204).end();
});

const CONTENT_TYPES: Record<string, string> = {
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.bin': 'application/octet-stream',
  '.json': 'application/json; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
};

// Serve pre-compressed .br / .gz for small JS assets, clean binary chunks, and prevent stale HTML/manifest caching
app.use((req, res, next) => {
  if (req.path === '/' || req.path.endsWith('.html') || req.path.endsWith('manifest.json')) {
    res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate');
    res.setHeader('Pragma', 'no-cache');
    if (req.path.endsWith('manifest.json')) {
      res.setHeader('Content-Type', CONTENT_TYPES['.json']);
    }
    next();
    return;
  }

  const ext = path.extname(req.path);
  const mime = CONTENT_TYPES[ext];
  if (mime) {
    res.setHeader('Content-Type', mime);
    res.setHeader('Cache-Control', 'no-cache');
    if (ext === '.bin' || ext === '.wasm' || ext === '.pck') {
      res.setHeader('Accept-Ranges', 'bytes');
    }
    if (ext === '.js') {
      const rel = req.path.replace(/^\/+/, '');
      const safePath = path.resolve(DIST_DIR, rel);
      if (safePath.startsWith(DIST_DIR + path.sep)) {
        const accept = String(req.headers['accept-encoding'] || '');
        if (accept.includes('br') && fs.existsSync(`${safePath}.br`)) {
          res.setHeader('Content-Encoding', 'br');
          res.setHeader('Vary', 'Accept-Encoding');
          res.sendFile(`${safePath}.br`);
          return;
        }
        if (accept.includes('gzip') && fs.existsSync(`${safePath}.gz`)) {
          res.setHeader('Content-Encoding', 'gzip');
          res.setHeader('Vary', 'Accept-Encoding');
          res.sendFile(`${safePath}.gz`);
          return;
        }
      }
    }
  } else {
    res.setHeader('Cache-Control', 'no-cache');
  }
  next();
});

app.use(express.static(DIST_DIR, { index: 'index.html', etag: false, acceptRanges: true }));

app.get('/health', (_req, res) => {
  const ready = fs.existsSync(path.join(DIST_DIR, 'index.wasm')) && fs.existsSync(path.join(DIST_DIR, 'index.pck'));
  res.json({ ok: ready, engine: 'godot-4.3-wasm' });
});

app.use((req, res) => {
  const ext = path.extname(req.path);
  if (ext && ext !== '.html') {
    res.status(404).type('text/plain').send('Asset non trovato');
    return;
  }
  const indexPath = path.join(DIST_DIR, 'index.html');
  if (fs.existsSync(indexPath)) {
    res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate');
    res.setHeader('Pragma', 'no-cache');
    res.sendFile(indexPath);
    return;
  }
  res.status(503).setHeader('Retry-After', '2').send(
    '<!doctype html><html lang="it"><body style="margin:0;background:#0f0d0b;color:#f4e6cc;font-family:sans-serif;display:grid;place-items:center;height:100vh"><div>Esportazione Godot Web in corso... Ricarica tra un istante.</div></body></html>'
  );
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Nyx & Sol (Godot 4.3 WebAssembly) in ascolto su http://0.0.0.0:${PORT}`);
});
