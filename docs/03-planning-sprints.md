# Planning, sprints et organisation Scrum — RetouLink

## 1. Calendrier du module et sprints

| Semaine (TP) | Date de séance | Sprint | Activités | Validation en séance |
|---|---|---|---|---|
| Semaine 1 | 08/10/2026 | Sprint 0 | Rappel Scrum, création de l'espace Jira, rôles, brainstorming | Pitch de l'idée |
| Semaine 2 | 22/10/2026 | Sprint 0 | Cahier des charges, personas, exigences, user stories MoSCoW, planning Jira, dépôt Git | Cahier des charges & planning |
| Semaine 3 | 29/10/2026 | Sprint 0 → fin | Diagrammes UML, choix techniques, maquettes et prototype, tests utilisateurs | Analyse & conception |
| Semaines 4–5 | (travail à la maison) | Sprint 1 | Développement des fonctionnalités Must Have | — |
| Semaine 6 | 12/11/2026 | Fin du Sprint 1 | Démonstration de l'incrément, revue et rétrospective | Validation du Sprint 1 |
| Semaines 7–8 | 26/11/2026 | Sprint 2 | Should Have, planification IA, carte, intégration continue et tests | Validation du Sprint 2 |
| Semaine 9 | 10/12/2026 | Sprint 3 | Chauffeur, notifications, stabilisation, recette, packaging | Validation du Sprint 3 & soutenance |

| Sprint | Début | Fin | Objectif |
|---|---|---|---|
| Sprint 0 – Cadrage & conception | 08/10/2026 | 29/10/2026 | Valider l'idée, le cahier des charges, le backlog, la conception UML et le prototype. |
| Sprint 1 – Must Have | 29/10/2026 | 12/11/2026 | Un magasin crée une demande de retour, le fournisseur la valide/refuse/demande correction, l'admin crée les comptes ; accès par rôle. |
| Sprint 2 – Should Have & IA | 12/11/2026 | 26/11/2026 | Regrouper les demandes validées et générer/vérifier la proposition IA (date, chauffeur, véhicule, trajet sur carte). |
| Sprint 3 – Chauffeur, stabilisation & packaging | 26/11/2026 | 10/12/2026 | Suivi des collectes par le chauffeur, notifications, recette, optimisation et livraison. |
| Sprint 4 – Finalisation | 02/12/2026 | 10/12/2026 | Tableau de bord statistique (US22) et tests utilisateurs (T11). |

## 2. Sprint backlogs

### Sprint 0 — 22 points (T11 reporté au Sprint 1)
T01 Espace Jira (Mouadh) · T02 Rôles Scrum (Abdelkader) · T03 Pitch (Abdelkader) · T04 Cahier des charges (Abdelkader) · T05 User stories MoSCoW (Abdelkader) · T06 Planning Jira (Mouadh) · T07 Dépôt Git (Mouadh) · T08 UML (Shayma) · T09 Choix techniques (Raouf) · T10 Maquettes haute fidélité (Jalila). T11 (prototype Figma & tests utilisateurs, Nacim) est reporté au Sprint 1.

### Sprint 1 — 42 points (dont T11 reporté)
| ID | Élément | Pts | Responsable |
|---|---|---|---|
| US01 | Connexion e-mail / mot de passe | 3 | Shayma Othmeni |
| US02 | Redirection selon le rôle | 3 | Shayma Othmeni |
| US03 | Déconnexion | 1 | Shayma Othmeni |
| US05 | Créer une demande de retour | 5 | Jalila Zagrouba |
| US06 | Consulter mes demandes | 3 | Jalila Zagrouba |
| US09 | Demandes à examiner | 3 | Raouf Nafkha |
| US10 | Valider / refuser / corriger | 5 | Raouf Nafkha |
| US19 | Créer un compte avec un rôle | 5 | Mouadh Rejeb |
| T12 | Projet Flutter & architecture | 2 | Mouadh Rejeb |
| T13 | Firebase & règles de sécurité | 3 | Shayma Othmeni |
| T14 | Modèle de données & démo | 2 | Abdelkader Guesmi |
| T15 | Tests du Sprint 1 | 3 | Nacim Rached |
| T16 | Préparer la démo du 12/11 | 1 | Abdelkader Guesmi |

