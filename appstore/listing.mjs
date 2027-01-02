// Fiche App Store de Prout Box, par langue. Source unique, poussée par `node scripts/asc/asc_listing.mjs <version>`.
// Règles Apple : pas d'emoji ; nom 30 car. max ; sous-titre 30 ; promo 170 ; mots-clés 100 (séparés par des virgules,
// sans répéter les mots du nom ni du sous-titre) ; description 4000.
// Positionnement depuis la 1.3 (après le refus 4.3(b) de la 1.2, levé en appel) : un party game entre amis,
// le jury et le classement d'abord, la boîte à bruits en dernier.
// 1.4 (décembre 2026) : refonte « affiche » de Lucas : plus de canette ni d'arcade, un coussin péteur à écraser ;
// le verdict n'affiche plus que la réplique du juge le plus généreux, et plus les statistiques (Richter, pigeons).
// 1.4.1 (10/12/2026) : accueil avec un bouton « Menu », nom du prout à écrire, cinq corrections d'utilisation.
// 1.5 (19/12/2026) : la boîte à musique. 1.5.1 (30/12/2026) : couper un prout, invitation par message, « Noter Prout Box ».
// 1.5.2 (31/12/2026) : mini-jeux refaits (on touche un jeu puis le groupe), prout du jour sans thème, imitateur entre potes,
// boîte à musique à enregistrer et à envoyer.

const fr = {
  name: 'Prout Box : le party game',
  subtitle: 'Qui a pété ? Jury, défis, amis',
  promo: 'Le party game des prouts : enregistre, fais-toi noter par un jury impitoyable, devine qui a pété dans ton groupe d’amis et grimpe au classement mondial.',
  keywords: 'jeu entre amis,soirée,pet,blague,humour,rigolo,coussin péteur,classement,groupe,médailles,farce',
  description: `Prout Box est un party game entre amis : chacun enregistre son prout, un jury impitoyable le note, et le groupe doit deviner qui a pété.

QUI A PÉTÉ ?
Crée un groupe, partage son code à 6 lettres et retrouve tes amis dans une galerie privée. Écrase le coussin pour écouter un prout, puis désigne le coupable : une seule tentative par prout, un point de flair si tu as raison. Le classement des renifleurs désigne le meilleur nez de la bande.

LE JURY
Chaque enregistrement passe devant trois juges : Mamie Josette (la puissance), le Professeur Von Pfft (la durée et les rafales) et DJ Flatule (le groove). Le Prout-o-mètre calcule un score sur 10 000, identifie l'espèce (la Mitraillette, la Trompette de Jéricho, le Pneu qui se dégonfle…), et le plus généreux des trois juges rend son verdict.

LES DÉFIS
Le prout du jour : lâche ton meilleur prout, tes potes essaient de faire mieux et le groupe note. L'imitateur : imite le prout d'un pote, le Prout-o-mètre mesure la ressemblance en pourcentage. Chaque jour, deux défis en solo : le prout mystère (devine de quel pays il vient) et le duel du jour (vote pour le meilleur des deux), puis compare ta réponse à celles des autres joueurs. Et des missions à accomplir au fil des jours.

MISSIONS, MÉDAILLES ET TITRES
27 médailles à décrocher (Prout d'or, Marathonien, Fin nez, Chef de bande…), 12 médailles mystères à deviner grâce à un indice, et des titres qui montent avec tes exploits, d'Apprenti péteur à Légende du slip. Chaque nouveau titre débloque une couleur de coussin et un prout bonus. Les 1000 premiers joueurs reçoivent la médaille Pionnier.

LE CLASSEMENT MONDIAL
Choisis ton nom et publie ton prout dans le classement de ton pays ou du monde entier : tout le monde l'écoute et le note de 1 à 5. Ton prout apparaît tout de suite dans le classement. L'app refuse de publier ce qui ressemble clairement à une voix, un contrôle automatique réécoute ensuite chaque enregistrement et retire les voix, chaque prout peut être signalé en un geste, et tu peux retirer le tien quand tu veux.

LE COUSSIN
Et pour s'échauffer : appuie sur le coussin péteur et tiens, ou retourne ton téléphone. Ça prout tant que tu appuies. Six prouts classiques synthétisés en direct.

En français, en anglais et en espagnol. Aucun compte, aucune pub, 100 % gratuit. Bon prout !`,
  whatsNew: `• Nouveau : les défis du jour. Le prout mystère (devine de quel pays il vient) et le duel du jour (vote pour le meilleur des deux). Un essai par jour, et tu vois ce que les autres ont répondu.
• Les mini-jeux sont plus simples : touche un jeu, choisis ton groupe, c'est parti. Tes groupes sont tout en haut.
• Le prout du jour : plus de thème. Tu lâches ton meilleur prout, tes potes essaient de faire mieux, et le groupe note.
• L'imitateur change : tu imites le prout d'un pote, plus un modèle. Lance un défi, et que le meilleur imitateur gagne.
• Boîte à musique : enregistre ce que tu joues, réécoute, garde ta musique et envoie-la en vidéo.
• Après un prout envoyé dans un groupe, tu peux aussi le publier dans le classement mondial.`
};

