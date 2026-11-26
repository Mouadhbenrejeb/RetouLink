# Conception UML — RetouLink

Les diagrammes sont écrits en **Mermaid** : ils s'affichent directement sur GitHub/GitLab et dans VS Code (extension Markdown Preview Mermaid). Mermaid n'ayant pas de diagramme de cas d'utilisation natif, celui-ci est représenté par un organigramme (acteurs à gauche, cas d'utilisation en ovale dans le cadre du système).

## 1. Diagramme de cas d'utilisation

```mermaid
flowchart LR
    Magasin([Acteur : Magasin])
    Fournisseur([Acteur : Fournisseur /<br/>Responsable logistique])
    Chauffeur([Acteur : Chauffeur])
    Admin([Acteur : Administrateur])
    IA[[Système externe :<br/>IA Gemini 3.8 Flash]]

    subgraph RetouLink [Système RetouLink]
        UC0((S'authentifier))
        UC1((Créer une demande<br/>de retour))
        UC2((Consulter ses demandes<br/>et leur statut))
        UC3((Corriger une demande))
        UC4((Examiner une demande))
        UC5((Valider / refuser /<br/>demander correction))
        UC6((Regrouper les demandes<br/>validées))
        UC7((Générer une proposition<br/>de planification))
        UC8((Vérifier la proposition :<br/>accepter / modifier / refuser))
        UC9((Voir le trajet sur la carte))
        UC10((Consulter ses collectes))
        UC11((Mettre à jour le statut<br/>d'une collecte))
        UC12((Gérer les comptes<br/>et les rôles))
        UC13((Gérer véhicules, chauffeurs,<br/>magasins))
    end

    Magasin --- UC0
    Magasin --- UC1
    Magasin --- UC2
    Magasin --- UC3
    Fournisseur --- UC0
    Fournisseur --- UC4
    Fournisseur --- UC5
    Fournisseur --- UC6
    Fournisseur --- UC8
    Fournisseur --- UC9
    Chauffeur --- UC0
    Chauffeur --- UC10
    Chauffeur --- UC11
    Admin --- UC0
    Admin --- UC12
    Admin --- UC13

    UC5 -. "&lt;&lt;include&gt;&gt;" .-> UC4
    UC8 -. "&lt;&lt;include&gt;&gt;" .-> UC7
    UC8 -. "&lt;&lt;include&gt;&gt;" .-> UC9
    UC7 -. "&lt;&lt;include&gt;&gt;" .-> UC6
    UC10 -. "&lt;&lt;include&gt;&gt;" .-> UC9
    UC7 --- IA
```

| Acteur | Cas d'utilisation principaux |
|---|---|
| Magasin | S'authentifier, créer / consulter / corriger une demande |
| Fournisseur | Examiner, décider, regrouper, vérifier la proposition IA, voir la carte |
| Chauffeur | Consulter ses collectes, mettre à jour leur statut |
| Administrateur | Gérer les comptes, les rôles et les ressources |
| IA Gemini (externe) | Produire la proposition de planification |

## 2. Diagramme de classes

Le modèle correspond aux collections Firestore : `users`, `stores`, `returnRequests` (avec `items` et `history` en listes imbriquées), `vehicles`, `collections`. Un chauffeur est un `User` de rôle `driver` complété par un profil `Driver`.

