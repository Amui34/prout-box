// Grille de lancement Instagram : neuf posts qui forment une seule image sur le profil (3 × 3).
// Une grande composition de 3240 × 4320 (le coussin géant de l'app au centre, qui déborde sur les posts voisins),
// découpée en neuf images de 1080 × 1440 (format 3:4, celui des vignettes du profil).
// Chaque case explique une chose de l'app avec ses vrais textes (espèces, réplique du jury, chiffres).
// Usage : node marketing/instagram/grille.mjs
//   → grille/publier-1.png … publier-9.png (dans l'ordre de publication : la case en bas à droite d'abord)
//   → apercu-grille.jpg (le profil tel qu'on le verra)
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const dir = path.dirname(fileURLToPath(import.meta.url));
const CREAM = '#EFEBE1', INK = '#161514', OR = '#FF4A1C', GREEN = '#9BDB5A';
const TW = 1080, TH = 1440, W = TW * 3, H = TH * 3, MX = 80;
const XB = `font-family="Futura" font-stretch="condensed" font-weight="800"`, LAB = `font-family="Futura" font-weight="500"`, TXT = `font-family="Helvetica Neue, Helvetica, Arial, sans-serif"`;
const esc = t => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/'/g, '’');
const fit = (t, max, w) => Math.min(max, Math.floor(w / ([...t].length * .52))); // Futura Condensed ExtraBold : 0,52 em par capitale au plus

// le coussin de l'app (www/index.html, #cush), centré sur 0,0, rayon 132 ; l'embout vise la jonction des cases 2, 3, 5 et 6
const cushion = `
  <circle cx="9" cy="13" r="134" fill="${INK}" opacity=".16"/>
  <g transform="rotate(-56)"><path d="M104 -14 L156 -18 L186 -38 Q200 -2 186 34 L156 16 L104 16Z" fill="#DB3A10"/><path d="M180 -24 Q188 -2 180 20" fill="none" stroke="${INK}" stroke-width="5" stroke-linecap="round"/></g>
  <circle r="132" fill="#DB3A10"/><circle r="113" fill="none" stroke="#B92D0A" stroke-width="3"/>
  <circle r="98" fill="${OR}"/>
  <g fill="none" stroke="#DB3A10" stroke-width="5.5" stroke-linecap="round"><path d="M17 5 L67 21"/><path d="M5 17 L14 52"/><path d="M-13 12 L-55 50"/><path d="M-17 -6 L-54 -20"/><path d="M-4 -18 L-15 -70"/><path d="M13 -13 L37 -37"/></g>
  <ellipse cx="-40" cy="-56" rx="30" ry="9" fill="#FF8A66" transform="rotate(-14 -40 -56)"/>`;
const mini = (x, y, a, b) => `<g transform="translate(${x} ${y})"><g transform="rotate(-56)"><path d="M50 -9 L84 -18 Q92 0 84 18 L50 9Z" fill="${a}"/></g><circle r="60" fill="${a}"/><circle r="43" fill="${b}"/></g>`;
const R = 800 / 132; // rayon du coussin géant : 800 px, il déborde de 260 px sur les cases de gauche et de droite, de 80 px en haut et en bas

// fonds : orange aux deux coins, vert au centre (le fond de l'app quand ça prout), encre et crème en damier
const BG = [OR, CREAM, INK, INK, GREEN, CREAM, CREAM, INK, OR];
const FG = BG.map(b => b === INK ? CREAM : INK);
const head = (i, x0 = MX) => `<text x="${x0}" y="92" ${LAB} font-size="30" letter-spacing="9" fill="${FG[i]}">PROUT BOX</text><text x="${TW - MX}" y="92" ${LAB} font-size="30" letter-spacing="6" text-anchor="end" fill="${FG[i]}">${i + 1} / 9</text>`;
const lines = (arr, x, y, w, max, fill, anchor = 'start', lh = .98) => { // gros titre sur plusieurs lignes, chaque ligne à la même taille
  const fs = Math.min(...arr.map(t => fit(t, max, w)));
  return { fs, bottom: y + Math.round(fs * lh) * (arr.length - 1), svg: arr.map((t, k) => `<text x="${x}" y="${y + Math.round(fs * lh) * k}" ${XB} font-size="${fs}" text-anchor="${anchor}" fill="${fill}">${esc(t)}</text>`).join('') };
};
const para = (arr, x, y, fill, size = 42, anchor = 'start') => arr.map((t, k) => `<text x="${x}" y="${y + Math.round(size * 1.3) * k}" ${TXT} font-size="${size}" text-anchor="${anchor}" fill="${fill}">${esc(t)}</text>`).join('');
const lab = (t, x, y, fill, anchor = 'start') => `<text x="${x}" y="${y}" ${LAB} font-size="30" letter-spacing="7" text-anchor="${anchor}" fill="${fill}">${esc(t)}</text>`;

