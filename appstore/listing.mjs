// Fiche App Store de Prout Box, par langue. Source unique, poussée par `node scripts/asc/asc_listing.mjs <version>`.
// Règles Apple : pas d'emoji ; nom 30 car. max ; sous-titre 30 ; promo 170 ; mots-clés 100 (séparés par des virgules,
// sans répéter les mots du nom ni du sous-titre) ; description 4000.
// Positionnement depuis la 1.3 (après le refus 4.3(b) de la 1.2, levé en appel) : un party game entre amis,
// le jury et le classement d'abord, la boîte à bruits en dernier.
// 1.4 (décembre 2026) : refonte « affiche » de Lucas : plus de canette ni d'arcade, un coussin péteur à écraser ;
// le verdict n'affiche plus que la réplique du juge le plus généreux, et plus les statistiques (Richter, pigeons).
// 1.4.1 (10/12/2026) : accueil avec un bouton « Menu », nom du prout à écrire, cinq corrections d'utilisation.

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
Le prout du jour, avec un thème différent chaque jour. L'imitateur : reproduis un prout classique, le Prout-o-mètre mesure la ressemblance en pourcentage. Et des missions à accomplir au fil des jours.

MISSIONS, MÉDAILLES ET TITRES
27 médailles à décrocher (Prout d'or, Marathonien, Fin nez, Chef de bande…), 12 médailles mystères à deviner grâce à un indice, et des titres qui montent avec tes exploits, d'Apprenti péteur à Légende du slip. Chaque nouveau titre débloque une couleur de coussin et un prout bonus. Les 1000 premiers joueurs reçoivent la médaille Pionnier.

LE CLASSEMENT MONDIAL
Choisis ton nom et publie ton prout dans le classement de ton pays ou du monde entier : tout le monde l'écoute et le note de 1 à 5. Ton prout apparaît tout de suite dans le classement. L'app refuse de publier ce qui ressemble clairement à une voix, un contrôle automatique réécoute ensuite chaque enregistrement et retire les voix, chaque prout peut être signalé en un geste, et tu peux retirer le tien quand tu veux.

LE COUSSIN
Et pour s'échauffer : appuie sur le coussin péteur et tiens, ou retourne ton téléphone. Ça prout tant que tu appuies. Six prouts classiques synthétisés en direct.

En français, en anglais et en espagnol. Aucun compte, aucune pub, 100 % gratuit. Bon prout !`,
  whatsNew: `• Accueil plus clair : un seul bouton « Menu » pour les mini-jeux, le Top prouts, tes prouts, tes exploits et la langue.
• Donne à ton prout le nom que tu veux : touche le nom proposé et écris le tien.
• Partager et supprimer se trouvent maintenant dans « Mes prouts ».
• Publier est plus simple : la ville n'est ajoutée que si tu le demandes, et le clavier ne cache plus les boutons.
• Corrections d'affichage sur les petits écrans.`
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
The toot of the day, with a new theme every day. The copycat: reproduce a classic toot and the Toot-o-meter measures how close you get, in percent. Plus missions to complete day after day.

MISSIONS, MEDALS AND TITLES
27 medals to earn (Golden Toot, Marathon Runner, Sharp Nose, Gang Leader…), 12 secret medals to work out from a single clue, and titles that rise with your feats, from Toot Trainee to Legend of the Underpants. Every new title unlocks a cushion colour and a bonus toot. The first 1000 players receive the Pioneer medal.

THE WORLD RANKING
Pick your name and publish your toot in your country's ranking or the world's: everyone can listen and rate it from 1 to 5. Your toot appears in the ranking right away. The app refuses to publish anything that clearly sounds like a voice, an automated check then listens to every recording again and removes voices, every entry has a Report button, and you can remove yours whenever you like.

THE CUSHION
And to warm up: press the whoopee cushion and hold, or flip your phone. It toots for as long as you press. Six classic toots synthesized live.

In English, French and Spanish. No account, no ads, 100% free. Happy tooting!`,
  whatsNew: `• A cleaner home screen: a single Menu button for the mini-games, the Top toots, your toots, your feats and the language.
• Name your toot whatever you like: tap the suggested name and type your own.
• Share and Delete now live in "My toots".
• Publishing is simpler: your city is only added if you ask for it, and the keyboard no longer hides the buttons.
• Display fixes on small screens.`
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
El pedo del día, con un tema distinto cada día. El imitador: reproduce un pedo clásico y el Pedómetro mide el parecido en porcentaje. Y misiones que cumplir día tras día.

MISIONES, MEDALLAS Y TÍTULOS
27 medallas por conseguir, 12 medallas secretas que descubrir con una sola pista y títulos que suben con tus hazañas. Cada título nuevo desbloquea un color de cojín y un pedo extra. Los primeros 1000 jugadores reciben la medalla Pionero.

LA CLASIFICACIÓN MUNDIAL
Elige tu nombre y publica tu pedo en la clasificación de tu país o del mundo entero: todos pueden escucharlo y puntuarlo del 1 al 5. Tu pedo aparece enseguida en la clasificación. La app se niega a publicar lo que suena claramente a una voz, un control automático vuelve a escuchar después cada grabación y retira las voces, cada pedo tiene su botón Reportar y puedes retirar el tuyo cuando quieras.

EL COJÍN
Y para calentar: pulsa el cojín de broma y mantén, o dale la vuelta al teléfono. Suena mientras pulsas. Seis pedos clásicos sintetizados en directo.

En español, inglés y francés. Sin cuenta, sin publicidad, 100 % gratis. ¡Buen provecho!`,
  whatsNew: `• Una pantalla de inicio más clara: un solo botón «Menú» para los minijuegos, el Top pedos, tus pedos, tus hazañas y el idioma.
• Ponle a tu pedo el nombre que quieras: toca el nombre propuesto y escribe el tuyo.
• Compartir y eliminar están ahora en «Mis pedos».
• Publicar es más fácil: la ciudad solo se añade si lo pides, y el teclado ya no tapa los botones.
• Correcciones de visualización en pantallas pequeñas.`
};

