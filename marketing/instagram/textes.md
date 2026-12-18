# Compte Instagram de Prout Box

Images fabriquées par `node marketing/instagram/render.mjs` (même coussin et mêmes couleurs que l'app).

## Profil

- **Photo de profil** : `profil.png` (1080 × 1080). Instagram la coupe en rond : voir `profil-apercu-rond.png`.
- **Nom d'utilisateur** (à vérifier à la création, je ne peux pas savoir s'il est libre) : `proutbox`, sinon `proutbox.app`, sinon `proutboxapp`.
- **Nom affiché** : Prout Box · le party game
- **Catégorie** : Jeu vidéo (ou Application)
- **Lien principal** (le premier, celui qui s'affiche sous la bio) : https://apps.apple.com/app/id6827309393 , titre « Télécharger sur l'App Store ». Ce lien sans pays ouvre la boutique de chaque visiteur (France, Espagne, États-Unis…).
- **Second lien** (Instagram en accepte jusqu'à cinq) : https://proutbox.com , titre « Le site ».

## Bio (116 caractères, 150 au plus)

```
Le party game des prouts 💨
Enregistre le tien, un jury le note, tes potes devinent qui a pété.
Gratuit sur iPhone ⬇️
```

## La grille de lancement : neuf posts qui forment une seule image (18/12/2026)

Fabriquée par `node marketing/instagram/grille.mjs`. Aperçu du profil : `apercu-grille.jpg`. Les neuf images sont dans `grille/`, au format 3:4 (1080 × 1440), celui des vignettes du profil.

Le principe : le coussin géant est au centre et déborde sur les posts voisins. Chaque post explique une chose de l'app (numérotée de 1 à 9 en haut à droite), et les neuf ensemble forment l'affiche.

**Ordre de publication : `publier-1.png`, puis `publier-2.png`… jusqu'à `publier-9.png`.** Instagram met le dernier post publié en haut à gauche : on commence donc par la case en bas à droite. Publier les neuf à la suite, sans rien publier d'autre entre deux.

À vérifier au premier envoi : dans l'écran de recadrage, garder le format d'origine (bouton de format en bas à gauche, 3:4). Si Instagram coupe en 4:5, le coussin ne se raccordera plus d'un post à l'autre : s'arrêter et me le dire, je referai les images au bon format.

### `publier-1.png` (case 9 : gratuit sur iPhone)

```
Gratuit. Sans compte. Sans pub. 💨
En français, en anglais et en espagnol.
Le lien est dans la bio.

#proutbox #partygame #jeuentreamis #soiree
```

### `publier-2.png` (case 8 : 39 médailles)

```
39 médailles à décrocher, dont 12 mystères.
Chaque nouveau titre débloque une couleur de coussin et un prout bonus.
Objectif : Légende du slip.

#proutbox #partygame #jeuentreamis
```

### `publier-3.png` (case 7 : Top prouts)

```
Publie ton prout dans le classement de ton pays, ou du monde entier.
Tout le monde l'écoute et le note de 1 à 5.
Ta mamie est peut-être déjà première.

#proutbox #classement #jeuentreamis
```

### `publier-4.png` (case 6 : Qui a pété ?)

```
Qui a pété ? 👀
Crée un groupe, partage son code à 6 lettres, écoutez les prouts et désignez le coupable. Une seule tentative par prout.
Trois mini-jeux entre potes : Qui a pété ?, Le prout du jour et L'imitateur.

#proutbox #quiapete #jeuentreamis #soiree
```

### `publier-5.png` (case 5 : le coussin)

```
Le coussin.
Appuie et tiens : ça prout tant que tu appuies. 💨

#proutbox #coussinpeteur
```

### `publier-6.png` (case 4 : Quel prout es-tu ?)

```
Quel prout es-tu ?
La Mitraillette, le Serpent sournois, le Coup de canon, la Souris timide ou la Mobylette.
Dis-le en commentaire et tague le coupable. (Prout Box te le dit de toute façon dès que tu enregistres.)

#proutbox #quelproutestu #potes #humour
```

### `publier-7.png` (case 3 : le jury)

```
Trois juges, un score sur 10 000. 🎤
Mamie Josette note la puissance, le Pr. Von Pfft la durée et les rafales, DJ Flatule le groove.
Ils ne te rateront pas.

#proutbox #jury #partygame
```

### `publier-8.png` (case 2 : enregistre le tien)

```
Un bouton, six secondes, tu donnes tout.
Ensuite tu gardes ou tu jettes, et tu lui donnes le nom que tu veux.

#proutbox #partygame #humour
```

### `publier-9.png` (case 1 : Appuie. Ça prout.) : le post qui restera en haut à gauche

```
Prout Box est là. 💨

Le jeu de soirée où tout le monde est suspect :
→ tu enregistres ton prout
→ un jury impitoyable le note sur 10 000
→ tes potes doivent deviner qui a pété

Les neuf posts racontent tout, dans l'ordre. Gratuit sur iPhone, sans compte et sans pub. Lien en bio.

#proutbox #partygame #jeuentreamis #soiree #humour #blague #coussinpeteur #quiapete
```

## Les trois premiers posts

Trois images au même gabarit (1080 × 1350, portrait 4:5), une couleur chacune : crème, orange, vert. Aperçu des trois : `apercu-3-posts.jpg`.
Les répliques du jury et les noms d'espèces sont ceux de l'app. Tant que la 1.4 n'est pas approuvée, l'app téléchargée a encore l'ancien design.

### Post 1 : `post-1.png` (l'affiche)

```
Appuie. Ça prout. 💨

Prout Box, c'est le jeu de soirée où tout le monde est suspect :
→ tu enregistres ton prout
→ un jury impitoyable lui donne un score sur 10 000
→ tes potes écoutent et doivent deviner qui a pété

Gratuit sur iPhone, sans compte et sans pub. Lien en bio.

#proutbox #partygame #jeuentreamis #soiree #humour #blague #coussinpeteur #quiapete
```

### Post 2 : `post-2.png` (quel prout es-tu ?)

```
Quel prout es-tu ? Sois honnête. 👀

1. La Mitraillette
2. La Trompette de Jéricho
3. Le Pneu qui se dégonfle
4. La Souris timide
5. Le Serpent sournois
6. Le Coup de canon

Donne ton numéro en commentaire et tague le pote qui est un 5 depuis toujours.
(Prout Box te le dit de toute façon dès que tu enregistres.)

#proutbox #quelproutestu #jeuentreamis #soiree #humour #potes #quiapete
```

### Post 3 : `post-3.png` (le jury a parlé)

```
Le jury a parlé. Et il ne t'a pas raté. 🎤

Mamie Josette a lâché son tricot.
Le Pr. Von Pfft a entendu une mobylette.
DJ Flatule dit qu'Ibiza vient d'appeler.

Enregistre ton prout, récupère ton score sur 10 000 et viens nous dire combien tu vaux. On ne juge pas. Eux, si.

Gratuit sur iPhone. Lien en bio.

#proutbox #jury #partygame #jeuentreamis #soiree #humour #blague
```

## Les trois vidéos (Reels)

Trois vidéos verticales 1080 × 1920, avec les sons de l'app, fabriquées par le studio (`marketing/studio.html`, voir CLAUDE.md). Elles sont dans `marketing/instagram/videos/` (non versionné) ; `apercu.jpg` montre quelques images. Chacune finit sur « Gratuit sur l'App Store · proutbox.com ».

### Vidéo 1 : `prout-box-appuie.mp4` (10 s) : l'affiche, trois appuis, trois prouts

```
Appuie. Ça prout. 💨
Trois prouts classiques, et le tien quand tu veux.

Prout Box, gratuit sur iPhone. Lien en bio.

#proutbox #partygame #coussinpeteur #humour #blague #soiree
```

### Vidéo 2 : `prout-box-especes.mp4` (13 s) : quel prout es-tu ?

```
Quel prout es-tu ? Mets le son. 🔊

La Mitraillette, la Trompette de Jéricho, le Pneu qui se dégonfle, la Souris timide ou le Coup de canon ?
Donne ton numéro en commentaire et tague le coupable.

#proutbox #quelproutestu #jeuentreamis #potes #humour #quiapete
```

### Vidéo 3 : `prout-box-jury.mp4` (14 s) : le jury a parlé

```
J'ai fait noter mon prout par un jury. Je n'étais pas prêt. 🎤

6038 points. Mamie Josette a lâché son tricot. DJ Flatule dit qu'Ibiza vient d'appeler.
Et toi, tu vaux combien ?

Prout Box, gratuit sur iPhone. Lien en bio.

#proutbox #jury #partygame #jeuentreamis #soiree #humour
```