### Sprint 2 — 36 points (terminé)
| ID | Élément | Pts | Responsable | Branche |
|---|---|---|---|---|
| US04 | Réinitialiser mon mot de passe | 2 | Shayma Othmeni | `feature/US04-reinitialisation-mot-de-passe` |
| US07 | Corriger une demande renvoyée | 3 | Jalila Zagrouba | `feature/US07-corriger-demande` |
| US08 | Détail et historique d'une demande | 2 | Nacim Rached | `feature/US08-detail-historique` |
| US12 | Regrouper les demandes validées par zone | 5 | Raouf Nafkha | `feature/US12-regroupement-zones` |
| US13 | Proposition de planification par IA (Gemini 3.8 Flash) | 8 | Mouadh Rejeb | `feature/US13-planification-ia` |
| US14 | Trajet sur une carte CARTO | 5 | Jalila Zagrouba | `feature/US14-carte-carto` |
| US15 | Accepter / modifier / refuser la proposition | 5 | Raouf Nafkha | `feature/US15-validation-proposition` |
| US20 | Modifier le rôle ou désactiver un compte | 3 | Mouadh Rejeb | `feature/US20-modifier-desactiver-compte` |
| US21 | Véhicules, chauffeurs, adresses et GPS des magasins | 3 | Abdelkader Guesmi | `feature/US21-vehicules-chauffeurs-magasins` |

Ordre de réalisation : US04 → US08 → US07 → US20 → US21 (données de planification) → US12 → US13 → US14 → US15. Chaque branche part de `develop` et y est fusionnée après `flutter analyze` et `flutter test`.

### Sprint 3 — 20 points (terminé)
| ID | Élément | Pts | Responsable | Branche |
|---|---|---|---|---|
| US11 | Filtrer les demandes par statut et magasin | 2 | Nacim Rached | `feature/US11-filtres-demandes` |
| US16 | Consulter mes collectes attribuées | 3 | Shayma Othmeni | `feature/US16-collectes-chauffeur` |
| US17 | Mettre à jour le statut d'une collecte | 3 | Jalila Zagrouba | `feature/US17-statut-collecte` |
| US18 | Notifications des changements de statut | 5 | Raouf Nafkha | `feature/US18-notifications` |
| T17 | Recette complète et correction des anomalies | 3 | Nacim Rached | `feature/T17-recette` |
| T18 | Packaging : APK de démonstration et guide d'installation | 2 | Mouadh Rejeb | `feature/T18-packaging` |
| T19 | Préparer la soutenance et la démonstration finale | 2 | Abdelkader Guesmi | `feature/T19-soutenance` |

Ordre de réalisation : US11 → US16 → US17 (dépend de US16) → US18 (notifications sur les changements de statut de US10, US15 et US17) → T17 → T18 → T19. Documentation du sprint : `feature/docs-sprint3`.

### Sprint 4 — Finalisation (8 points)

**Objectif** : tableau de bord statistique des retours (US22) et tests utilisateurs (T11). Le Product Owner re-priorise US22 de **Won't** à **Could** à la clôture du Sprint 3, la vélocité observée (20 à 39 points) laissant de la marge avant la soutenance.

| ID | Élément | Pts | Responsable | Branche | État |
|---|---|---|---|---|---|
| US22 | Tableau de bord statistique des retours | 5 | — | `feature/US22-tableau-de-bord` | Terminé |
| T11 | Prototype interactif Figma et tests utilisateurs (5 testeurs) | 3 | Nacim Rached | — | À faire |

Contenu livré (US22) : 4e onglet « Statistiques » de l'espace fournisseur (`/fournisseur/statistiques`), période 30 jours / 90 jours / tout l'historique, indicateurs (demandes reçues, colis retournés, taux de validation, délai moyen de décision), demandes par statut, motifs de retour, retours par magasin et collectes (taux de remplissage moyen, colis collectés, arrêts en problème). Calcul dans l'application à partir des flux temps réel, identique en démo et avec Firebase ; version 1.3.0+8. Recette : [`07-recette.md`](07-recette.md).