// Langues de la fiche. en-US sert aussi aux boutiques anglophones sans traduction propre ; es-MX couvre l'Amérique latine.
export const LISTING = { 'fr-FR': fr, 'en-US': en, 'es-ES': es, 'es-MX': es };

// Notes pour l'équipe de vérification (champ « Remarques », en anglais).
export const REVIEW_NOTES = `Prout Box is a party game built around user recordings. A three-judge comic jury scores each recording; friends play "Who tooted?" in private groups (6-letter code); there are daily and imitation challenges, missions, 39 medals and titles; and a world ranking by country.

What is new in 1.4.1: a cleaner main screen and small fixes on top of the 1.4 redesign. The main screen now shows the whoopee cushion (press and hold it to play a sound, or flip the phone), the sound picker and the Record button; everything else is behind a single "Menu" button at the top right: Mini-games, Top toots, My toots, Feats, and the language (English, French, Spanish). Share and Delete for a recording moved to "My toots" (tap a recording to see them). On the verdict screen after a recording, the suggested name of the recording is now an editable field: the player can type their own name (2 to 24 characters), which is checked against the server-side blocklist before it is kept. The city is only added to a publication when the player taps "Add my city". After a successful publication or a good score, the app may show the standard system rating prompt (SKStoreReviewController), at most once every 60 days.

User-generated content safeguards (unchanged): player names, recording names and group names go through a server-side blocklist. Before publishing, the app analyses the recording on the device and refuses to publish anything that clearly sounds like speech. A published recording appears in the public ranking immediately. After publication, an automated check listens to every recording again and removes speech and empty recordings, within a few hours at most. Each entry has a Report button, entries are hidden automatically after three reports, and a moderator reviews the reports. Authors can delete their own entries at any time, and private groups hide a reported entry immediately. Contact: see the support URL.

Demo without an account or a microphone: on the main screen, tap the small title "PROUT BOX" at the top left five times, about one tap per second. Four sample recordings are generated and the verdict screen opens. Then tap "Menu" at the top right and open TOP PROUTS / TOP TOOTS and MINI-JEUX / MINI-GAMES (the three group games: Who tooted?, Toot of the day, The copycat). No login is required anywhere in the app.`;
