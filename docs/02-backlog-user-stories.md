# Product Backlog et User Stories — RetouLink

Source unique : [`backlog.json`](backlog.json) (synchronisé avec Jira, espace **RetouLink DevTeam**).

## 1. Priorisation MoSCoW

| MoSCoW | Priorité Jira | Règle appliquée |
|---|---|---|
| **Must** | Highest | Sans cette fonctionnalité, le cycle minimal « demande → décision » ne fonctionne pas. Livré au Sprint 1. |
| **Should** | High | Apporte la valeur principale du projet (IA, carte, chauffeur) mais dépend des Must. Sprints 2 et 3. |
| **Could** | Medium | Confort d'utilisation ; réalisé si la vélocité le permet. |
| **Won't** | Low | Hors périmètre de cette version, conservé pour une suite. |

**Justification :** la planification IA est le cœur différenciant du projet, mais elle n'a de sens que si des demandes **validées** existent déjà. Le Sprint 1 livre donc d'abord l'authentification par rôle, la création et la validation des demandes, et la création des comptes. L'IA, la carte et la gestion des ressources (véhicules, positions) arrivent au Sprint 2 ; le suivi chauffeur et les notifications au Sprint 3.

## 2. Epics

| ID | Epic |
|---|---|
| E0 | Cadrage, conception & gestion de projet |
| E1 | Authentification & contrôle d'accès |
| E2 | Gestion des demandes de retour (Magasin) |
| E3 | Validation des demandes (Fournisseur) |
| E4 | Planification & affectation par IA |
| E5 | Suivi des collectes (Chauffeur) |
| E6 | Administration des comptes & ressources |

## 3. Product Backlog — User Stories