## 3. Cérémonies Scrum

| Cérémonie | Quand | Durée | Participants | Résultat |
|---|---|---|---|---|
| Sprint Planning | Premier jour du sprint | 1 h | Toute l'équipe | Objectif du sprint, sprint backlog dans Jira, tâches attribuées. |
| Daily Scrum | Chaque jour (en ligne, 18 h) | 15 min | Dev Team + SM | Hier / aujourd'hui / blocages ; tableau Jira mis à jour. |
| Affinage du backlog | Milieu de sprint | 30 min | PO + équipe | Stories du sprint suivant prêtes (DoR). |
| Sprint Review | Séance de TP de validation | 15–20 min | Équipe + encadrante | Démonstration de l'incrément, retours intégrés au backlog. |
| Rétrospective | Juste après la revue | 30 min | Équipe | 1 à 3 actions d'amélioration pour le sprint suivant. |

Le **Scrum Master** (Mouadh Rejeb) anime les cérémonies et lève les blocages. Le **Product Owner** (Abdelkader Guesmi) priorise le backlog et accepte les stories en revue.

## 4. Workflow Git

**Branches**
- `main` : versions démontrées et validées (une étiquette par sprint : `v0.1-sprint1`, `v0.2-sprint2`, `v1.0`).
- `develop` : intégration continue du sprint en cours.
- `feature/US-xx-description` : une branche par user story (ex. `feature/US05-creer-demande`).
- `fix/description` : corrections.

**Commits** — convention *Conventional Commits*, avec la clé Jira pour lier le commit au ticket :
```
feat(retours): créer une demande de retour (SCRUM-xx)
fix(auth): message d'erreur pour un compte désactivé (SCRUM-xx)
docs: diagrammes de séquence
test(validation): transitions de statut
```

**Pull requests**
1. La branche part de `develop` et y revient par une pull request.
2. Au moins **une relecture** par un autre membre avant fusion.
3. `flutter analyze` et `flutter test` doivent passer.
4. La description de la PR cite la story Jira et décrit comment la tester.
5. En fin de sprint, `develop` est fusionnée dans `main` et étiquetée.

## 5. Script de démonstration — Sprint Review du 12/11/2026

Durée : 10 minutes. Présentateur : Product Owner ; démonstration : un développeur.

1. **Rappel de l'objectif du Sprint 1** (30 s) et des stories engagées (42 points).
2. **Connexion et rôles (US01–US03)** : connexion en tant que *Magasin*, affichage de son espace ; déconnexion ; tentative avec un mauvais mot de passe → message d'erreur.
3. **Création d'une demande (US05)** : nouvelle demande avec 2 produits, quantités, motifs, nombre de colis → statut « En attente », référence RET-XXXX.
4. **Suivi (US06)** : la demande apparaît en tête de liste avec son badge.
5. **Examen fournisseur (US09–US10)** : connexion en tant que *Fournisseur* ; ouverture de la demande ; « Demander correction » avec une remarque.
6. **Temps réel** : retour sur le compte *Magasin* → statut « À corriger » et remarque visibles.
7. **Validation** : le fournisseur valide une autre demande ; refus impossible sans remarque.
8. **Administration (US19)** : connexion *Admin*, création d'un compte Chauffeur avec son rôle.
9. **Qualité** : tableau Jira du sprint, burndown, résultats `flutter test`.
10. **Questions et retours** de l'encadrante → ajoutés au backlog.

Comptes de démonstration : voir le `README.md` de l'application.

## 6. Revue et rétrospective du Sprint 1 (12/11/2026)

**Revue — incrément démontré** : connexion et redirection par rôle, déconnexion (US01–US03) ; création et suivi des demandes en temps réel (US05, US06) ; examen par le fournisseur avec remarque obligatoire et historique (US09, US10) ; création de comptes par l'administrateur (US19) ; architecture Flutter, Firebase et règles de sécurité, données de démo, tests (T12–T16). Deux APK livrés : démo (données en mémoire) et Firebase.

| Indicateur | Valeur |
|---|---|
| Points engagés | 42 |
| Points terminés (DoD) | 39 |
| Vélocité | 39 points |
| Stories reportées | aucune ; T11 (prototype Figma et tests utilisateurs, 3 pts) reste à terminer |
| Retours de l'encadrante | à compléter par l'équipe |

