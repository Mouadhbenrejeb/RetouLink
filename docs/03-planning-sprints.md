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

### Sprint 2 — 36 points
US04, US07, US08, US12, US13, US14, US15, US20, US21 (détail dans `02-backlog-user-stories.md`).

### Sprint 3 — 20 points
US16, US17, US18, US11, T17, T18, T19.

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

## 6. Modèle de rétrospective (à remplir après chaque revue)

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
