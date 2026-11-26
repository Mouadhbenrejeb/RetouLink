# Choix techniques et architecture — RetouLink

## 1. Synthèse

| Besoin | Choix | Alternatives écartées |
|---|---|---|
| Application mobile Android + iOS | **Flutter (Dart)** | React Native, Kotlin natif, Swift natif |
| Authentification et rôles | **Firebase Authentication** + rôle stocké dans `users/{uid}` | Back-end maison (JWT), Supabase |
| Données temps réel | **Cloud Firestore** | API REST + base SQL, Realtime Database |
| Logique serveur et appel IA | **Cloud Functions for Firebase** (Node.js / TypeScript) | Serveur Express hébergé, appel direct depuis l'app |
| Cartographie | **Fonds de carte CARTO** affichés avec **flutter_map** | Google Maps SDK, Mapbox |
| IA de planification | **Gemini 3.8 Flash** (API Gemini ou Vertex AI in Firebase) via Cloud Function | Algorithme d'optimisation seul, autre LLM |
| Gestion d'état | **Riverpod** | Provider, BLoC, setState |
| Navigation | **go_router** avec redirection selon le rôle | Navigator 1.0 |
| Gestion de projet | **Jira Software** (Scrum) | Trello |
| Versionnage | **Git + GitHub** | GitLab |
| Conception UX/UI | **Figma** (maquettes et prototype) | Adobe XD |

## 2. Justification des choix

### Flutter
- **Une seule base de code** pour Android et iOS (exigence ENF-09), rendu identique sur les deux plateformes.
- Intégration officielle avec Firebase (packages FlutterFire).
- Hot reload : itérations rapides, adapté à des sprints de deux semaines.
- **Écarté :** React Native (pont JavaScript, l'équipe est plus à l'aise avec Dart/Flutter vu en cours) ; Kotlin/Swift natifs (deux applications à maintenir, hors de portée en 3 sprints).

### Firebase (Auth, Firestore, Cloud Functions)
- **Authentication** : connexion e-mail/mot de passe, réinitialisation du mot de passe, sessions persistantes sans serveur à écrire.
- **Firestore** : écoute en temps réel (ENF-04), cache hors ligne (ENF-05), règles de sécurité par rôle (ENF-01).
- **Cloud Functions** : endroit sûr pour la clé API de l'IA, pour les opérations sensibles (création de comptes par l'administrateur avec l'Admin SDK) et pour la validation côté serveur.
- **Écarté :** un back-end maison demanderait d'écrire et d'héberger l'authentification, la synchronisation temps réel et le déploiement, ce qui consommerait une grande partie des sprints.

### CARTO + flutter_map
- CARTO fournit des fonds de carte clairs (ex. *Positron*) lisibles pour afficher des arrêts numérotés et un trajet.
- `flutter_map` affiche des tuiles raster de n'importe quel fournisseur, ajoute marqueurs et polylignes, et fonctionne sur Android et iOS.
- Le tracé routier (distance et durée) est calculé côté serveur avec un service de routage (ex. OSRM) ou, à défaut, estimé à vol d'oiseau ; ce choix sera confirmé au Sprint 2.
- **Écarté :** Google Maps (clé et facturation obligatoires, style moins neutre) ; Mapbox (quota et configuration plus lourds).
- Contrainte : respecter les conditions d'utilisation et l'attribution de CARTO et d'OpenStreetMap.

### Gemini 3.8 Flash pour la planification
- Modèle rapide et peu coûteux, capable de produire une **sortie JSON structurée** à partir d'un schéma.
- Bonne capacité à combiner des contraintes « souples » (créneau « matin uniquement », zone du chauffeur) que l'on aurait du mal à coder à la main.
- **Pourquoi la clé reste côté serveur :** une clé placée dans l'application peut être extraite de l'APK et utilisée par n'importe qui, aux frais du projet. La Cloud Function vérifie aussi que l'appelant a le rôle `supplier`.
- **Fiabilité :** l'IA n'a jamais le dernier mot.
  1. Le prompt fournit uniquement les données utiles (identifiants, positions GPS, colis, capacités, disponibilités), **sans données personnelles**.
  2. La réponse doit respecter un **schéma JSON** (date, driverId, vehicleId, ordre des arrêts, justification).
  3. La Cloud Function vérifie : identifiants existants, capacité du véhicule ≥ total des colis, chauffeur disponible à la date proposée.
  4. En cas d'échec (réponse invalide, délai > 20 s, quota) : **heuristique de secours** — premier véhicule dont la capacité suffit, chauffeur disponible de la zone, ordre des arrêts par plus proche voisin depuis le dépôt.
  5. Le responsable logistique accepte, modifie ou refuse (US15).

Exemple de schéma attendu :
```json
{
  "date": "2026-11-13",
  "startTime": "08:00",
  "driverId": "drv_karim",
  "vehicleId": "veh_35t_01",
  "stops": [
    {"order": 1, "requestId": "req_148", "plannedTime": "08:30"},
    {"order": 2, "requestId": "req_150", "plannedTime": "09:20"}
  ],
  "estimatedFillRate": 0.82,
  "rationale": "Regroupe 4 demandes de la zone Sud dans un seul véhicule."
}
```

## 3. Architecture générale

