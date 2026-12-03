// Visuels du compte Instagram de Prout Box, au style « affiche » de l'app (décembre 2026).
//   profil.png  1080 × 1080 : le coussin sur fond crème, cadré pour le rond d'Instagram
//   post-1.png  1080 × 1350 : l'affiche PR, coussin, UT (fond crème)
//   post-2.png  « Quel prout es-tu ? » : six espèces de l'app (fond orange)
//   post-3.png  « Le jury a parlé » : trois répliques du jury de l'app (fond vert)
// Usage : node marketing/instagram/render.mjs   (sharp ; la police Futura est celle du Mac)
import sharp from 'sharp';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const dir = path.dirname(fileURLToPath(import.meta.url));
const CREAM = '#EFEBE1', INK = '#161514', OR = '#FF4A1C';
// le coussin de l'app (www/index.html, #cush), centré sur 0,0, rayon 132
const cushion = `
  <circle cx="9" cy="13" r="134" fill="${INK}" opacity=".16"/>
  <g transform="rotate(-34)"><path d="M104 -14 L156 -18 L186 -38 Q200 -2 186 34 L156 16 L104 16Z" fill="#DB3A10"/><path d="M180 -24 Q188 -2 180 20" fill="none" stroke="${INK}" stroke-width="5" stroke-linecap="round"/></g>
  <circle r="132" fill="#DB3A10"/><circle r="113" fill="none" stroke="#B92D0A" stroke-width="3"/>
  <circle r="98" fill="${OR}"/>
  <g fill="none" stroke="#DB3A10" stroke-width="5.5" stroke-linecap="round"><path d="M17 5 L67 21"/><path d="M5 17 L14 52"/><path d="M-13 12 L-55 50"/><path d="M-17 -6 L-54 -20"/><path d="M-4 -18 L-15 -70"/><path d="M13 -13 L37 -37"/></g>
  <ellipse cx="-40" cy="-56" rx="30" ry="9" fill="#FF8A66" transform="rotate(-14 -40 -56)"/>`;
const XB = `font-family="Futura" font-stretch="condensed" font-weight="800"`, LAB = `font-family="Futura" font-weight="500"`;

// 1) photo de profil : tout le coussin (embout compris) tient dans le rond inscrit
const profil = `<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1080" viewBox="0 0 1080 1080">
  <rect width="1080" height="1080" fill="${CREAM}"/>
  <g transform="translate(510 572) scale(2.45)">${cushion}</g>
</svg>`;

// 2) les trois premiers posts (1080 × 1350). Même gabarit : en-tête, contenu, bandeau noir avec une phrase qui claque.
const GREEN = '#9BDB5A', W = 1080, H = 1350, MX = 70, TW = W - 2 * MX;
const esc = t => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/'/g, '’');
const fit = (t, max, w = TW) => Math.min(max, Math.floor(w / ([...t].length * .52))); // Futura Condensed ExtraBold : jusqu'à 0,52 em par capitale (Q, O, U sont larges)
const frame = (bg, body, punch, sub) => `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
  <rect width="${W}" height="${H}" fill="${bg}"/>
  <text x="${MX}" y="86" ${LAB} font-size="30" letter-spacing="9" fill="${INK}">PROUT BOX</text>
  <text x="${W - MX}" y="86" ${LAB} font-size="30" letter-spacing="6" text-anchor="end" fill="${INK}">GRATUIT SUR IPHONE</text>
  ${body}
  <rect y="1150" width="${W}" height="200" fill="${INK}"/>
  <text x="${MX}" y="1240" ${XB} font-size="${fit(punch, 92)}" fill="${OR}">${esc(punch)}</text>
  <text x="${MX}" y="1310" font-family="Helvetica Neue, Helvetica, Arial, sans-serif" font-size="32" fill="${CREAM}">${esc(sub)}</text>
</svg>`;
const big = (l1, l2) => { const fs = Math.min(190, fit(l1, 190), fit(l2, 190)), y1 = 118 + Math.round(fs * .82), y2 = y1 + Math.round(fs * .97);
  return { svg: `<g ${XB} font-size="${fs}" fill="${INK}"><text x="${MX - 5}" y="${y1}">${esc(l1)}</text><text x="${MX - 5}" y="${y2}">${esc(l2)}</text></g>`, bottom: y2 }; };

