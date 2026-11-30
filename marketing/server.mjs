// Petit serveur du « studio vidéo » : sert l'app (www/), la page marketing/studio.html et reçoit les images
// (POST /frame) et la bande-son (POST /audio) calculées dans le navigateur, écrites dans marketing/videos/raw/<nom>/.
// L'assemblage en MP4 se fait ensuite avec marketing/assemble.swift.
// Lancé par .claude/launch.json (configuration « studio », port 4821). Rien ne sort de la machine.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url)), root = path.resolve(here, '..');
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.png': 'image/png', '.woff2': 'font/woff2', '.json': 'application/json', '.svg': 'image/svg+xml' };
http.createServer((req, res) => {
  const u = new URL(req.url, 'http://localhost');
  if (req.method === 'POST' && (u.pathname === '/frame' || u.pathname === '/audio' || u.pathname === '/reset')) {
    const name = (u.searchParams.get('name') || 'video').replace(/[^a-z0-9-]/gi, ''), dir = path.join(here, 'videos', 'raw', name), chunks = [];
    req.on('data', c => chunks.push(c)); req.on('end', () => {
      if (u.pathname === '/reset') fs.rmSync(dir, { recursive: true, force: true });
      fs.mkdirSync(dir, { recursive: true });
      if (u.pathname === '/frame') fs.writeFileSync(path.join(dir, 'f-' + String(+u.searchParams.get('i')).padStart(5, '0') + '.jpg'), Buffer.concat(chunks));
      if (u.pathname === '/audio') fs.writeFileSync(path.join(dir, 'audio.wav'), Buffer.concat(chunks));
      res.writeHead(200, { 'Content-Type': 'application/json' }); res.end('{"ok":true}');
    }); return;
  }
  let f = u.pathname === '/' || u.pathname === '/studio.html' ? path.join(here, 'studio.html') : u.pathname === '/icon.png' ? path.join(root, 'assets', 'icon.png') : path.join(root, 'www', path.normalize(u.pathname));
  if (!f.startsWith(root) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); res.end('introuvable'); return; }
  res.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store' }); fs.createReadStream(f).pipe(res);
}).listen(4821, '127.0.0.1', () => console.log('studio : http://localhost:4821/'));
