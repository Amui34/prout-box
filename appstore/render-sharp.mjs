// Habille les captures brutes (appstore/raw/<langue>/<nom>.png, 1320 × 2868) en posters App Store avec sharp
// (pas de navigateur nécessaire). Style « affiche » de la refonte (décembre 2026) : fond orange, gros titre en
// Futura Condensed ExtraBold (la police des titres de l'app sur iPhone), sous-titre fin, capture dans un cadre à l'encre.
// Usage : node appstore/render-sharp.mjs <langue>   → appstore/screenshots/<langue>/proutbox-<nom>.png
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const dir = path.dirname(fileURLToPath(import.meta.url));
const W = 1320, H = 2868;
// Titres par langue. Captures brutes : appstore/raw/<langue>/<nom>.png → posters : appstore/screenshots/<langue>/proutbox-<nom>.png
const TITLES = {
  fr: {
    '1-groupes':  { title: ['3 MINI-JEUX', 'ENTRE POTES'],   sub: 'Un groupe privé, un code à 6 lettres' },
    '2-jury':     { title: ['UN JURY', 'IMPITOYABLE'],      sub: 'Un score sur 10 000, une espèce, un verdict' },
    '3-missions': { title: ['39 MÉDAILLES', 'À DÉCROCHER'], sub: 'Des titres, des coussins et des prouts à débloquer' },
    '4-top':      { title: ['LE CLASSEMENT', 'MONDIAL'],    sub: 'Par pays, noté de 1 à 5 par tout le monde' },
    '5-defis':    { title: ['QUI A', 'PÉTÉ ?'],             sub: 'Écoute le prout, devine le coupable' },
    '6-boite':    { title: ['APPUIE,', 'ÇA PROUT !'],       sub: 'Et pour s’échauffer : le coussin péteur' },
    '7-musique':  { title: ['LA BOÎTE', 'À MUSIQUE'],       sub: 'Huit pads, un prout par pad : joue ta musique' }
  },
  en: {
    '1-groupes':  { title: ['3 MINI-GAMES', 'WITH FRIENDS'], sub: 'A private group with a 6-letter code' },
    '2-jury':     { title: ['A MERCILESS', 'JURY'],           sub: 'A score out of 10,000, a species, a verdict' },
    '3-missions': { title: ['39 MEDALS', 'TO EARN'],          sub: 'Titles, cushions and toots to unlock' },
    '4-top':      { title: ['THE WORLD', 'RANKING'],          sub: 'By country, rated from 1 to 5 by everyone' },
    '5-defis':    { title: ['WHO', 'TOOTED?'],               sub: 'Listen to the toot, guess the culprit' },
    '6-boite':    { title: ['PRESS IT,', 'IT TOOTS!'],        sub: 'And to warm up: the whoopee cushion' },
    '7-musique':  { title: ['THE MUSIC', 'BOX'],              sub: 'Eight pads, one toot each: play your tune' }
  },
  es: {
    '1-groupes':  { title: ['3 MINIJUEGOS', 'ENTRE AMIGOS'], sub: 'Un grupo privado con un código de 6 letras' },
    '2-jury':     { title: ['UN JURADO', 'IMPLACABLE'],       sub: 'Una puntuación sobre 10 000, una especie, un veredicto' },
    '3-missions': { title: ['39 MEDALLAS', 'POR GANAR'],      sub: 'Títulos, cojines y pedos por desbloquear' },
    '4-top':      { title: ['CLASIFICACIÓN', 'MUNDIAL'],      sub: 'Por país, puntuada del 1 al 5 por todos' },
    '5-defis':    { title: ['¿QUIÉN', 'HA SIDO?'],           sub: 'Escucha el pedo, adivina al culpable' },
    '6-boite':    { title: ['PÚLSALO', 'Y SUENA'],            sub: 'Y para calentar: el cojín de broma' },
    '7-musique':  { title: ['LA CAJA', 'DE MÚSICA'],          sub: 'Ocho pads, un pedo en cada uno: toca tu música' }
  }
};
// Usage : node appstore/render-sharp.mjs <langue> [langue des captures]   (ex. « es en » : titres espagnols sur captures anglaises)
const LANG = process.argv[2] || 'fr', RAWLANG = process.argv[3] || LANG, SHOTS = TITLES[LANG];
if (!SHOTS) { console.log('langue inconnue :', LANG, '(', Object.keys(TITLES).join(', '), ')'); process.exit(1); }
const names = Object.keys(SHOTS);
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/'/g, '’');

// Cadre : largeur 1040 → hauteur 2260 (ratio 1320/2868), coin 150, bordure 14
const FW = 1040, FH = Math.round(FW * H / W), R = 150, B = 14, FX = (W - FW) / 2, FY = H - FH + 60;

const ORANGE = '#FF4A1C', INK = '#161514', MX = 140; // couleurs de l'app, marge gauche du texte (celle du cadre)
function background(cfg) {
  const t1 = esc(cfg.title[0]), t2 = esc(cfg.title[1] || '');
  // Futura Condensed ExtraBold : environ 0,47 em par capitale. Deux lignes calées à gauche, sur la largeur du cadre.
  const FS = Math.min(215, Math.floor(FW / (Math.max(cfg.title[0].length, (cfg.title[1] || '').length) * .47)));
  const y1 = 128 + Math.round(FS * .82), y2 = y1 + Math.round(FS * .97), ys = y2 + 96;
  const SS = Math.min(54, Math.floor(FW / (cfg.sub.length * .5)));
  return Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}">
    <rect width="${W}" height="${H}" fill="${ORANGE}"/>
    <g font-family="Futura" font-stretch="condensed" font-weight="800" font-size="${FS}" fill="${INK}">
      <text x="${MX - 6}" y="${y1}">${t1}</text>
      <text x="${MX - 6}" y="${y2}">${t2}</text>
    </g>
    <text x="${MX}" y="${ys}" font-family="Helvetica Neue, Helvetica, Arial, sans-serif" font-weight="500" font-size="${SS}" fill="${INK}">${esc(cfg.sub)}</text>
    <rect x="${FX + 26}" y="${FY + 40}" width="${FW}" height="${FH}" rx="${R}" fill="${INK}" opacity=".22"/>
    <rect x="${FX - B}" y="${FY - B}" width="${FW + 2 * B}" height="${FH + 2 * B}" rx="${R + B}" fill="${INK}"/>
  </svg>`);
}
function mask() {
  return Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${FW}" height="${FH}"><rect width="${FW}" height="${FH}" rx="${R}" fill="#fff"/></svg>`);
}

fs.mkdirSync(path.join(dir, 'screenshots', LANG), { recursive: true });
for (const n of names) {
  const raw = path.join(dir, 'raw', RAWLANG, n + '.png');
  if (!SHOTS[n] || !fs.existsSync(raw)) { console.log('… pas de capture brute pour', n); continue; }
  const shot = await sharp(raw).resize(FW, FH).composite([{ input: await sharp(mask()).png().toBuffer(), blend: 'dest-in' }]).png().toBuffer();
  const out = path.join(dir, 'screenshots', LANG, `proutbox-${n}.png`);
  await sharp(background(SHOTS[n])).composite([{ input: shot, left: FX, top: FY }]).png().toFile(out);
  console.log('✓', path.basename(out), `${W}×${H}`);
}