// post 1 : l'affiche de l'accueil (mêmes cotes que le SVG de l'app : 390 × 640 à partir de y = 96)
const S = 1.56, AX = Math.round((W - 390 * S) / 2), AY = 118;
const post1 = frame(CREAM, `<g transform="translate(${AX} ${AY}) scale(${S}) translate(0 -96)">
    <text x="22" y="272" ${XB} font-size="222" fill="${INK}">PR</text>
    <g transform="translate(176 408)">${cushion}</g>
    <text x="368" y="724" ${XB} font-size="222" text-anchor="end" fill="${INK}">UT</text>
  </g>`, 'APPUIE. ÇA PROUT.', 'Le jeu de soirée où tout le monde est suspect.');

// post 2 : les espèces de l'app (species() dans www/index.html), avec une petite fiche signalétique
const SPECIES = [['LA MITRAILLETTE', 'Rapide. Nombreux. Sans pitié.'], ['LA TROMPETTE DE JÉRICHO', 'Les murs s’en souviennent.'], ['LE PNEU QUI SE DÉGONFLE', 'Long. Triste. Interminable.'],
  ['LA SOURIS TIMIDE', 'Personne n’a rien entendu. Sauf toi.'], ['LE SERPENT SOURNOIS', 'Silencieux. Tu connais la suite.'], ['LE COUP DE CANON', 'Les voisins ont appelé.']];
const t2 = big('QUEL PROUT', 'ES-TU ?'), R0 = t2.bottom + 44, RH = Math.floor((1128 - R0) / SPECIES.length);
const post2 = frame(OR, t2.svg + SPECIES.map((sp, i) => { const y = R0 + i * RH; return `
  <rect x="${MX}" y="${y}" width="${TW}" height="3" fill="${INK}"/>
  <text x="${MX}" y="${y + 72}" ${XB} font-size="76" fill="${CREAM}">${i + 1}</text>
  <text x="${MX + 96}" y="${y + 52}" ${XB} font-size="52" fill="${INK}">${esc(sp[0])}</text>
  <text x="${MX + 97}" y="${y + 88}" font-family="Helvetica Neue, Helvetica, Arial, sans-serif" font-size="27" fill="${INK}">${esc(sp[1])}</text>`; }).join(''),
  'TAGUE LE COUPABLE.', 'On sait tous lequel de tes potes est le numéro 5.');

// post 3 : le jury, avec de vraies répliques de l'app (JURY dans www/index.html)
const VERDICTS = [['« J’AI LÂCHÉ MON TRICOT. »', 'MAMIE JOSETTE · 8/10'], ['« RAFALE DIGNE D’UNE MOBYLETTE. »', 'PR. VON PFFT · 7/10'], ['« IBIZA VIENT D’APPELER. »', 'DJ FLATULE · 10/10']];
const t3 = big('LE JURY', 'A PARLÉ'), V0 = t3.bottom + 50, VH = Math.floor((1128 - V0) / VERDICTS.length);
const post3 = frame(GREEN, t3.svg + VERDICTS.map((v, i) => { const y = V0 + i * VH; return `
  <rect x="${MX}" y="${y}" width="${TW}" height="3" fill="${INK}"/>
  <text x="${MX}" y="${y + 92}" ${XB} font-size="${fit(v[0], 72)}" fill="${INK}">${v[0]}</text>
  <text x="${MX}" y="${y + 142}" ${LAB} font-size="26" letter-spacing="6" fill="${INK}">${v[1]}</text>`; }).join(''),
  'ET TOI, TU VAUX COMBIEN ?', 'Enregistre ton prout. Le jury n’attend que ça.');

await sharp(Buffer.from(profil)).png().toFile(path.join(dir, 'profil.png')); console.log('✓ profil.png 1080×1080');
for (const [n, svg] of [['post-1', post1], ['post-2', post2], ['post-3', post3]]) { await sharp(Buffer.from(svg)).png().toFile(path.join(dir, n + '.png')); console.log('✓ ' + n + '.png 1080×1350'); }
// aperçu du profil tel qu'Instagram le montre (rond)
const mask = Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1080"><circle cx="540" cy="540" r="540" fill="#fff"/></svg>');
await sharp(Buffer.from(profil)).composite([{ input: mask, blend: 'dest-in' }]).png().toFile(path.join(dir, 'profil-apercu-rond.png')); console.log('✓ profil-apercu-rond.png');