```mermaid
classDiagram
    direction LR

    class Role {
        <<enumeration>>
        store
        supplier
        driver
        admin
    }

    class ReturnStatus {
        <<enumeration>>
        pending
        correction
        rejected
        approved
        planned
        collected
    }

    class CollectionStatus {
        <<enumeration>>
        proposed
        accepted
        inProgress
        done
        cancelled
    }

    class StopStatus {
        <<enumeration>>
        toDo
        arrived
        collected
        problem
    }

    class User {
        +String uid
        +String name
        +String email
        +Role role
        +String? storeId
        +bool active
    }

    class Store {
        +String id
        +String name
        +String address
        +double lat
        +double lng
    }

    class ReturnRequest {
        +String id
        +String ref
        +String storeId
        +String storeName
        +String createdBy
        +DateTime createdAt
        +ReturnStatus status
        +int parcels
        +String? comment
        +String? supplierNote
        +approve(by, note)
        +reject(by, note)
        +askCorrection(by, note)
        +resubmit(by)
    }

    class ReturnItem {
        +String productName
        +String productRef
        +int quantity
        +String reason
    }

    class StatusChange {
        +ReturnStatus status
        +String by
        +DateTime at
        +String? note
    }

    class Vehicle {
        +String id
        +String plate
        +String type
        +int capacityParcels
        +bool available
    }

    class Driver {
        +String uid
        +String zone
        +List~String~ availableDays
    }

    class Collection {
        +String id
        +DateTime date
        +String driverId
        +String vehicleId
        +CollectionStatus status
        +double distanceKm
        +int durationMin
        +double fillRate
        +String source
        +String? rationale
    }

    class Stop {
        +int order
        +String requestId
        +String storeId
        +DateTime plannedAt
        +StopStatus status
        +String? note
    }

    User "1" --> "1" Role
    User "0..*" --> "0..1" Store : rattaché à
    Store "1" --> "0..*" ReturnRequest : émet
    User "1" --> "0..*" ReturnRequest : crée
    ReturnRequest "1" *-- "1..*" ReturnItem : contient
    ReturnRequest "1" *-- "1..*" StatusChange : historique
    ReturnRequest "1" --> "1" ReturnStatus
    Driver "1" --> "1" User : profil de
    Collection "1" *-- "1..*" Stop : arrêts ordonnés
    Collection "0..*" --> "1" Driver : affecté à
    Collection "0..*" --> "1" Vehicle : utilise
    Stop "1" --> "1" ReturnRequest : collecte
    Collection "1" --> "1" CollectionStatus
    Stop "1" --> "1" StopStatus
```

**Règles métier portées par `ReturnRequest`**
- `approve`, `reject`, `askCorrection` ne sont possibles que si `status == pending` ; `reject` et `askCorrection` exigent une remarque.
- `resubmit` n'est possible que si `status == correction` et repasse la demande à `pending`.
- Chaque transition ajoute un `StatusChange` à l'historique.
- Le statut « En cours de collecte » est porté par la `Collection` (`inProgress`) ; la demande passe à `collected` quand son `Stop` est `collected`.

## 3. Diagrammes de séquence

### 3.1 Création d'une demande de retour (US05)

```mermaid
sequenceDiagram
    actor M as Magasin
    participant App as App Flutter
    participant Auth as Firebase Auth
    participant DB as Cloud Firestore

    M->>App: Ouvre « Nouvelle demande »
    App->>Auth: Utilisateur courant (uid)
    Auth-->>App: uid, jeton
    App->>DB: Lire users/{uid} (storeId, storeName)
    DB-->>App: Profil magasin
    M->>App: Saisit produits, quantités, motifs, colis
    M->>App: Appuie sur « Envoyer la demande »
    App->>App: Valider le formulaire (≥ 1 produit, quantité > 0, motif)
    alt Formulaire invalide
        App-->>M: Messages d'erreur sur les champs
    else Formulaire valide
        App->>DB: add returnRequests {ref, storeId, items, parcels, status: pending, history:[pending]}
        Note over DB: Règles : role == store<br/>et storeId == celui du profil
        DB-->>App: id du document
        App-->>M: Confirmation + référence RET-XXXX
        DB-->>App: Flux temps réel : la demande apparaît dans « Mes retours »
    end
```

### 3.2 Validation par le fournisseur (US09–US10)

```mermaid
sequenceDiagram
    actor F as Fournisseur
    participant App as App Flutter
    participant DB as Cloud Firestore
    actor M as Magasin

    F->>App: Ouvre « Demandes à examiner »
    App->>DB: Écouter returnRequests (status == pending en premier)
    DB-->>App: Liste en temps réel
    F->>App: Ouvre RET-0148
    F->>App: Choisit une décision (+ remarque)
    alt Refus ou correction sans remarque
        App-->>F: « Une remarque est obligatoire »
    else Décision valide
        App->>DB: Transaction : relire le statut
        alt Statut ≠ pending (déjà traité)
            DB-->>App: Conflit
            App-->>F: « Demande déjà examinée »
        else
            App->>DB: update status, supplierNote, history += {status, by, at, note}
            DB-->>App: OK
            App-->>F: Retour à la liste
            DB-->>M: Flux temps réel : nouveau statut + remarque
        end
    end
```

### 3.3 Génération et vérification de la proposition IA (US12–US15)