**Rétrospective — synthèse**

| Ce qui a bien fonctionné | Ce qui peut être amélioré | Actions pour le Sprint 2 |
|---|---|---|
| Dépôts « démo » et « Firebase » derrière les mêmes interfaces : démonstration possible sans réseau | L'incrément du Sprint 1 a été intégré en un seul gros commit | Une branche `feature/USxx-…` par story, fusionnée dans `develop` après relecture (Scrum Master) |
| Tests de widgets par rôle sur les parcours de la démo | Les magasins Firebase n'avaient pas de coordonnées GPS | US21 en premier parmi les stories de planification : véhicules, chauffeurs, zones et GPS (Abdelkader) |
| Écrans alignés sur les maquettes Figma | Fonctions « Sprint 2 » visibles mais inactives (mot de passe oublié, onglets) | Brancher ces entrées au fil des stories et ajouter un test par story (Nacim) |

Vélocité du Sprint 1 (39 points) comparable à la charge du Sprint 2 (36 points) : le contenu du Sprint 2 est conservé.

## 7. Revue du Sprint 2 (26/11/2026)

**Objectif atteint** : les demandes validées sont regroupées par zone, l'IA (ou l'heuristique de secours) propose date, chauffeur, véhicule et ordre des arrêts, le trajet est vérifié sur la carte CARTO, et la logistique accepte, modifie ou refuse la proposition.

| Indicateur | Valeur |
|---|---|
| Points engagés | 36 |
| Points terminés (DoD) | 36 |
| Vélocité | 36 points |
| Stories reportées | aucune |

**Script de démonstration (10 minutes, mode démo, mot de passe `demo123`)**

1. **US04** : écran de connexion → « Mot de passe oublié ? » → e-mail inconnu → même message de confirmation qu'un compte existant.
2. **US08 / US07** : *Magasin* (`magasin@retoulink.tn`) → RET-0146 « À corriger » → historique (date, auteur, remarque) → « Corriger et renvoyer » → ajout du numéro de lot → statut « En attente ».
3. **US21** : *Admin* → onglet *Flotte* (4 véhicules, capacité en colis ; 3 chauffeurs, dont un indisponible) → onglet *Magasins* (zones et coordonnées GPS, dépôt de Gabès).
4. **US20** : *Admin* → un chauffeur → désactiver → tentative de connexion refusée ; son propre compte ne peut pas être désactivé.
5. **US12** : *Fournisseur* → onglet *Collectes* → 4 zones (Mareth – Médenine 9 colis, Gabès Nord 6, Gabès Ville 5, El Hamma 3).
6. **US13 / US14** : « Proposer une planification » sur Mareth – Médenine → Fourgon Renault Master (15 colis, remplissage 60 %), Mareth puis Médenine, carte CARTO avec dépôt et arrêts numérotés, distance et durée.
7. **US15** : « Modifier » → fourgonnette de 8 colis → capacité dépassée, acceptation bloquée → camion Isuzu → « Accepter » → collecte planifiée, demandes « Planifiée » ; *Magasin* Médenine : statut « Planifiée » avec la date de collecte dans l'historique. Refus d'une autre proposition : les demandes restent à planifier.
8. **Qualité** : `flutter analyze`, `flutter test`, tests de la Cloud Function (`node --test`), règles Firestore.

**Rétrospective du Sprint 2 — synthèse**

