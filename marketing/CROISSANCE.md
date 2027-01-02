# Croissance : Prout Box
Dernière mise à jour : 31/12/2026

Rangé dans `marketing/` et non dans `docs/` : dans ce projet, `docs/` est le site public (proutbox.com).

## Chiffres (une ligne par semaine)
| Semaine | Téléchargements | Notes (moyenne) | Rétention J7 | Parties / partages | Abonnés réseaux | Remarque |
|---|---|---|---|---|---|---|
| 18/12/2026 | inconnu (à lire dans App Store Connect › Analytics) | 3 notes en France, moyenne 5 ; 0 aux États-Unis et en Espagne | inconnue | 50 appareils ont ouvert l'app (rangs de pionnier, tests compris), 36 prouts en ligne dont une trentaine de la maison, 4 groupes, 26 votes, 0 publication en 24 h | pas de compte | 1.4.1 en boutique depuis le 10/12 |
| 30/12/2026 | inconnu (à lire dans App Store Connect › Analytics) | 5 notes en France, moyenne 5 ; 0 aux États-Unis et en Espagne | inconnue | 80 appareils ont ouvert l'app (tests compris), 47 prouts en ligne dont la plupart de la maison, 2 publiés en 24 h, 45 votes, 7 groupes créés mais 0 prout envoyé dans un groupe | Instagram @proutbox : 93 abonnés, 12 posts, 1 reel (132 vues) | 1.5 en boutique, 1.5.1 en attente chez Apple ; le jeu en groupe ne démarre pas : c'est la priorité |
| 31/12/2026 | inconnu (à lire dans App Store Connect › Analytics) | 5 notes en France, moyenne 5 | inconnue | 81 appareils ont ouvert l'app (tests compris), 47 prouts en ligne, 0 publié en 24 h, 45 votes, 7 groupes, toujours 0 prout envoyé dans un groupe | non relevé (93 abonnés le 30/12) | 1.5.1 approuvée et en boutique ; mini-jeux refaits en ligne sur le web |

## Verdict de la semaine
- Ce qui marche : l'app est à jour partout (1.5.1 en boutique, version web du 31/12), cinq notes à 5, le compte Instagram existe avec sa grille (93 abonnés le 30/12).
- Ce qui bloque : sept groupes créés et aucun prout envoyé dedans. Les gens créent un groupe, puis rien ne les y ramène. Peu de joueurs en dehors de la France.
- Priorité : faire vivre les groupes. D'abord sortir sur iPhone les mini-jeux refaits (1.5.2), puis les notifications « ton pote a prouté, fais mieux ».

## Boucles (note /5 et manque)
- Invitation 4/5 : message drôle avec le code et le lien `proutbox.com/i/` ; sur le web le lien remplit le code tout seul ; sur iPhone le lien qui ouvre l'app est écrit mais jamais essayé (1.5.2).
- Partage 4/5 : vidéo verticale avec le nom, le score et proutbox.com.
- Notes 4/5 : demande de note native depuis la 1.4.1, après une publication ou un bon score.
- Retour 2/5 : rien ne ramène dans un groupe (0 prout de groupe) ; pas de notification ; le défi du jour actuel n'apporte pas grand-chose (avis de Noa du 30/12).
- Premier usage 4/5 : on appuie, ça prout ; un bouton pour enregistrer.

## Backlog croissance
- [x] [GROW-01] (publiée les 19 et 20/12/2026 ; bilan à faire : clics sur le lien de la bio) Grille de lancement Instagram (9 posts). Hypothèse : un profil qui explique tout convertit les visiteurs des Reels. Indicateur : clics sur le lien de la bio et téléchargements. Bilan : deux semaines après la publication.
- [ ] [GROW-02] Trois Reels (`appuie`, `especes`, `jury`), un tous les deux jours après la grille. Indicateur : vues et partages par vidéo.
- [ ] [GROW-03] Relever les téléchargements et la rétention dans App Store Connect chaque semaine.
- [ ] [GROW-04] App Android sur Google Play (demande de Noa du 19/12/2026). Hypothèse : dans un groupe de potes il y a toujours des Android ; être sur Google Play apporte la recherche et les notes. La version web reste ouverte (pas de téléchargement obligatoire), avec un bandeau « Installe l'app » sur Android. Étapes : (1) Noa : numéro D-U-N-S de SAS NOMAD, puis compte développeur Google Play (25 $, une fois) ; (2) Claude : enveloppe Android (Capacitor), autorisations micro et mouvement, demande de note, icône et écran de lancement ; (3) essai sur un vrai téléphone Android ; (4) fiche Google Play (textes, captures, confidentialité) ; (5) test fermé si Google l'exige, puis sortie. Indicateur : installations Android et part des joueurs Android dans les groupes. Bilan : un mois après la sortie.