const en = {
  name: 'Prout Box: Party Game',
  subtitle: 'Who tooted? Jury, dares, pals',
  promo: 'The party game of toots: record yours, face a merciless jury, guess who tooted in your group of friends and climb the world ranking.',
  keywords: 'friends,funny,prank,fart,whoopee cushion,joke,guess who,ranking,group,medals,sounds,laugh,humor',
  description: `Prout Box is a party game for friends: everyone records a toot, a merciless jury scores it, and the group has to guess who did it. ("Prout" is the French kid word for a fart. Now you know.)

WHO TOOTED?
Create a group, share its 6-letter code and meet your friends in a private gallery. Squash the cushion to listen to a toot, then name the culprit: one try per toot, one point for your nose if you are right. The sniffers' ranking crowns the sharpest nose in the gang.

THE JURY
Every recording faces three judges: Granny Josette (power), Professor Von Pfft (duration and bursts) and DJ Flatule (groove). The Toot-o-meter computes a score out of 10,000, names the species (the Machine Gun, the Trumpet of Jericho, the Leaky Tire…), and the most generous of the three judges delivers the verdict.

THE DARES
The toot of the day: drop your best toot, your friends try to beat it, and the group rates. The copycat: imitate a friend's toot and the Toot-o-meter measures how close you get, in percent. Every day, two solo challenges: the mystery toot (guess which country it comes from) and the duel of the day (vote for the better of two), then compare your answer with everyone else's. Plus missions to complete day after day.

MISSIONS, MEDALS AND TITLES
27 medals to earn (Golden Toot, Marathon Runner, Sharp Nose, Gang Leader…), 12 secret medals to work out from a single clue, and titles that rise with your feats, from Toot Trainee to Legend of the Underpants. Every new title unlocks a cushion colour and a bonus toot. The first 1000 players receive the Pioneer medal.

THE WORLD RANKING
Pick your name and publish your toot in your country's ranking or the world's: everyone can listen and rate it from 1 to 5. Your toot appears in the ranking right away. The app refuses to publish anything that clearly sounds like a voice, an automated check then listens to every recording again and removes voices, every entry has a Report button, and you can remove yours whenever you like.

THE CUSHION
And to warm up: press the whoopee cushion and hold, or flip your phone. It toots for as long as you press. Six classic toots synthesized live.

In English, French and Spanish. No account, no ads, 100% free. Happy tooting!`,
  whatsNew: `• New: daily challenges. The mystery toot (guess which country it comes from) and the duel of the day (vote for the better of two). One try a day, then see what everyone else answered.
• Mini-games are simpler: tap a game, pick your group, play. Your groups are at the top.
• Toot of the day: no more theme. Drop your best toot, your friends try to beat it, and the group rates.
• The copycat has changed: you imitate a friend's toot, not a preset. Send a challenge, and may the best copycat win.
• Music box: record what you play, listen again, keep your tune and send it as a video.
• After a toot sent to a group, you can also publish it to the world ranking.`
};

const es = {
  name: 'Prout Box: juego de fiesta',
  subtitle: '¿Quién ha sido? Jurado y retos',
  promo: 'El juego de fiesta de los pedos: graba el tuyo, enfréntate a un jurado implacable, adivina quién ha sido en tu grupo de amigos y sube en la clasificación mundial.',
  keywords: 'amigos,gracioso,broma,pedo,cojín,chiste,adivina,clasificación,grupo,medallas,sonidos,humor,risa',
  description: `Prout Box es un juego de fiesta para amigos: cada uno graba su pedo, un jurado implacable lo puntúa y el grupo tiene que adivinar quién ha sido. («Prout» es como los niños franceses llaman a un pedo. Ya lo sabes.)

¿QUIÉN HA SIDO?
Crea un grupo, comparte su código de 6 letras y reúnete con tus amigos en una galería privada. Aplasta el cojín para escuchar un pedo y señala al culpable: un solo intento por pedo y un punto de olfato si aciertas. La clasificación de sabuesos corona a la mejor nariz de la pandilla.

EL JURADO
Cada grabación pasa ante tres jueces: la Abuela Josefina (la potencia), el Profesor Von Pfft (la duración y las ráfagas) y DJ Flatule (el ritmo). El Pedómetro calcula una puntuación sobre 10 000, identifica la especie (la Metralleta, la Trompeta de Jericó, la Rueda que se desinfla…), y el más generoso de los tres jueces da su veredicto.

LOS RETOS
El pedo del día: suelta tu mejor pedo, tus colegas intentan superarlo y el grupo puntúa. El imitador: imita el pedo de un colega y el Pedómetro mide el parecido en porcentaje. Cada día, dos retos en solitario: el pedo misterioso (adivina de qué país viene) y el duelo del día (vota por el mejor de los dos), y luego compara tu respuesta con la de los demás jugadores. Y misiones que cumplir día tras día.

MISIONES, MEDALLAS Y TÍTULOS
27 medallas por conseguir, 12 medallas secretas que descubrir con una sola pista y títulos que suben con tus hazañas. Cada título nuevo desbloquea un color de cojín y un pedo extra. Los primeros 1000 jugadores reciben la medalla Pionero.

LA CLASIFICACIÓN MUNDIAL
Elige tu nombre y publica tu pedo en la clasificación de tu país o del mundo entero: todos pueden escucharlo y puntuarlo del 1 al 5. Tu pedo aparece enseguida en la clasificación. La app se niega a publicar lo que suena claramente a una voz, un control automático vuelve a escuchar después cada grabación y retira las voces, cada pedo tiene su botón Reportar y puedes retirar el tuyo cuando quieras.

EL COJÍN
Y para calentar: pulsa el cojín de broma y mantén, o dale la vuelta al teléfono. Suena mientras pulsas. Seis pedos clásicos sintetizados en directo.

En español, inglés y francés. Sin cuenta, sin publicidad, 100 % gratis. ¡Buen provecho!`,
  whatsNew: `• Nuevo: los retos del día. El pedo misterioso (adivina de qué país viene) y el duelo del día (vota por el mejor de los dos). Un intento al día, y ves qué respondieron los demás.
• Los minijuegos son más sencillos: toca un juego, elige tu grupo y a jugar. Tus grupos están arriba del todo.
• El pedo del día: ya no hay tema. Suelta tu mejor pedo, tus colegas intentan superarlo y el grupo puntúa.
• El imitador cambia: imitas el pedo de un colega, ya no un modelo. Lanza un reto, y que gane el mejor imitador.
• Caja de música: graba lo que tocas, vuelve a escucharlo, guarda tu música y envíala en vídeo.
• Después de enviar un pedo a un grupo, también puedes publicarlo en la clasificación mundial.`
};