```mermaid
sequenceDiagram
    actor F as Responsable logistique
    participant App as App Flutter
    participant CF as Cloud Function planCollection
    participant DB as Cloud Firestore
    participant G as Gemini 3.8 Flash

    F->>App: Sélectionne un groupe de demandes validées
    App->>CF: planCollection(requestIds) (jeton Firebase)
    CF->>CF: Vérifier le rôle supplier
    CF->>DB: Lire demandes, magasins (GPS), véhicules, chauffeurs
    DB-->>CF: Données
    CF->>G: Prompt + données anonymisées + schéma JSON attendu
    G-->>CF: Proposition JSON (date, chauffeur, véhicule, ordre, justification)
    CF->>CF: Valider le schéma, la capacité, la disponibilité
    alt Réponse invalide ou délai dépassé
        CF->>CF: Heuristique de secours (plus proche voisin + premier véhicule suffisant)
    end
    CF->>DB: Créer collections/{id} status: proposed
    CF-->>App: Proposition
    App-->>F: Carte CARTO + date, chauffeur, véhicule, remplissage
    alt Accepter
        F->>App: Accepter
        App->>DB: collection → accepted ; demandes → planned
    else Modifier
        F->>App: Change date / chauffeur / véhicule / ordre
        App->>DB: collection modifiée → accepted (source: manuel) ; demandes → planned
    else Refuser
        F->>App: Refuser
        App->>DB: collection → cancelled ; demandes restent approved
    end
```

### 3.4 Mise à jour du statut par le chauffeur (US16–US17)

```mermaid
sequenceDiagram
    actor C as Chauffeur
    participant App as App Flutter
    participant DB as Cloud Firestore
    actor M as Magasin
    actor F as Fournisseur

    C->>App: Ouvre « Ma tournée »
    App->>DB: Écouter collections (driverId == uid, date == aujourd'hui)
    DB-->>App: Collection + arrêts ordonnés
    App-->>C: Carte CARTO + arrêt en cours
    C->>App: « Je suis arrivé »
    App->>DB: stop.status = arrived ; collection.status = inProgress
    C->>App: « Marquer comme collecté »
    App->>DB: stop.status = collected ; returnRequest.status = collected (+ historique)
    DB-->>M: Statut « Collectée » en temps réel
    DB-->>F: Avancement de la tournée en temps réel
    opt Problème
        C->>App: « Signaler un problème » + commentaire
        App->>DB: stop.status = problem, note
        DB-->>F: Alerte problème
    end
```

## 4. Diagramme d'activités — déroulement complet d'une opération

```mermaid
flowchart TD
    A([Début]) --> B[Magasin : créer la demande]
    B --> C[Statut : En attente]
    C --> D{Fournisseur : décision}
    D -- Refuser --> E[Statut : Refusée]
    E --> Z1([Fin])
    D -- Demander correction --> F[Statut : À corriger]
    F --> G[Magasin : corriger et renvoyer]
    G --> C
    D -- Valider --> H[Statut : Validée]
    H --> I[Regrouper avec les autres demandes validées de la zone]
    I --> J[IA : proposer date, chauffeur, véhicule, trajet]
    J --> K{Proposition valide ?}
    K -- Non --> J2[Heuristique de secours]
    J2 --> L
    K -- Oui --> L{Responsable logistique : vérification}
    L -- Refuser --> I
    L -- Modifier --> M[Ajuster date / chauffeur / véhicule / ordre]
    M --> N
    L -- Accepter --> N[Statut : Planifiée]
    N --> O[Chauffeur : démarrer la tournée<br/>collecte En cours]
    O --> P{Arrêt}
    P -- Problème --> Q[Signaler + commentaire]
    Q --> L
    P -- Collecté --> R[Statut : Collectée]
    R --> Z2([Fin])
```

## 5. Diagramme d'états — `ReturnRequest`

```mermaid
stateDiagram-v2
    [*] --> pending : créer()
    pending --> approved : approve()
    pending --> rejected : reject(note)
    pending --> correction : askCorrection(note)
    correction --> pending : resubmit()
    approved --> planned : proposition acceptée
    planned --> approved : collecte annulée
    planned --> collected : arrêt collecté
    rejected --> [*]
    collected --> [*]

    state planned {
        [*] --> enAttenteDeTournee
        enAttenteDeTournee --> enCoursDeCollecte : collection.inProgress
    }
```

| État | Libellé affiché |
|---|---|
| `pending` | En attente |
| `correction` | À corriger |
| `rejected` | Refusée |
| `approved` | Validée |
| `planned` | Planifiée (puis « En cours de collecte » quand la tournée démarre) |
| `collected` | Collectée |