const tiles = [];
// 1 · l'accroche
{ const t = lines(['APPUIE.', 'ÇA PROUT.'], MX - 6, 620, 930, 260, INK);
  tiles.push(head(0) + t.svg + para(['Le jeu de soirée où tout le monde', 'est suspect.'], MX, t.bottom + 110, INK, 46) + lab('LE PARTY GAME DES PROUTS', MX, 1350, INK)); }
// 2 · enregistrer (le coussin arrive par le bas)
{ const t = lines(['ENREGISTRE', 'LE TIEN.'], MX - 6, 520, 930, 220, INK);
  tiles.push(head(1) + `<circle cx="${MX + 62}" cy="250" r="62" fill="${OR}"/><circle cx="${MX + 62}" cy="250" r="24" fill="${INK}"/>` + t.svg + para(['Six secondes pour tout donner.'], MX, t.bottom + 100, INK, 46)); }
// 3 · le jury (l'embout du coussin arrive en bas à gauche)
{ tiles.push(head(2) + lab('UN JURY IMPITOYABLE TE NOTE', MX, 250, CREAM) +
    `<text x="${MX - 10}" y="560" ${XB} font-size="350" fill="${CREAM}">6587</text><text x="${MX - 4}" y="690" ${XB} font-size="104" fill="${OR}">SUR 10 000</text>` +
    para(['« Mon Dieu, les voisins ! »'], MX, 830, CREAM, 52) + lab('MAMIE JOSETTE · 8/10', MX, 896, CREAM)); }
// 4 · les espèces (le coussin déborde à droite : colonne de texte de 660 px)
{ const t = lines(['QUEL PROUT', 'ES-TU ?'], MX - 5, 320, 700, 170, CREAM), sp = ['LA MITRAILLETTE', 'LE SERPENT SOURNOIS', 'LE COUP DE CANON', 'LA SOURIS TIMIDE', 'LA MOBYLETTE'], fs = 60, y0 = t.bottom + 130;
  tiles.push(head(3) + t.svg + sp.map((s, k) => `<rect x="${MX}" y="${y0 + k * 112 - 76}" width="${k < 1 || k > 3 ? 640 : 560}" height="3" fill="${CREAM}" opacity=".5"/><text x="${MX}" y="${y0 + k * 112}" ${XB} font-size="${fs}" fill="${k % 2 ? CREAM : OR}">${esc(s)}</text>`).join('') +
    para(['Le Prout-o-mètre te le dit', 'dès que tu enregistres.'], MX, 1290, CREAM, 40)); }
// 5 · le coussin, seul
tiles.push('');
// 6 · qui a pété ? (le coussin déborde à gauche : texte calé à droite)
{ const X = TW - MX, t = lines(['QUI A', 'PÉTÉ ?'], X + 5, 420, 620, 230, INK, 'end', 1.13);
  tiles.push(`<text x="${X}" y="92" ${LAB} font-size="30" letter-spacing="6" text-anchor="end" fill="${INK}">6 / 9</text>` + lab('3 MINI-JEUX ENTRE POTES', X, 200, INK, 'end') + t.svg +
    para(['Écoute le prout,', 'devine le coupable.'], X, t.bottom + 100, INK, 46, 'end') +
    `<rect x="${X - 600}" y="1180" width="600" height="130" rx="65" fill="${INK}"/><text x="${X - 300}" y="1267" ${XB} font-size="62" text-anchor="middle" fill="${OR}">LÉA  ·  TOM  ·  JULIE</text>`); }