| Ce qui a bien fonctionné | Ce qui peut être amélioré | Actions pour le Sprint 3 |
|---|---|---|
| Une branche `feature/USxx-…` par story, fusionnée dans `develop` après `flutter analyze` et `flutter test` : historique Git lisible, story ↔ commit ↔ ticket Jira | Les APK étaient construits en parallèle d'autres compilations : manque de mémoire, un APK de démo invalide détecté avant publication | Construire les APK un par un et comparer leurs empreintes avant publication (Mouadh) |
| L'heuristique locale a permis de démontrer la planification sans dépendre de l'IA | La Cloud Function Gemini n'était pas déployée (plan Blaze requis) et Gemini 2.5 Flash a été retiré par Google | Gemini branché via Firebase AI Logic (gratuit), modèle 3.8 Flash puis 3.5 Flash-Lite, heuristique en secours — fait en v1.1.0 (Mouadh) |
| Données de planification (GPS, zones, véhicules) saisies par l'admin et par un script de remplissage | Les tuiles CARTO exigent désormais une clé d'API : carte vide hors démo | Fond OpenStreetMap par défaut, CARTO activable avec une clé — fait en v1.1.1 (Jalila) |
| | Les tests utilisateurs (T11) n'ont pas encore été menés | T11 reporté au Sprint 3 : 5 testeurs sur le prototype Figma et l'APK (Nacim) |

Le Sprint 2 est clôturé dans Jira (9 stories terminées, 36 points) ; T11 (3 points) passe au Sprint 3.

## 8. Revue du Sprint 3 (clôturé le 02/12/2026)

**Objectif** : le chauffeur suit sa tournée et met à jour chaque arrêt, le magasin et la logistique suivent l'avancement en temps réel et sont notifiés ; l'application est recettée, packagée (version 1.0.0) et la soutenance est préparée.

| Indicateur | Valeur |
|---|---|
| Points engagés | 23 (20 + T11 reporté du Sprint 2) |
| Points terminés (DoD) | 20 (US11, US16, US17, US18, T17, T18, T19) |
| Vélocité | 20 points |
| Stories reportées | T11 (3 pts) : prototype Figma réalisé, tests utilisateurs non menés — remis au backlog. Limite connue : enregistrement des jetons FCM dans l'application (US18) |

Recette : [`07-recette.md`](07-recette.md) ; installation : [`08-installation.md`](08-installation.md) ; soutenance : [`09-soutenance.md`](09-soutenance.md).

**Script de démonstration (10 minutes, mode démo, mot de passe `demo123`)**

1. **US11** : *Fournisseur* (`fournisseur@retoulink.tn`) → « Demandes » : « À examiner · 2 », « 2 demandes » → magasin « Magasin Gabès Centre » → « 1 demande » → « Toutes » → « 5 demandes » → « Collectées » → « Aucune demande ».
2. **US16** : *Chauffeur* (`chauffeur@retoulink.tn`) → « Ma tournée » : collecte d'aujourd'hui, 4 arrêts (08:30, 09:05, 09:45, 10:25) avec adresse et colis, carte CARTO avec dépôt et arrêts numérotés. *Chauffeur 2* (`chauffeur2@retoulink.tn`) : « Aucune collecte attribuée ».
3. **US17** : arrêt 1 « Je suis arrivé » → « Collecté » (heure affichée, 1 / 4) ; arrêt 2 « Problème » sans commentaire → refusé, puis « Magasin fermé » ; arrêts 3 et 4 collectés → collecte « Terminée ».
4. **US17 / US18** : *Magasin* (`magasin@retoulink.tn`) → cloche « 2 » → « RET-0125 : Collectée » → détail : statut « Collectée », historique avec l'heure et le chauffeur.
5. **US17 / US18** : *Fournisseur* → cloche : « colis collectés », « problème signalé », « Tournée terminée » → onglet *Collectes* : badge « Terminée », 4 / 4 arrêts, problème de Chenini.
6. **US18** : décision du fournisseur sur RET-0145 → *Magasin Médenine* (`medenine@retoulink.tn`) : notification « RET-0145 : Validée » ; « Tout marquer comme lu ».
7. **T17 / T18** : `flutter analyze`, `flutter test`, `node --test` ; icône RetouLink sur le téléphone, version 1.0.0.

## 9. Modèle de rétrospective (à remplir après chaque revue)

**Sprint :** ____ **Date :** ____ **Participants :** ____

| Ce qui a bien fonctionné | Ce qui peut être amélioré | Actions pour le prochain sprint (responsable, échéance) |
|---|---|---|
| | | |
| | | |
| | | |

| Indicateur | Valeur |
|---|---|
| Points engagés | |
| Points terminés (DoD) | |
| Vélocité | |
| Stories reportées | |
| Retours de l'encadrante | |
