// Visuels du compte Instagram de Prout Box, au style « affiche » de l'app (décembre 2026).
//   profil.png  1080 × 1080 : le coussin sur fond crème, cadré pour le rond d'Instagram
//   post-1.png  1080 × 1350 : l'affiche PR, coussin, UT et le bandeau noir (premier post, format 4:5)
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

// 2) premier post : l'affiche de l'accueil (mêmes cotes que le SVG de l'app : 390 × 640 à partir de y = 96)
const S = 1.56, AX = Math.round((1080 - 390 * S) / 2), AY = 118;
const post = `<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1350" viewBox="0 0 1080 1350">
  <rect width="1080" height="1350" fill="${CREAM}"/>
  <text x="70" y="86" ${LAB} font-size="30" letter-spacing="9" fill="${INK}">PROUT BOX</text>
  <text x="1010" y="86" ${LAB} font-size="30" letter-spacing="6" text-anchor="end" fill="${INK}">LE PARTY GAME</text>
  <g transform="translate(${AX} ${AY}) scale(${S}) translate(0 -96)">
    <text x="22" y="272" ${XB} font-size="222" fill="${INK}">PR</text>
    <g transform="translate(176 408)">${cushion}</g>
    <text x="368" y="724" ${XB} font-size="222" text-anchor="end" fill="${INK}">UT</text>
  </g>
  <rect y="1150" width="1080" height="200" fill="${INK}"/>
  <text x="70" y="1252" ${XB} font-size="92" fill="${OR}">QUI A PÉTÉ ?</text>
  <text x="70" y="1308" font-family="Helvetica Neue, Helvetica, Arial, sans-serif" font-size="32" fill="${CREAM}">Enregistre, fais-toi juger, devine le coupable.</text>
  <text x="1010" y="1252" ${LAB} font-size="26" letter-spacing="5" text-anchor="end" fill="${CREAM}">GRATUIT SUR IPHONE</text>
  <text x="1010" y="1308" ${LAB} font-size="26" letter-spacing="5" text-anchor="end" fill="${CREAM}">PROUTBOX.COM</text>
</svg>`;

await sharp(Buffer.from(profil)).png().toFile(path.join(dir, 'profil.png')); console.log('✓ profil.png 1080×1080');
await sharp(Buffer.from(post)).png().toFile(path.join(dir, 'post-1.png')); console.log('✓ post-1.png 1080×1350');
// aperçu du profil tel qu'Instagram le montre (rond)
const mask = Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="1080"><circle cx="540" cy="540" r="540" fill="#fff"/></svg>');
await sharp(Buffer.from(profil)).composite([{ input: mask, blend: 'dest-in' }]).png().toFile(path.join(dir, 'profil-apercu-rond.png')); console.log('✓ profil-apercu-rond.png');
