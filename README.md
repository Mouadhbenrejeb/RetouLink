# RetouLink

Application mobile de gestion des retours fournisseur — Projet Personnel, Master 2 Ingénierie de Développement Mobile, ISG Gabès (encadrante : Mme Nadia Ghaibi).

Les magasins créent leurs demandes de retour, le fournisseur les valide, une IA (Gemini 3.8 Flash) propose la planification des collectes (date, chauffeur, véhicule, itinéraire routier réel sur la carte) et le chauffeur met à jour l'avancement en temps réel.

## Équipe et rôles Scrum

| Membre | Rôle |
|---|---|
| Abdelkader Guesmi | Product Owner |
| Mouadh Rejeb | Scrum Master + Développeur |
| Nacim Rached | Développeur / UX & tests |
| Raouf Nafkha | Développeur |
| Jalila Zagrouba | Développeuse |
| Shayma (Chaima) Othmeni | Développeuse|

Gestion agile : Jira (espace **RetouLink DevTeam**, projet `SCRUM`). Backlog de référence : [`docs/backlog.json`](docs/backlog.json). Documentation (cahier des charges, UML, choix techniques) : [`docs/`](docs/).

## Sprint 1 — contenu livré (Must Have)

| Story | Fonctionnalité |
|---|---|
| US01 | Connexion par e-mail et mot de passe (compte désactivé refusé, session conservée) |
| US02 | Redirection vers l'espace du rôle + garde de routes + règles Firestore |
| US03 | Déconnexion depuis chaque espace |
| US05 | Création d'une demande de retour (produits, quantités, motifs, colis, commentaire) → « En attente », référence `RET-XXXX` |
| US06 | Liste « Mes retours » en temps réel, compteurs, badges de statut, remarque du fournisseur |
| US09 | Liste des demandes pour le fournisseur, en attente d'abord, et détail |
| US10 | Valider / demander correction / refuser (remarque obligatoire sauf validation), historique |
| US19 | Création de compte par l'administrateur avec rôle (et magasin pour un compte Magasin) |
| T12–T15 | Architecture Flutter, Firebase (Auth, Firestore, règles), modèle de données, tests |

## Sprint 2 — contenu livré (Should Have & IA)

| Story | Fonctionnalité |
|---|---|
| US04 | Réinitialisation du mot de passe (confirmation neutre) |
| US07 | Corriger et renvoyer une demande « À corriger » |
| US08 | Détail et historique d'une demande côté magasin |
| US12 | Demandes validées regroupées par zone |
| US13 | Proposition de planification par IA (Gemini 3.8 Flash via Firebase AI Logic, ou Cloud Function) avec heuristique de secours |
| US14 | Trajet de la collecte sur la carte : itinéraire routier réel (OSRM), distance et durée par la route |
| US15 | Accepter, modifier ou refuser la proposition → collecte, demandes « Planifiée » |
| US20 | Modifier le rôle ou désactiver un compte |
| US21 | Véhicules, chauffeurs, magasins (zone, GPS) et dépôt |

## Sprint 3 — contenu livré (chauffeur, notifications, livraison)

| Story | Fonctionnalité |
|---|---|
| US11 | Filtres combinables du fournisseur : statut + magasin, nombre de résultats (« N demandes ») |
| US16 | Espace Chauffeur « Ma tournée » : collectes attribuées (aujourd'hui d'abord), arrêts dans l'ordre avec heure prévue, adresse et colis, itinéraire routier sur la carte |
| US17 | « Je suis arrivé » → « Collecté » ou « Problème » (commentaire obligatoire) ; collecte « En cours » puis « Terminée » ; demande « Collectée » avec historique ; suivi en temps réel par le magasin et la logistique |
| US18 | Centre de notifications (cloche, non lues, marquer comme lu) + Cloud Function de push FCM |
| T17 | Recette : [`docs/07-recette.md`](docs/07-recette.md) |
| T18 | Version 1.0.0+3, icône Android, guide d'installation [`docs/08-installation.md`](docs/08-installation.md) |
| T19 | Soutenance : [`docs/09-soutenance.md`](docs/09-soutenance.md) |

## Finalisation — onglets de navigation