```mermaid
flowchart LR
    subgraph Mobile [Application Flutter — Android / iOS]
        UI[Écrans par rôle<br/>Magasin · Fournisseur · Chauffeur · Admin]
        State[Riverpod<br/>providers]
        Repo[Repositories<br/>interfaces]
        FB[Implémentation Firebase]
        Demo[Implémentation démo<br/>en mémoire]
        UI --> State --> Repo
        Repo --> FB
        Repo -.-> Demo
    end

    subgraph Firebase [Firebase]
        Auth[Authentication]
        FS[(Cloud Firestore<br/>+ règles de sécurité)]
        CF[Cloud Functions<br/>planCollection · createUser]
        FCM[Cloud Messaging<br/>Sprint 3]
    end

    Gemini[[Gemini 3.8 Flash]]
    Carto[[Tuiles CARTO]]
    Routing[[Service de routage<br/>Sprint 2]]

    FB --> Auth
    FB --> FS
    FB --> CF
    CF --> FS
    CF --> Gemini
    CF --> Routing
    CF --> FCM
    UI --> Carto
```

## 4. Architecture de l'application

Organisation **par fonctionnalité** (feature-first), chaque fonctionnalité séparant données, logique et interface :

```
lib/
├── main.dart                  # Démarrage : Firebase si configuré, sinon mode démo
├── app/
│   ├── router.dart            # go_router + redirection selon le rôle
│   └── theme.dart             # Couleurs, typographie, badges de statut
├── core/                      # Modèles partagés (AppUser, Role…), utilitaires
└── features/
    ├── auth/                  # US01–US03 : connexion, session, déconnexion
    ├── returns/               # US05–US06 : création et suivi des demandes
    ├── review/                # US09–US10 : examen par le fournisseur
    ├── admin/                 # US19 : comptes et rôles
    ├── planning/              # Sprint 2 : IA + carte
    └── driver/                # Sprint 3 : tournée chauffeur
        ├── data/              # Repository (interface + Firebase + démo)
        ├── domain/            # Modèles et règles métier (transitions de statut)
        └── presentation/      # Écrans et widgets
```

- **Repositories** : chaque fonctionnalité dépend d'une interface (ex. `ReturnRepository`). Deux implémentations : **Firebase** (production) et **en mémoire** (démo hors ligne et tests). On peut ainsi démontrer et tester l'application même sans projet Firebase configuré.
- **Riverpod** : injecte le bon repository et expose les flux temps réel aux écrans.
- **go_router** : une route racine par rôle (`/store`, `/supplier`, `/driver`, `/admin`) ; une redirection globale renvoie vers `/login` si l'utilisateur n'est pas connecté et vers l'espace de son rôle s'il tente d'ouvrir celui d'un autre (US02).
- **Domaine** : les règles de transition de statut (ex. une remarque obligatoire pour un refus) sont codées dans le modèle et testées unitairement, indépendamment de l'interface.

## 5. Principes des règles de sécurité Firestore

| Collection | Lecture | Écriture |
|---|---|---|
| `users/{uid}` | L'utilisateur lui-même ; l'admin | Admin uniquement (le rôle ne peut jamais être modifié par l'utilisateur) |
| `stores/{id}` | Tout utilisateur connecté et actif | Admin |
| `returnRequests/{id}` | Magasin : ses demandes (`storeId` = le sien) ; fournisseur : toutes ; chauffeur : celles de ses collectes | Magasin : création avec `status == pending` pour son magasin, modification seulement si `correction` ; fournisseur : changement de statut depuis `pending` |
| `vehicles`, `collections` | Fournisseur, admin ; chauffeur : ses collectes | Fournisseur, admin ; chauffeur : statut de ses arrêts |

Principes : **refus par défaut**, rôle lu dans `users/{uid}` (ou en *custom claim*), compte `active == false` sans accès, validation des champs et des transitions de statut dans les règles en plus de l'application.

## 6. Outils

| Outil | Usage |
|---|---|
| Jira Software | Backlog, epics, user stories, sprints, tableau, burndown (espace « RetouLink DevTeam ») |
| Git + GitHub | Dépôt d'équipe, branches `main` / `develop` / `feature/US-xx`, pull requests relues |
| Figma | Wireframes, maquettes haute fidélité, prototype interactif, tests utilisateurs |
| VS Code / Android Studio | Développement Flutter, émulateurs |
| Firebase Console + Emulator Suite | Configuration, tests locaux des règles et des fonctions |

## 7. Stratégie de test

| Niveau | Outil | Contenu |
|---|---|---|
| Unitaire | `flutter_test` | Règles métier : transitions de statut, validation du formulaire, génération de la référence. |
| Widget | `flutter_test` | Écran de connexion, liste des demandes, formulaire, actions du fournisseur — avec le repository en mémoire. |
| Règles de sécurité | Firebase Emulator + `@firebase/rules-unit-testing` | Un magasin ne lit pas les demandes d'un autre ; seul le fournisseur décide (Sprint 2). |
| Cloud Functions | Tests unitaires TypeScript | Validation du JSON de l'IA et heuristique de secours (Sprint 2). |
| Utilisabilité | Protocole `06-tests-utilisateurs.md` | 5 testeurs, tâches par rôle, questionnaire SUS. |
| Recette | Scénarios des critères d'acceptation | Avant chaque Sprint Review et en Sprint 3 (T17). |

Chaque pull request doit passer `flutter analyze` et `flutter test` avant fusion (Definition of Done).
