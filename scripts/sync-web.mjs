// Copie l'app web (www/) dans docs/app/, servi par GitHub Pages sur https://proutbox.com/app/ : la version
// « navigateur » de Prout Box, pour les potes sur Android (même base, mêmes groupes, mêmes classements).
// À relancer après chaque modification de www/ (comme `npm run sync:ios` pour l'iPhone) : npm run sync:web
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const src = path.join(root, 'www'), dst = path.join(root, 'docs', 'app');
fs.rmSync(dst, { recursive: true, force: true });
fs.cpSync(src, dst, { recursive: true, filter: f => !/\.DS_Store$/.test(f) });
const n = fs.readdirSync(dst, { recursive: true }).filter(f => fs.statSync(path.join(dst, f)).isFile()).length;
console.log('✓ www/ → docs/app/ (' + n + ' fichiers) : https://proutbox.com/app/ après le prochain push');