## À faire dans l'app (31/12/2026)
- [x] Couper un prout, invitation par message, « Noter Prout Box » : 1.5.1, en boutique et sur le web.
- [x] Boîte à musique à enregistrer et envoyer, lien d'invitation avec le code, « Joue avec tes potes » : sur le web (30/12). Pas encore sur iPhone.
- [x] Mini-jeux refaits (on touche un jeu puis on choisit le groupe, « Tes groupes » en haut, jeux empilés), prout du jour sans thème, Top prouts proposé après un prout de groupe, nouvel imitateur (on imite le prout d'un pote) : sur le web (31/12). Pas encore sur iPhone.
- [ ] [APP-01] Version 1.5.2 pour l'iPhone : tout ce qui n'est que sur le web, plus le lien d'invitation qui ouvre l'app. Attend l'accord de Noa. Avant de soumettre : vérifier l'anglais, l'espagnol et le petit écran, refaire les captures des mini-jeux.
- [ ] [APP-02] Essai à deux vrais téléphones des mini-jeux et de l'imitateur (jusqu'ici testés avec de faux groupes). Si les pourcentages de l'imitateur sont trop faciles, durcir la mesure.
- [ ] [APP-03] Défis du jour en solo : prout mystère (deviner le pays) et duel du jour (voter, pourcentage seul). Écrits dans l'app en local et essayés avec un faux serveur (01/01/2027) ; la partie base est prête et testée. Reste : Noa se reconnecte à Supabase dans Chrome pour que j'applique la base, essai avec de vrais prouts, puis « mets en ligne ».
- [ ] [APP-04] Notifications de groupe (« Tom a prouté, fais mieux »). Hypothèse : c'est ce qui manque pour que les groupes vivent. Indicateur : prouts envoyés dans les groupes (0 aujourd'hui). Attend la clé de notifications Apple (Noa) et le feu vert pour la base ; iPhone seulement.
- [ ] [APP-05] Rappel du défi du jour : écrit mais éteint. À décider : le retirer, ou le rallumer avec les nouveaux défis.
- [x] [APP-06] Les 4 derniers prouts de la maison (extraits 28, 09, 39, 41) : publiés le 02/01/2027.
- [x] [APP-07] `morning.mjs` affiche la bonne adresse de la page d'admin (02/01/2027).

## Calendrier de contenu (2 semaines)
| Date | Plateforme | Accroche | Script / visuel | Statut |
|---|---|---|---|---|
| jour J | Instagram | Appuie. Ça prout. | grille de 9 posts, `marketing/instagram/grille/` | prêt |
| J + 2 | Instagram, TikTok | l'affiche, trois appuis | `prout-box-appuie.mp4` | prêt |
| J + 4 | Instagram, TikTok | Quel prout es-tu ? | `prout-box-especes.mp4` | prêt |
| J + 6 | Instagram, TikTok | Le jury a parlé | `prout-box-jury.mp4` | prêt |

## Expériences (bilan)
- rien encore

## Actions de Noa (pas à pas)
- [ ] Essayer les mini-jeux et l'imitateur (simulateur ou proutbox.com/app sur ton téléphone), idéalement à deux, et dire si ça te va.
- [x] Accord pour la 1.5.2 et pour la base : donné le 31/12/2026.
- [ ] Se reconnecter à Supabase dans Chrome (onglet « Sign in », « Continue with GitHub »), puis me dire « c'est bon » : j'applique la base des défis du jour.
- [ ] (02/01/2027 : Noa dit avoir tout rempli chez Apple ; la signature est encore refusée, il reste la vérification par Apple. Me transmettre tout e-mail d'Apple à ce sujet.) BLOQUANT pour la 1.5.2 : finir la migration du compte Apple vers « Organisation » (developer.apple.com/account › « Poursuivre la migration » : nom légal de la société et numéro D-U-N-S). Tant qu'elle est en cours, Apple ne signe plus aucune app. Une fois terminée, dis-le-moi et j'envoie la 1.5.2.
- [ ] Notifications : créer la clé sur developer.apple.com › Certificates, IDs & Profiles › Keys › « + » › cocher « Apple Push Notifications service », télécharger le fichier (une seule fois possible) et me donner son identifiant.
- [ ] Sur un vrai iPhone : toucher « Noter Prout Box » dans le Menu, et s'envoyer une invitation pour voir si l'image de Prout Box s'affiche à côté du message.
- [ ] Publier les trois Reels (`appuie`, `especes`, `jury`), un tous les deux jours.
- [x] Créer le compte Instagram : fait (`@proutbox`, vu le 30/12/2026). Double authentification : à confirmer.
- [x] Publier les neuf posts : fait les 19 et 20/12/2026, la grille se raccorde bien.
- [ ] Donner les téléchargements de la semaine (App Store Connect › Apps › Prout Box › Analytics).
- [x] Dire « soumets » pour envoyer la 1.5 (boîte à musique) à Apple : soumise le 19/12/2026, avec une capture de la boîte à musique.
- [ ] Google Play : demander le numéro D-U-N-S de SAS NOMAD (gratuit, sert aussi à passer le compte Apple au nom de la société), puis créer le compte développeur Google Play au nom de la société avec contact@proutbox.com (25 $).
- [ ] Google Play : donner l'accord pour installer Android Studio sur le Mac, et prévoir un téléphone Android pour l'essai final.