| ID | Epic | User story | MoSCoW | Pts | Sprint | Responsable |
|---|---|---|---|---|---|---|
| US01 | E1 | Connexion par e-mail et mot de passe | Must | 3 | S1 | Shayma Othmeni |
| US02 | E1 | Redirection vers l'espace selon le rôle | Must | 3 | S1 | Shayma Othmeni |
| US03 | E1 | Déconnexion | Must | 1 | S1 | Shayma Othmeni |
| US05 | E2 | Créer une demande de retour | Must | 5 | S1 | Jalila Zagrouba |
| US06 | E2 | Consulter mes demandes et leur statut | Must | 3 | S1 | Jalila Zagrouba |
| US09 | E3 | Consulter les demandes à examiner | Must | 3 | S1 | Raouf Nafkha |
| US10 | E3 | Valider, refuser ou demander une correction | Must | 5 | S1 | Raouf Nafkha |
| US19 | E6 | Créer un compte utilisateur avec un rôle | Must | 5 | S1 | Mouadh Rejeb |
| US04 | E1 | Réinitialiser mon mot de passe | Should | 2 | S2 | Shayma Othmeni |
| US07 | E2 | Corriger une demande renvoyée | Should | 3 | S2 | Jalila Zagrouba |
| US08 | E2 | Voir le détail et l'historique d'une demande | Should | 2 | S2 | Nacim Rached |
| US12 | E4 | Regrouper les demandes validées en collectes à planifier | Should | 5 | S2 | Raouf Nafkha |
| US13 | E4 | Générer une proposition de planification par IA | Should | 8 | S2 | Mouadh Rejeb |
| US14 | E4 | Afficher le trajet sur une carte CARTO | Should | 5 | S2 | Jalila Zagrouba |
| US15 | E4 | Accepter, modifier ou refuser la proposition IA | Should | 5 | S2 | Raouf Nafkha |
| US20 | E6 | Modifier le rôle ou désactiver un compte | Should | 3 | S2 | Mouadh Rejeb |
| US21 | E6 | Gérer les véhicules, chauffeurs et adresses des magasins | Should | 3 | S2 | Abdelkader Guesmi |
| US16 | E5 | Consulter mes collectes attribuées | Should | 3 | S3 | Shayma Othmeni |
| US17 | E5 | Mettre à jour le statut d'une collecte | Should | 3 | S3 | Jalila Zagrouba |
| US18 | E5 | Notifications push des changements de statut | Could | 5 | S3 | Raouf Nafkha |
| US11 | E3 | Filtrer les demandes par statut et magasin | Could | 2 | S3 | Nacim Rached |
| US22 | E6 | Tableau de bord statistique des retours | Could (re-priorisée, ex-Won't) | 5 | S4 | — |

## 4. Tâches techniques et de gestion

| ID | Epic | Tâche | MoSCoW | Pts | Sprint | Responsable |
|---|---|---|---|---|---|---|
| T01 | E0 | Créer l'espace Jira RetouLink et inviter l'équipe | Must | 1 | S0 | Mouadh Rejeb |
| T02 | E0 | Attribuer les rôles Scrum (PO, Scrum Master, Dev Team) | Must | 1 | S0 | Abdelkader Guesmi |
| T03 | E0 | Brainstorming et pitch de l'idée du projet | Must | 2 | S0 | Abdelkader Guesmi |
| T04 | E0 | Rédiger le cahier des charges | Must | 3 | S0 | Abdelkader Guesmi |
| T05 | E0 | Rédiger les user stories et les prioriser (MoSCoW) | Must | 2 | S0 | Abdelkader Guesmi |
| T06 | E0 | Planning des sprints et Sprint Backlog dans Jira | Must | 2 | S0 | Mouadh Rejeb |
| T07 | E0 | Initialiser le dépôt Git | Must | 1 | S0 | Mouadh Rejeb |
| T08 | E0 | Diagrammes UML | Must | 3 | S0 | Shayma Othmeni |
| T09 | E0 | Choix technologiques et architecture | Must | 2 | S0 | Raouf Nafkha |
| T10 | E0 | Maquettes haute fidélité des écrans (7 écrans, 4 rôles) | Must | 5 | S0 | Jalila Zagrouba |
| T11 | E0 | Prototype interactif Figma et tests utilisateurs | Should | 3 | S4 (reporté depuis S0) | Nacim Rached |
| T12 | E0 | Initialiser le projet Flutter et l'architecture | Must | 2 | S1 | Mouadh Rejeb |
| T13 | E1 | Configurer Firebase (Auth, Firestore) et les règles de sécurité | Must | 3 | S1 | Shayma Othmeni |
| T14 | E0 | Définir le modèle de données Firestore et les données de démo | Must | 2 | S1 | Abdelkader Guesmi |
| T15 | E0 | Tests unitaires et tests de widgets du Sprint 1 | Must | 3 | S1 | Nacim Rached |
| T16 | E0 | Préparer la démo du Sprint 1 (Sprint Review du 12/11) | Must | 1 | S1 | Abdelkader Guesmi |
| T17 | E0 | Recette complète et correction des anomalies | Should | 3 | S3 | Nacim Rached |
| T18 | E0 | Packaging : APK de démonstration et guide d'installation | Should | 2 | S3 | Mouadh Rejeb |
| T19 | E0 | Préparer la soutenance et la démonstration finale | Must | 2 | S3 | Abdelkader Guesmi |

## 5. User stories détaillées et critères d'acceptation

### Sprint 1 — Must Have

**US01 — Connexion par e-mail et mot de passe** (Must, 3 pts)
*En tant qu'utilisateur, je veux me connecter avec mon e-mail et mon mot de passe afin d'accéder à mon espace.*
- Un e-mail ou un mot de passe invalide affiche un message clair.
- Un compte désactivé ne peut pas se connecter.
- La session reste ouverte au redémarrage de l'application.

**US02 — Redirection vers l'espace selon le rôle** (Must, 3 pts)
*En tant qu'utilisateur connecté, je veux arriver directement dans l'espace de mon rôle (Magasin, Fournisseur, Chauffeur, Admin) afin de ne voir que ce qui me concerne.*
- Chaque rôle a sa page d'accueil.
- Un utilisateur ne peut pas ouvrir les écrans d'un autre rôle.
- Les règles Firestore refusent l'accès aux données d'un autre rôle.

**US03 — Déconnexion** (Must, 1 pt)
*En tant qu'utilisateur, je veux me déconnecter afin de protéger mon compte sur un appareil partagé.*
- Le bouton de déconnexion ramène à l'écran de connexion.
- Les écrans protégés ne sont plus accessibles après déconnexion.

**US05 — Créer une demande de retour** (Must, 5 pts)
*En tant que magasin, je veux créer une demande de retour avec les produits, les quantités et le motif afin de renvoyer la marchandise au fournisseur.*
- Le magasin et la date de création sont remplis automatiquement.
- Au moins un produit avec une quantité > 0 et un motif est obligatoire.
- Le nombre de colis estimé est saisi.
- La demande est enregistrée avec le statut « En attente » et une référence RET-XXXX.

**US06 — Consulter mes demandes et leur statut** (Must, 3 pts)
*En tant que magasin, je veux voir la liste de mes demandes et leur statut afin de suivre leur avancement.*
- La liste est triée de la plus récente à la plus ancienne.
- Le statut est affiché avec un badge de couleur.
- La remarque du fournisseur est visible quand une correction est demandée.
- La liste se met à jour en temps réel.

**US09 — Consulter les demandes à examiner** (Must, 3 pts)
*En tant que fournisseur, je veux voir les demandes en attente et leur détail afin de les examiner.*
- Les demandes « En attente » apparaissent en premier.
- Le détail montre le magasin, la date, les produits, quantités, motifs et colis.

**US10 — Valider, refuser ou demander une correction** (Must, 5 pts)
*En tant que fournisseur, je veux valider, refuser ou demander la correction d'une demande afin de décider quels retours seront collectés.*
- Une remarque est obligatoire pour un refus ou une correction.
- Le statut passe à « Validée », « Refusée » ou « À corriger ».
- Seule une demande « En attente » peut être examinée.
- Le changement est enregistré dans l'historique de la demande.

**US19 — Créer un compte utilisateur avec un rôle** (Must, 5 pts)
*En tant qu'administrateur, je veux créer un compte et lui attribuer un rôle afin que chaque acteur accède à son espace.*
- Nom, e-mail, mot de passe provisoire et rôle sont obligatoires.
- Un compte Magasin est lié à un magasin.
- Le nouvel utilisateur apparaît dans la liste des utilisateurs.

### Sprint 2 — Should Have & IA (terminé le 26/11/2026)

**US04 — Réinitialiser mon mot de passe** (Should, 2 pts)
*En tant qu'utilisateur, je veux recevoir un lien de réinitialisation afin de récupérer l'accès à mon compte.*
- Un e-mail de réinitialisation est envoyé par Firebase Auth.
- Un message confirme l'envoi sans révéler si le compte existe.
- *Réalisé* : écran « Mot de passe oublié » ; `sendPasswordResetEmail` (Firebase), confirmation identique que le compte existe ou non ; envoi simulé en mode démo.

**US07 — Corriger une demande renvoyée** (Should, 3 pts)
*En tant que magasin, je veux modifier une demande « À corriger » puis la renvoyer afin qu'elle soit réexaminée.*
- Seules les demandes « À corriger » sont modifiables.
- Après envoi, le statut redevient « En attente ».
- *Réalisé* : bouton « Corriger et renvoyer » sur le détail, formulaire prérempli avec la remarque du fournisseur ; règle métier `decideResubmission` + règle Firestore (magasin, `correction` → `pending`).

**US08 — Voir le détail et l'historique d'une demande** (Should, 2 pts)
*En tant que magasin, je veux voir le détail et l'historique d'une demande afin de comprendre chaque décision.*
- Chaque changement de statut affiche sa date, son auteur et sa remarque.
- *Réalisé* : détail d'une demande côté magasin avec la frise de l'historique (widget partagé avec l'écran fournisseur).

**US12 — Regrouper les demandes validées en collectes à planifier** (Should, 5 pts)
*En tant que responsable logistique, je veux voir les demandes validées regroupées par zone afin de préparer les collectes.*
- Les demandes validées non planifiées sont listées par zone géographique.
- Le total de colis par groupe est affiché.
- *Réalisé* : onglet « Collectes » ; regroupement par zone du magasin (`groupByZone`), total de colis et nombre de magasins, groupes les plus chargés d'abord.

**US13 — Générer une proposition de planification par IA** (Should, 8 pts)
*En tant que responsable logistique, je veux que l'IA (Gemini 3.8 Flash) propose une date de collecte, un chauffeur, un véhicule et l'ordre des arrêts afin de réduire les trajets et remplir les véhicules.*
- L'appel IA passe par une Cloud Function (clé API jamais dans l'application).
- La proposition respecte la capacité du véhicule et la disponibilité du chauffeur.
- La réponse de l'IA est validée (format JSON) avant affichage.
- Le taux de remplissage estimé est affiché.
- *Réalisé* : `PlanningService` avec deux implémentations — Cloud Function `planCollection` (Gemini 3.8 Flash, sortie JSON structurée validée côté serveur puis dans l'application) et heuristique locale déterministe (mode démo et secours automatique). Disponibilité : chauffeur « disponible », véhicule actif, pas déjà affectés ce jour-là ; pas de collecte le dimanche.

**US14 — Afficher le trajet sur une carte CARTO** (Should, 5 pts)
*En tant que responsable logistique, je veux voir le trajet et les arrêts sur une carte afin de vérifier la proposition.*
- Fond de carte CARTO, dépôt et magasins numérotés.
- Distance et durée totales affichées.
- *Réalisé* : `flutter_map` + tuiles CARTO Voyager, attribution « © OpenStreetMap contributors © CARTO », dépôt et arrêts numérotés, tracé dépôt → arrêts → dépôt ; distance à vol d'oiseau (haversine) et durée estimée (50 km/h + 15 min par arrêt).

**US15 — Accepter, modifier ou refuser la proposition IA** (Should, 5 pts)
*En tant que responsable logistique, je veux accepter, modifier ou refuser la proposition de l'IA afin de garder la décision finale.*
- Accepter crée la collecte et passe les demandes à « Planifiée ».
- Modifier permet de changer date, chauffeur, véhicule et ordre des arrêts.
- Refuser renvoie les demandes dans la liste à planifier.
- *Réalisé* : acceptation transactionnelle (collection `collections`, demandes `approved` → `planned` avec historique) ; modification avec recalcul et contrôle de capacité ; refus sans écriture.

**US20 — Modifier le rôle ou désactiver un compte** (Should, 3 pts)
*En tant qu'administrateur, je veux modifier le rôle d'un compte ou le désactiver afin de gérer les départs et changements de poste.*
- Un compte désactivé ne peut plus se connecter.
- L'administrateur ne peut pas se désactiver lui-même.
- *Réalisé* : écran de modification d'un compte (rôle, magasin, actif) ; contrôle dans le domaine et dans les règles Firestore ; la session Firebase se ferme dès que le compte est désactivé.

**US21 — Gérer les véhicules, chauffeurs et adresses des magasins** (Should, 3 pts)
*En tant qu'administrateur, je veux enregistrer les véhicules (capacité en colis), les chauffeurs et la position des magasins afin que l'IA dispose des données de planification.*
- Un véhicule a une immatriculation et une capacité.
- Un magasin a une adresse et des coordonnées GPS.
- *Réalisé* : onglets « Flotte » (véhicules, chauffeurs : téléphone, disponibilité) et « Magasins » (adresse, zone, GPS, dépôt) ; données de démo de la région de Gabès.

### Sprint 3 — Chauffeur, stabilisation & packaging

**US16 — Consulter mes collectes attribuées** (Should, 3 pts)
*En tant que chauffeur, je veux voir mes collectes du jour avec l'itinéraire sur la carte afin d'organiser ma tournée.*
- Les arrêts sont affichés dans l'ordre avec l'heure prévue.
- Le trajet est visible sur la carte CARTO.
- *Réalisé* : espace Chauffeur « Ma tournée » : collecte du jour en tête, arrêts numérotés avec heure prévue, adresse et colis, trajet dépôt → arrêts → dépôt sur la carte CARTO, état vide ; collecte du jour de démonstration pour `chauffeur@retoulink.tn`.

**US17 — Mettre à jour le statut d'une collecte** (Should, 3 pts)
*En tant que chauffeur, je veux indiquer « Arrivé », « Collecté » ou « Problème » à chaque arrêt afin que tous suivent l'avancement en temps réel.*
- Le magasin et le fournisseur voient le nouveau statut immédiatement.
- Un problème exige un commentaire.
- *Réalisé* : « Je suis arrivé » → « Collecté », ou « Problème » avec commentaire obligatoire ; la collecte passe « En cours » puis « Terminée » ; la demande collectée passe « Collectée » avec une entrée d'historique ; avancement visible par le fournisseur (onglet Collectes) et le magasin (détail de la demande), en temps réel ; règles Firestore limitant le chauffeur à sa collecte.

**US18 — Notifications push des changements de statut** (Could, 5 pts)
*En tant qu'utilisateur, je veux être notifié quand une demande ou une collecte change de statut afin de réagir rapidement.*
- Notification via Firebase Cloud Messaging.
- Chaque rôle ne reçoit que les notifications qui le concernent.
- *Réalisé* : centre de notifications in-app (cloche avec nombre de non lues, liste, ouverture de la demande, tout marquer comme lu) alimenté par `notifications/{id}` à chaque changement de statut ; Cloud Function `sendPushOnNotification` pour le push FCM (plan Blaze). *Reste à faire* : enregistrement des jetons FCM dans l'application.

**US11 — Filtrer les demandes par statut et magasin** (Could, 2 pts)
*En tant que fournisseur, je veux filtrer les demandes par statut et par magasin afin de trouver rapidement une demande.*
- Filtres combinables.
- Le nombre de résultats est affiché.
- *Réalisé* : puces de statut + liste déroulante des magasins, combinables, compteur « N demandes ».

### Sprint 4 — Finalisation

**US22 — Tableau de bord statistique des retours** (Could, 5 pts — re-priorisée de Won't à Could par le Product Owner)
*En tant que fournisseur, je veux un tableau de bord (volumes, motifs, taux de remplissage) afin d'analyser les retours.*
- Onglet « Statistiques » réservé au fournisseur ; les autres rôles ne peuvent pas ouvrir l'écran.
- Période au choix : 30 jours, 90 jours ou tout l'historique (date de création des demandes).
- Indicateurs : demandes reçues, colis retournés, taux de validation, délai moyen de décision.
- Répartition des demandes par statut, des unités par motif (avec pourcentage) et des demandes par magasin.
- Collectes : nombre, taux de remplissage moyen (colis / capacité du véhicule), colis collectés, arrêts en problème.
- Valeurs affichées en texte (pas seulement en couleur) ; état vide quand la période ne contient aucune donnée.
- *Réalisé* : écran `/fournisseur/statistiques`, calculé dans l'application à partir des demandes et des collectes en temps réel (identique en démo et avec Firebase), barres dessinées sans bibliothèque de graphiques.

## 6. Charge par sprint (story points)

| Sprint | User stories | Tâches | Total |
|---|---|---|---|
| Sprint 0 – Cadrage & conception | — | 22 | **22** |
| Sprint 1 – Must Have | 28 | 14 | **42** |
| Sprint 2 – Should Have & IA | 36 | — | **36** |
| Sprint 3 – Chauffeur, stabilisation & packaging | 13 | 7 | **20** |
| Sprint 4 – Finalisation | 5 | 3 | **8** |

Vélocité mesurée (points des éléments terminés selon la Definition of Done) : **39 points** au Sprint 1 (T11 non terminé) et **36 points** au Sprint 2 (toutes les stories). La charge du Sprint 3 (20 points) reste en dessous de la vélocité observée. Au Sprint 4, le Product Owner re-priorise US22 de **Won't** à **Could** : le Sprint 4 (8 points avec T11) reste sous la vélocité observée. Les éléments **Could** sont les premiers retirés si la vélocité baisse.

## 7. Definition of Ready (DoR)

Une user story peut entrer dans un sprint si :
- elle est rédigée au format « En tant que… je veux… afin de… » ;
- ses critères d'acceptation sont écrits et compris par l'équipe ;
- elle est estimée en story points ;
- ses dépendances (données, maquette, API) sont identifiées ;
- la maquette de l'écran concerné existe ;
- elle tient dans un seul sprint (sinon, elle est découpée).

## 8. Definition of Done (DoD)

Une user story est terminée si :
- tous ses critères d'acceptation sont vérifiés sur un appareil ou un émulateur ;
- le code est sur une branche `feature/US-xx`, revu par au moins un autre membre et fusionné dans `develop` ;
- `flutter analyze` ne signale aucune erreur ;
- les tests unitaires ou de widget associés passent ;
- les règles Firestore couvrent les nouvelles données ;
- le ticket Jira est passé à « Terminé(e) » et la démo est possible en Sprint Review.