| Écran | Fonctionnalité |
|---|---|
| Magasin › Suivi (`/magasin/suivi`) | Demandes en cours avec étapes « Créée → Examinée → Planifiée → Collectée », dernier changement, date de collecte ; demandes collectées depuis 14 jours |
| Profil (`/magasin/profil`, `/fournisseur/profil`, `/chauffeur/profil`) | Nom, initiales, e-mail, rôle, magasin, version, « Changer mon mot de passe » (lien de réinitialisation), déconnexion |
| Chauffeur › Planning (`/chauffeur/planning`) | Collectes à venir jour par jour puis terminées des 7 derniers jours ; une ligne ouvre « Ma tournée » sur cette collecte |
| Fournisseur › Statistiques (`/fournisseur/statistiques`, US22, Sprint 4) | Tableau de bord sur 30 jours, 90 jours ou tout l'historique : demandes reçues, colis retournés, taux de validation, délai moyen de décision, demandes par statut, motifs, magasins, collectes (remplissage moyen, colis collectés, problèmes) |

## Télécharger l'APK (Android)

La dernière version de démo est publiée dans les [Releases](https://github.com/Mouadhbenrejeb/RetouLink/releases) :
[RetouLink – Sprint 1](https://github.com/Mouadhbenrejeb/RetouLink/releases/tag/v0.1.0-sprint1) :

- `RetouLink-sprint1-firebase.apk` : connecté à Firebase (données réelles, comptes créés par l'administrateur) ;
- `RetouLink-sprint1.apk` : mode démo (données en mémoire, comptes `...@retoulink.tn` / `demo123`).

## Lancer l'application (mode démo)

Sans projet Firebase, l'application démarre automatiquement en **mode démo** : données en mémoire (magasins de la région de Gabès, demandes dans différents statuts), mises à jour en temps réel comme avec Firestore.

```bash
flutter pub get
flutter run -d chrome        # navigateur
flutter run                  # téléphone Android branché ou émulateur
```

Comptes de démo (mot de passe `demo123`, ils sont aussi proposés sur l'écran de connexion) :

| Rôle | E-mail |
|---|---|
| Magasin (Gabès Centre) | `magasin@retoulink.tn` |
| Magasin (Médenine Nord) | `medenine@retoulink.tn` |
| Fournisseur | `fournisseur@retoulink.tn` |
| Chauffeur | `chauffeur@retoulink.tn` |
| Administrateur | `admin@retoulink.tn` |

Pour forcer le mode démo même quand Firebase est configuré : `flutter run --dart-define=DEMO=true`.

Scénario de démo du Sprint 1 : connexion Magasin → nouvelle demande → déconnexion → connexion Fournisseur → ouverture de la demande → refus sans remarque (refusé) → validation → retour Magasin : statut « Validée ». Puis Admin → nouveau compte Magasin → connexion avec ce compte.

## Connecter Firebase

Le projet Firebase **`retoulink`** est créé et branché (`lib/firebase_options.dart`, Android + Web) :

- **Authentication** : fournisseur E-mail/Mot de passe activé.
- **Cloud Firestore** : base `(default)` en mode production, règles de `firestore.rules` publiées.
- **Magasins** : `stores/store-gabes` et `stores/store-medenine` créés (coordonnées GPS à compléter au Sprint 2).

Sur Android et Web, l'application utilise donc Firebase ; ailleurs (iOS, tests) elle reste en mode démo.
Pour forcer le mode démo : `flutter run --dart-define=DEMO=true`.

Premier administrateur (une seule fois) : créer l'utilisateur dans **Authentication → Utilisateurs → Ajouter un utilisateur**,
puis un document `users/{uid}` `{ name, email, role: "admin", active: true }` dans Firestore.
L'administrateur crée ensuite les autres comptes (magasins, fournisseur, chauffeurs) depuis l'application.

Après une modification de `firestore.rules`, la republier (console Firebase → Firestore → Règles, ou `firebase deploy --only firestore:rules`).

Modèle de données Firestore :

| Collection | Champs |
|---|---|
| `users/{uid}` | `name, email, role (store/supplier/driver/admin), storeId?, active` |
| `stores/{id}` | `name, address, lat, lng` |
| `returnRequests/{id}` | `ref, storeId, storeName, createdBy, createdAt, status, items[{productName, productRef, quantity, reason}], parcels, comment, supplierNote, history[{status, by, at, note}]` |
| `counters/returnRequests` | `last` (numéro de la dernière référence `RET-XXXX`) |
| `vehicles/{id}` | `plate, label, capacityParcels, active` |
| `settings/depot` | `name, address, lat, lng` |
| `collections/{id}` | `zone, day, date, driverId, driverName, vehicleId, vehiclePlate, vehicleCapacity, status (accepted/inProgress/done/cancelled), stops[{order, requestId, ref, storeId, storeName, lat, lng, parcels, plannedTime, requestedBy, status (toDo/arrived/collected/problem), arrivedAt, doneAt, comment}], requestIds, totalParcels, distanceKm, durationMin, source, depot, createdBy, createdByUid, createdAt, completedAt?` |
| `notifications/{id}` | `userId, title, body, requestId?, collectionId?, createdAt, read, createdBy` |

Statuts : `pending` (En attente), `approved` (Validée), `rejected` (Refusée), `correction` (À corriger), `planned` (Planifiée), `collected` (Collectée).

## Design et animations (v1.5.0)

Identité visuelle RetouLink 2.0, définie dans `lib/core/theme/app_theme.dart` et les widgets partagés :

- **Couleurs** : dégradé de marque nuit → indigo → violet (`#1E1B4B → #4338CA → #7C3AED`), accent cyan `#06B6D4`, fond `#F4F6FC`. Les badges de statut gardent un contraste ≥ 4,5:1.
- **Intro animée** au lancement (1,9 s) : le logo apparaît, le nom puis le slogan « Les retours fournisseurs, sans détour » ; fond de lancement Android de la même couleur (`res/values/colors.xml`). Widget `IntroOverlay` (`lib/core/widgets/brand.dart`).
- **Écran de connexion** : en-tête en dégradé avec une animation de route : une camionnette part du magasin et rejoint le dépôt, qui s'allume à l'arrivée (`RouteMotion`).
- **En-têtes** des espaces en dégradé aux coins arrondis, cartes à ombre douce, bouton principal en dégradé, filtre sélectionné en indigo.
- **Animations** (`lib/core/widgets/motion.dart`) : apparition en cascade des cartes (`FadeSlideIn`), compteurs qui défilent (`CountUpText`), barres de progression et de statistiques qui se remplissent, transitions de page en fondu.
- **Tournée du chauffeur** : carte héros en dégradé (date, arrêts, colis, départ, progression).

Toutes les animations sont finies (aucune boucle) : elles ne consomment rien une fois jouées et les tests restent déterministes (l'intro est désactivée dans les tests par `introEnabledProvider`).

## Planification par IA (US13)

- **Par défaut : Firebase AI Logic** (Gemini Developer API, plan gratuit Spark). L'application construit le prompt (identifiants, positions GPS, colis et capacités uniquement : aucun nom ni téléphone), impose un schéma JSON à Gemini et revérifie la réponse (date, chauffeur, véhicule, capacité) avant de l'afficher. Modèles essayés dans l'ordre : `gemini-3.8-flash`, puis `gemini-3.5-flash-lite` si le premier est surchargé ou hors quota.
- **Secours** : si Gemini ne répond pas (réseau, quota, surcharge) ou renvoie une proposition invalide, l'heuristique locale calcule la tournée et l'écran l'indique.
- **Option Cloud Function** : `flutter build apk --dart-define=AI_CLOUD_FUNCTION=true` utilise la fonction `planCollection` (`functions/`), qui garde la clé Gemini côté serveur ; elle nécessite le plan Blaze et un déploiement.
- **Console Firebase** : AI Logic activé (Gemini Developer API). App Check est en mode *surveillance* pour AI Logic jusqu'au 21/01/2027 (Firebase le réappliquera ensuite) : avant une publication sur le Play Store, intégrer App Check (Play Integrity) dans l'application.

## Carte (US14, US16)

CARTO exige désormais une clé d'API pour ses fonds de carte (sans clé, chaque tuile affiche « API KEY REQUIRED »). L'application utilise donc par défaut les tuiles **OpenStreetMap** (sans clé, mention « © OpenStreetMap contributors »). Avec un compte CARTO : `flutter build apk --dart-define=CARTO_API_KEY=<clé>` réactive le fond CARTO « Voyager ».

**Itinéraire routier (v1.4.0).** Le trajet n'est plus tracé à vol d'oiseau : la carte demande à **OSRM** (Open Source Routing Machine, routes d'OpenStreetMap, gratuit et sans clé) l'itinéraire réel dépôt → arrêts → dépôt et dessine la route que le chauffeur emprunte. Un encart indique « Par la route · 41,2 km · 1 h 03 ». Sans réseau ou si le service ne répond pas en 10 s, la carte revient au tracé à vol d'oiseau en pointillés (« À vol d'oiseau (sans réseau) »). Le serveur public `router.project-osrm.org` convient à la démonstration ; une instance OSRM auto-hébergée se configure avec `--dart-define=OSRM_URL=https://…`. Code : `lib/features/planning/domain/road_route.dart`, `lib/features/planning/data/osrm_routing.dart`, tests `test/domain/road_route_test.dart`.

## Notifications (US18)

- **Centre de notifications dans l'application** (cloche avec le nombre de non lues dans les espaces Magasin, Fournisseur et Chauffeur) : fonctionne sur le **plan gratuit Spark** et en mode démo. Les notifications sont des documents `notifications/{id}` `{ userId, title, body, requestId?, collectionId?, createdAt, read, createdBy }`, écrits par l'application au moment de chaque changement de statut (décision du fournisseur → magasin ; collecte acceptée → chauffeur et magasins ; arrêt collecté ou en problème, fin de tournée → magasin et logistique). Les règles Firestore ne laissent lire et marquer comme lues que ses propres notifications.
- **Push FCM** : la Cloud Function `sendPushOnNotification` (`functions/index.js`, déclencheur `onDocumentCreated`) envoie un push à chaque nouveau document, vers les jetons `users/{uid}.fcmTokens`, et retire les jetons invalides. Elle nécessite le **plan Blaze** et un déploiement (`firebase deploy --only functions`). L'application ne contient pas encore `firebase_messaging` : l'enregistrement des jetons d'appareil reste à brancher (la règle `users/{uid}` autorise déjà chacun à écrire ses propres `fcmTokens`).

## Architecture

Organisation par fonctionnalité, chacune découpée en `domain` (modèles et règles métier, sans Flutter), `data` (dépôts Firebase et démo) et `presentation` (écrans). État et injection : Riverpod ; navigation et gardes de rôle : go_router.

```
lib/
  main.dart                 choix Firebase / démo, ProviderScope
  app.dart                  MaterialApp.router
  firebase_options.dart     provisoire, remplacé par flutterfire configure
  core/
    providers.dart          dépôts injectés et flux temps réel
    router/app_router.dart  routes + garde de rôle (roleRedirect)
    theme/app_theme.dart    couleurs de la maquette, badges de statut
    widgets/                badges, bouton de déconnexion, etc.
    demo/demo_database.dart données de démonstration en mémoire
  features/
    auth/      connexion, rôles (AppUser, UserRole)
    returns/   demandes de retour (ReturnRequest, ReturnDraft)
    review/    décision du fournisseur (ReviewDecision, ReviewService)
    admin/     comptes et magasins (NewUserInput, Store)
    planning/  zones, planification IA / heuristique, collectes, carte et itinéraire routier (OSRM)
    driver/    tournée du chauffeur et mise à jour des arrêts (tour.dart)
    notifications/ centre de notifications (AppNotification)
test/
  domain/   règles métier et garde de rôle
  data/     dépôts de démo
  widget/   parcours complets par rôle
```

Chaque dépôt est une interface (`AuthRepository`, `ReturnsRepository`, `UserAdminRepository`, `ResourcesRepository`, `CollectionsRepository`, `NotificationsRepository`) avec une implémentation Firebase et une implémentation démo. Les écrans ne dépendent que des interfaces.

## Qualité

```bash
flutter analyze
flutter test                    # règles métier, dépôts de démo, parcours d'écrans
cd functions && node --test     # Cloud Functions (planification IA, push FCM)
```

Installation, configuration Firebase et déploiement : [`docs/08-installation.md`](docs/08-installation.md).

## Workflow Git

- `main` : versions validées en Sprint Review ; `develop` : intégration.
- Une branche par ticket Jira : `feature/SCRUM-<n>-description` (ex. `feature/SCRUM-12-creation-demande`).
- Messages de commit : `SCRUM-<n> type: description` (type = feat, fix, test, docs, refactor).
- Merge Request / Pull Request vers `develop` avec relecture par un autre membre ; `flutter analyze` et `flutter test` doivent passer.
- Ne jamais committer de secrets (clés API Gemini, comptes de service) : la clé Gemini restera côté Cloud Functions.