// 7 · le classement
{ const t = lines(['TOP PROUTS'], MX - 5, 330, 930, 190, INK), rows = [['1', 'TA MAMIE', 108], ['2', 'TON BOSS', 100], ['3', 'TOI', 92]]; let y = t.bottom + 60;
  const body = rows.map(([n, name, fs]) => { const yy = y + fs; y = yy + 58; return `<rect x="${MX}" y="${yy - fs - 6}" width="${TW - 2 * MX}" height="4" fill="${INK}"/><text x="${MX}" y="${yy + 26}" ${XB} font-size="${fs}" fill="${OR}">${n}</text><text x="${MX + fs * .75}" y="${yy + 26}" ${XB} font-size="${fs}" fill="${INK}">${name}</text>` +
    [0, 1, 2, 3, 4].map(d => `<circle cx="${TW - MX - 22 - d * 54}" cy="${yy - fs * .12}" r="18" fill="${d < Number(n) - 1 ? 'none' : INK}" stroke="${INK}" stroke-width="4"/>`).join(''); }).join('');
  tiles.push(head(6) + t.svg + body + para(['Un classement par pays et un classement', 'mondial. Tout le monde note de 1 à 5.'], MX, 1270, INK, 42)); }
// 8 · médailles et coussins (le coussin arrive par le haut)
{ const t = lines(['39 MÉDAILLES'], MX - 5, 560, 930, 180, CREAM);
  tiles.push(head(7) + t.svg + para(['Des titres, des coussins et des prouts', 'à débloquer.'], MX, t.bottom + 96, CREAM, 46) +
    mini(MX + 70, 1010, '#DB3A10', OR) + mini(MX + 250, 1010, '#8E6BE0', '#B79CFF') + mini(MX + 430, 1010, '#56A52A', '#7CCB4B') + mini(MX + 610, 1010, '#2A7FDB', '#4DA6FF') +
    lab('D’APPRENTI PÉTEUR À LÉGENDE DU SLIP', MX, 1350, CREAM)); }
// 9 · l'appel
{ const t = lines(['GRATUIT', 'SUR IPHONE'], MX - 6, 520, 930, 240, INK);
  tiles.push(head(8) + t.svg + para(['Sans compte. Sans pub.', 'En français, en anglais et en espagnol.'], MX, t.bottom + 110, INK, 46) +
    `<rect y="1180" width="${TW}" height="260" fill="${INK}"/><text x="${MX}" y="1296" ${XB} font-size="110" fill="${OR}">LIEN EN BIO</text><text x="${MX}" y="1372" ${LAB} font-size="34" letter-spacing="8" fill="${CREAM}">PROUTBOX.COM</text>`); }

const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
  ${BG.map((b, i) => `<rect x="${(i % 3) * TW}" y="${Math.floor(i / 3) * TH}" width="${TW}" height="${TH}" fill="${b}"/>`).join('')}
  <g transform="translate(${W / 2} ${H / 2}) scale(${R})">${cushion}</g>
  ${tiles.map((t, i) => `<g transform="translate(${(i % 3) * TW} ${Math.floor(i / 3) * TH})">${t}</g>`).join('\n')}
</svg>`;

const full = await sharp(Buffer.from(svg), { limitInputPixels: false }).png().toBuffer();
const out = path.join(dir, 'grille'); fs.mkdirSync(out, { recursive: true });
for (let i = 0; i < 9; i++) { // la case 9 (en bas à droite) se publie en premier, la case 1 en dernier
  const f = `publier-${9 - i}.png`;
  await sharp(full).extract({ left: (i % 3) * TW, top: Math.floor(i / 3) * TH, width: TW, height: TH }).png().toFile(path.join(out, f));
  console.log('✓', f, '= case', i + 1);
}
// aperçu : le profil Instagram (vignettes 3:4, filets blancs entre les posts)
const S = 360, G = 4, PW = S * 3 + G * 2, PH = S * 4 / 3 * 3 + G * 2, cells = [];
for (let i = 0; i < 9; i++) cells.push({ input: await sharp(full).extract({ left: (i % 3) * TW, top: Math.floor(i / 3) * TH, width: TW, height: TH }).resize(S, S * 4 / 3).toBuffer(), left: (i % 3) * (S + G), top: Math.floor(i / 3) * (S * 4 / 3 + G) });
await sharp({ create: { width: PW, height: PH, channels: 3, background: '#ffffff' } }).composite(cells).jpeg({ quality: 88 }).toFile(path.join(dir, 'apercu-grille.jpg'));
console.log('✓ apercu-grille.jpg');