// Langues de la fiche. en-US sert aussi aux boutiques anglophones sans traduction propre ; es-MX couvre l'Amérique latine.
export const LISTING = { 'fr-FR': fr, 'en-US': en, 'es-ES': es, 'es-MX': es };

// Notes pour l'équipe de vérification (champ « Remarques », en anglais).
export const REVIEW_NOTES = `Prout Box is a party game built around user recordings. A three-judge comic jury scores each recording; friends play "Who tooted?" in private groups (6-letter code); there are daily and imitation challenges, missions, 39 medals and titles; and a world ranking by country.

What is new in 1.5.2: (1) Menu > Mini-games is reorganised: the player's private groups come first, then the three group games (Who tooted?, Toot of the day, The copycat), then the music box. Tapping a game opens it in the player's group (or asks which group when there are several); inside a group the three games are stacked rows instead of a carousel. (2) Toot of the day no longer has a theme: members record their best sound and rate each other. (3) The copycat: a member now imitates a recording sent by another member of the same private group (instead of a built-in preset); the app shows a similarity percentage. (4) After a recording is sent to a group, the usual "Publish it?" screen offers to also publish it to the public ranking; this is the same publishing flow as before, with the same safeguards described below (on-device speech check, automatic re-check, reporting, deletion). (5) Music box (Menu > Mini-games > Music box): a "Record" button captures what the player taps on the eight pads; the tune can be replayed, kept on the device, or shared as a video through the iOS share sheet. A tune contains no new audio: it replays the player's own pad sounds. The music box is locked until the player has kept 5 recordings; the demo described below creates 5 sample recordings and therefore unlocks it. (6) Daily challenges (Menu > Mini-games > Daily challenges, also reachable from Feats > Missions): two solo games drawn once a day from recordings already published in the public ranking. Mystery toot: the player listens to one recording and picks one of four countries. Duel of the day: the player listens to two recordings and votes for one. One answer per day and per game; afterwards the app shows the share of each answer as percentages. The answer is stored with the same anonymous device identifier already used for votes; no new kind of data is collected and there is no new permission. The main screen is unchanged: the whoopee cushion (press and hold it to play a sound, or flip the phone), the sound picker and the Record button; everything else is behind the "Menu" button at the top right: Mini-games, Top toots, My toots, Feats, and the language (English, French, Spanish).

User-generated content safeguards (unchanged): player names, recording names and group names go through a server-side blocklist. Before publishing, the app analyses the recording on the device and refuses to publish anything that clearly sounds like speech. A published recording appears in the public ranking immediately. After publication, an automated check listens to every recording again and removes speech and empty recordings, within a few hours at most. Each entry has a Report button, entries are hidden automatically after three reports, and a moderator reviews the reports. Authors can delete their own entries at any time, and private groups hide a reported entry immediately. Contact: see the support URL.

Demo without an account or a microphone: on the main screen, tap the small title "PROUT BOX" at the top left five times, about one tap per second. Five sample recordings are generated and the verdict screen opens. Then tap "Menu" at the top right and open TOP PROUTS / TOP TOOTS and MINI-JEUX / MINI-GAMES (the three group games: Who tooted?, Toot of the day, The copycat). No login is required anywhere in the app.`;
