# Recette — RetouLink (Sprint 3, T17)

Responsable : Nacim Rached (UX & tests). Branche : `feature/T17-recette`.

## 1. Méthode

- **Tests automatisés** (type *auto*) : `flutter test` (règles métier `test/domain`, dépôts de démo `test/data`, parcours d'écrans `test/widget`) et `cd functions && node --test` (Cloud Functions). Le statut indiqué est le résultat réel de l'exécution du 25/11/2026 sur `develop` + `feature/T17-recette`.
- **Tests manuels** (type *manuel*) : à dérouler sur l'APK Android (mode démo puis mode Firebase) et dans le navigateur. Statut « à exécuter » tant qu'ils n'ont pas été joués ; le testeur remplace par « OK » ou « KO + n° d'anomalie ».
- Comptes de démo : `magasin@`, `medenine@`, `fournisseur@`, `chauffeur@`, `chauffeur2@`, `admin@retoulink.tn`, mot de passe `demo123`.

## 2. Résultats globaux (exécution automatique)

| Commande | Résultat |
|---|---|
| `flutter analyze` | No issues found! |
| `flutter test` | All tests passed! (134 tests) |
| `cd functions && node --test` | 9 tests, 9 pass, 0 fail |
| `flutter build web --dart-define=DEMO=true` | Build réussi (`build/web`) |
| `flutter analyze` (02/12/2026, `feature/suivi-profil-planning`) | No issues found! |
| `flutter test` (02/12/2026, `feature/suivi-profil-planning`) | All tests passed! (154 tests) |
| `flutter analyze` (02/12/2026, `feature/US22-tableau-de-bord`) | No issues found! |
| `flutter test` (02/12/2026, `feature/itineraire-routier`, v1.4.0) | All tests passed! (182 tests) |

## 3. Cas de test du Sprint 3

### US11 — Filtrer les demandes par statut et magasin (Could)

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-US11-01 | Fournisseur, filtre par défaut | « À examiner » : demandes en attente de tous les magasins, « 2 demandes » | auto (`sprint3_flow_test`) | Réussi |
| R-US11-02 | Choisir le magasin Gabès Centre puis « Toutes » | Seules les demandes de ce magasin, compteur mis à jour (« 1 demande », « 5 demandes ») | auto (`sprint3_flow_test`) | Réussi |
| R-US11-03 | Combinaison sans résultat (Gabès Centre + Collectées) | « Aucune demande » et message « Aucune demande ne correspond à ces filtres. » | auto (`sprint3_flow_test`) | Réussi |
| R-US11-04 | Règles de filtre (statut ET magasin, compteur, magasins sans doublon) | Filtres combinables, nombre de résultats exact | auto (`sprint3_rules_test`) | Réussi |
| R-US11-05 | Filtres sur un téléphone 360 dp | Puces et liste lisibles, cibles ≥ 48 dp, libellés accessibles | auto (`recette_sprint3_test`) | Réussi |
| R-US11-06 | Mode Firebase : filtres sur les vraies demandes | Mêmes résultats qu'en démo, mise à jour en temps réel | manuel | à exécuter |

### US16 — Consulter mes collectes attribuées

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-US16-01 | Chauffeur `chauffeur@` → « Ma tournée » | Collecte du jour en tête (« Aujourd'hui »), 4 arrêts dans l'ordre avec 08:30, 09:05, 09:45, 10:25 | auto (`sprint3_flow_test`) | Réussi |
| R-US16-02 | Détail d'un arrêt | Nom et adresse du magasin, référence, nombre de colis | auto (`sprint3_flow_test`) | Réussi |
| R-US16-03 | Carte | Dépôt + arrêts numérotés 1 à 4, tracé dépôt → arrêts → dépôt | auto (`sprint3_flow_test`) | Réussi |
| R-US16-09 | Itinéraire routier (v1.4.0) | Le tracé suit les routes (OSRM) ; encart « Par la route · km · min » ; carte recadrée sur tout l'itinéraire | auto (`road_route_test`) + manuel (web démo, 02/12/2026 : 41,2 km · 1 h 03) | Réussi |
| R-US16-10 | Itinéraire sans réseau | Tracé à vol d'oiseau en pointillés, encart « À vol d'oiseau (sans réseau) », aucune erreur | auto (`road_route_test`) | Réussi |
| R-US16-04 | Chauffeur sans collecte (`chauffeur2@`) | État vide « Aucune collecte attribuée » | auto (`sprint3_flow_test`) | Réussi |
| R-US16-05 | Tri : aujourd'hui, puis à venir, puis en retard ; collectes d'un autre chauffeur, annulées exclues | Ordre attendu | auto (`sprint3_rules_test`) | Réussi |
| R-US16-06 | Le chauffeur ne reçoit que ses collectes | Flux filtré sur `driverId` | auto (`sprint3_repositories_test`) | Réussi |
| R-US16-07 | Mode Firebase : collecte acceptée par la logistique pour un chauffeur réel | Visible dans « Ma tournée » du chauffeur, invisible pour un autre chauffeur | manuel | à exécuter |
| R-US16-08 | Tuiles de la carte sur l'APK (réseau mobile) | Fond OpenStreetMap affiché, itinéraire routier tracé | manuel | à exécuter |

### US17 — Mettre à jour le statut d'une collecte

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-US17-01 | « Je suis arrivé » puis « Collecté » sur l'arrêt 1 | Badges « Arrivé » puis « Collecté » avec l'heure, demande RET-0125 « Collectée », collecte « En cours » | auto (`sprint3_flow_test`) | Réussi |
| R-US17-02 | « Problème » sans commentaire | Refusé, message « Un commentaire est obligatoire… » | auto (`sprint3_flow_test`, `sprint3_rules_test`) | Réussi |
| R-US17-03 | « Problème » avec commentaire | Arrêt « Problème », commentaire affiché, demande reste « Planifiée » | auto (`sprint3_flow_test`) | Réussi |
| R-US17-04 | Tous les arrêts collectés ou en problème | Collecte « Terminée », 4 / 4 arrêts terminés | auto (`sprint3_flow_test`, `sprint3_repositories_test`) | Réussi |
| R-US17-05 | Magasin : détail de RET-0125 | Statut « Collectée », entrée d'historique « Karim B. · date · heure » | auto (`sprint3_flow_test`) | Réussi |
| R-US17-06 | Fournisseur : onglet Collectes | Avancement « 0/4 arrêts » puis détail avec états des arrêts et 4 / 4 terminés | auto (`sprint3_flow_test`) | Réussi |
| R-US17-07 | Transitions interdites (collecter sans arrivée, arrêt terminé, collecte terminée, autre chauffeur, autre rôle) | Refusées | auto (`sprint3_rules_test`, `sprint3_repositories_test`) | Réussi |
| R-US17-08 | Mode Firebase : deux téléphones (chauffeur + magasin) | Le magasin voit « Collectée » sans recharger | manuel | à exécuter |
| R-US17-09 | Règles Firestore : un chauffeur tente de modifier la collecte d'un autre chauffeur ou une demande hors de sa collecte | Écriture refusée (`PERMISSION_DENIED`) | manuel (émulateur ou console Rules Playground) | à exécuter |

### US18 — Notifications (Could)

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-US18-01 | Magasin : cloche | Pastille « 1 », info-bulle « Notifications, 1 non lue » | auto (`notifications_flow_test`) | Réussi |
| R-US18-02 | Ouvrir une notification | Marquée lue, ouverture du détail de la demande, pastille disparue | auto (`notifications_flow_test`) | Réussi |
| R-US18-03 | « Tout marquer comme lu » (chauffeur) | Plus aucune non lue | auto (`notifications_flow_test`) | Réussi |
| R-US18-04 | Arrêt collecté | Magasin : « RET-0125 : Collectée » ; logistique : « Magasin Gabès Centre : colis collectés » | auto (`notifications_flow_test`, `notifications_repository_test`) | Réussi |
| R-US18-05 | Décision du fournisseur | Seul le magasin auteur est notifié | auto (`notifications_test`, `notifications_repository_test`) | Réussi |
| R-US18-06 | Collecte acceptée | Chauffeur et magasins concernés notifiés ; l'auteur ne se notifie pas | auto (`notifications_test`) | Réussi |
| R-US18-07 | Chaque utilisateur ne voit que ses notifications | Flux filtré sur `userId` | auto (`notifications_repository_test`) | Réussi |
| R-US18-08 | Message push FCM (Cloud Function) | Titre/texte tronqués, liens vers la demande, jetons invalides retirés, rien sans jeton | auto (`functions/notifications.test.js`) | Réussi |
| R-US18-09 | Push reçu sur un téléphone (plan Blaze, fonction déployée, jeton enregistré) | Notification système à la décision du fournisseur | manuel | à exécuter (enregistrement du jeton FCM non intégré à l'application, voir §5) |
| R-US18-10 | Règles Firestore : lire la notification d'un autre utilisateur | Refusé | manuel | à exécuter |

### Accessibilité et petits écrans (T17)

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-T17-01 | Tournée du chauffeur sur un téléphone 360 × 780 dp | Pas de débordement, boutons ≥ 48 dp, cibles libellées (guidelines Flutter) | auto (`recette_sprint3_test`) | Réussi |
| R-T17-02 | Boîte « Problème » sur téléphone | Champ visible, annulation possible | auto (`recette_sprint3_test`) | Réussi |
| R-T17-03 | Lecteur d'écran (TalkBack) sur « Ma tournée » | Cloche, boutons d'arrêt et avancement annoncés | manuel | à exécuter |

### Finalisation — onglets Suivi, Profil et Planning

Branche `feature/suivi-profil-planning` : les onglets qui affichaient « Disponible au prochain sprint » ouvrent désormais un écran réel. Tests : `test/widget/suivi_profil_planning_test.dart` (écrans, mode démo) et `test/domain/suivi_planning_test.dart` (règles). Exécution du 02/12/2026.

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-FIN-01 | Magasin `magasin@` → onglet « Suivi » | Demandes en cours RET-0148, RET-0146, RET-0141, RET-0125 (pas la refusée RET-0132), chacune avec le suivi « Créée → Examinée → Planifiée → Collectée » et l'étape courante mise en avant | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-02 | Demande à corriger dans le suivi | Étape « Examinée » signalée « À corriger », dernier changement (date, auteur) et remarque du fournisseur | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-03 | Demande planifiée dans le suivi | Encadré de collecte (date, chauffeur, véhicule) tiré de l'historique | auto (`suivi_profil_planning_test`, `suivi_planning_test`) | Réussi |
| R-FIN-04 | Toucher une demande du suivi | Ouverture du détail de la demande, retour au suivi | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-05 | Demande collectée il y a 2 jours, aucune en cours | État vide « Aucune demande en cours » et section « Récemment collectées » (14 jours) | auto (`suivi_profil_planning_test`, `suivi_planning_test`) | Réussi |
| R-FIN-06 | Profil du magasin | Nom, initiales « MG », e-mail, badge « Magasin », magasin rattaché, version 1.1.2, onglet « Profil » sélectionné | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-07 | « Changer mon mot de passe » depuis le profil | Lien de réinitialisation envoyé, confirmation affichée avec l'adresse | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-08 | Profil du fournisseur puis du chauffeur | Rôle correct, pas de magasin, barre de navigation du rôle ; « Se déconnecter » ramène à la connexion | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-09 | Chauffeur `chauffeur@` → onglet « Planning » | Collecte `col-today` sous « Aujourd'hui », « 4 arrêts · 8 colis », badge « Planifiée » ; la ligne ouvre « Ma tournée » | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-10 | Collecte du lendemain dans le planning | Listée après celle du jour sous « Demain » ; la toucher ouvre « Ma tournée » sur cette collecte (« Prochaine collecte ») | auto (`suivi_profil_planning_test`) | Réussi |
| R-FIN-11 | Planning : collectes terminées depuis plus de 7 jours, chauffeur sans collecte | Exclues ; état vide « Aucune collecte planifiée » | auto (`suivi_planning_test`, `suivi_profil_planning_test`) | Réussi |
| R-FIN-12 | Tous les onglets de chaque rôle (magasin, fournisseur, chauffeur, admin) | Chaque onglet ouvre son écran, aucun message « prochain sprint » ; routes autorisées par la garde de rôle | auto (`suivi_profil_planning_test`, `suivi_planning_test`) | Réussi |
| R-FIN-13 | Mode Firebase : suivi du magasin et réinitialisation du mot de passe depuis le profil | Mise à jour en temps réel ; e-mail de réinitialisation reçu | manuel | à exécuter |

### Sprint 4 — US22 Tableau de bord statistique des retours (Could)

Branche `feature/US22-tableau-de-bord`. Tests : `test/domain/return_stats_test.dart` (calculs, dates fixes) et `test/widget/statistiques_test.dart` (écran, mode démo). Exécution automatique du 02/12/2026 : 20 tests, tous réussis. Base de démo : 18 demandes sur 30 jours, 23 sur 90 jours, 26 au total.

| ID | Scénario | Résultat attendu | Type | Statut |
|---|---|---|---|---|
| R-US22-01 | Fournisseur → onglet « Statistiques » | Titre « Statistiques », indicateurs (demandes reçues, colis retournés, taux de validation, délai moyen de décision) et sections « Demandes par statut », « Motifs de retour », « Retours par magasin », « Collectes » | auto (`statistiques_test`) | Réussi |
| R-US22-02 | Puces « 30 jours » (par défaut), « 90 jours », « Tout » | Le nombre de demandes reçues suit la période ; « Tout » > « 30 jours » sur la base de démo | auto (`statistiques_test`, `return_stats_test`) | Réussi |
| R-US22-03 | Filtre de période sur la date de création (bornes 30 / 31 / 90 jours) | Demande créée il y a 30 jours incluse, 31 jours exclue de « 30 jours » | auto (`return_stats_test`) | Réussi |
| R-US22-04 | Taux de validation | (validées + planifiées + collectées) / demandes examinées ; « — » si aucune n'est examinée | auto (`return_stats_test`) | Réussi |
| R-US22-05 | Délai moyen de décision | De « En attente » à la première décision de l'historique, affiché en min, h ou j | auto (`return_stats_test`) | Réussi |
| R-US22-06 | Motifs de retour | Unités par motif (Date courte, Produit endommagé, Erreur de livraison, Invendu) et pourcentages | auto (`return_stats_test`) | Réussi |
| R-US22-07 | Retours par magasin | Classement par nombre de demandes puis de colis, 5 premiers magasins | auto (`return_stats_test`) | Réussi |
| R-US22-08 | Collectes | Nombre (hors annulées), remplissage moyen colis / capacité (véhicule sans capacité exclu), colis collectés, arrêts en problème | auto (`return_stats_test`) | Réussi |
| R-US22-09 | Nouvelle demande pendant que l'écran est ouvert | Indicateurs mis à jour sans recharger | auto (`statistiques_test`) | Réussi |
| R-US22-10 | Aucune donnée sur la période | État vide « Aucune donnée sur la période », pas de section | auto (`statistiques_test`, `return_stats_test`) | Réussi |
| R-US22-11 | Téléphone 360 × 780 dp | 4 onglets visibles, libellés dans leur onglet, onglets et puces ≥ 48 dp, pas de débordement | auto (`statistiques_test`) | Réussi |
| R-US22-12 | Magasin, chauffeur, administrateur | Pas d'onglet « Statistiques » ; `/fournisseur/statistiques` redirige vers l'espace du rôle | auto (`statistiques_test`) | Réussi |
| R-US22-13 | Mode Firebase : tableau de bord sur les vraies demandes et collectes | Mêmes calculs qu'en démo, mise à jour en temps réel | manuel | à exécuter |
| R-US22-14 | Lecteur d'écran (TalkBack) sur « Statistiques » | Titres de section annoncés comme en-têtes, chaque barre lue « libellé : valeur » | manuel | à exécuter |

## 4. Non-régression (Sprints 1 et 2)

Tous les tests automatisés des Sprints 1 et 2 passent après les modifications du Sprint 3 (connexion et rôles US01–US03, demandes US05–US08, examen US09–US10, comptes US19–US21, regroupement, IA, carte et validation US12–US15) : voir `test/domain/domain_rules_test.dart`, `test/domain/planning_test.dart`, `test/data/*`, `test/widget/app_flow_test.dart`, `test/widget/sprint2_flow_test.dart`. Les tests du Sprint 2 qui supposaient une base sans collecte ont été adaptés à la collecte du jour ajoutée aux données de démonstration (`demoTourId`).

| ID | Scénario | Type | Statut |
|---|---|---|---|
| R-NR-01 | Scénario de démo du Sprint 1 sur l'APK Firebase | manuel | à exécuter |
| R-NR-02 | Scénario de démo du Sprint 2 (proposition IA Gemini en mode Firebase) | manuel | à exécuter |

## 5. Anomalies relevées pendant la recette

| N° | Description | Gravité | Correction | Statut |
|---|---|---|---|---|
| A-01 | Sur le web, la molette au-dessus de la carte zoomait la carte au lieu de faire défiler « Ma tournée » | Mineure | Zoom à la molette désactivé sur `RouteMap` (le pincement reste) | Corrigée (`feature/T17-recette`) |
| A-02 | Message push : lien web relatif (`/`) refusé par FCM (lien HTTPS exigé) et canal Android inexistant | Majeure (push non délivré) | Options retirées du message ; test ajouté | Corrigée avant déploiement (`feature/T17-recette`) |
| A-03 | Une collecte terminée disparaissait de l'onglet Collectes du fournisseur | Mineure | Les collectes du jour terminées restent listées avec leur badge | Corrigée (`feature/US17-statut-collecte`) |
| A-04 | Tuiles CARTO : « API KEY REQUIRED » sur toutes les plateformes (CARTO exige désormais une clé d'API pour ses fonds de carte) | Bloquante (carte vide) | Fond OpenStreetMap par défaut ; CARTO réactivable avec `--dart-define=CARTO_API_KEY=…` (test `map_tiles_test.dart`) | Résolue (v1.1.1) |
| A-06 | Le trajet était tracé à vol d'oiseau (lignes droites entre les arrêts), peu réaliste pour le chauffeur | Mineure | Itinéraire routier réel via OSRM, repli à vol d'oiseau hors ligne ; libellé « Estimation du plan … arrêts compris » sous la carte | Corrigée (v1.4.0, `feature/itineraire-routier`) |
| A-05 | L'application n'enregistre pas encore de jeton FCM (`firebase_messaging` non intégré) : la Cloud Function n'a aucun appareil à notifier | Limite connue | Centre de notifications in-app opérationnel ; intégration du jeton à planifier | Ouverte |
