# Cahier des charges — RetouLink

**Application mobile de gestion des retours fournisseur**

| | |
|---|---|
| Établissement | ISG Gabès — Master 2 Ingénierie de Développement Mobile |
| Module | Projet Personnel (PP) |
| Encadrante | Mme Nadia Ghaibi |
| Application | **RetouLink** |
| Version du document | 1.0 — Sprint 0 (validation semaine 2) |

---

## 1. Contexte

Les magasins d'un même réseau renvoient régulièrement de la marchandise à leur fournisseur : produits à date courte, produits endommagés, erreurs de livraison ou invendus. Aujourd'hui, ces retours sont signalés de façon dispersée (appels, messages, papier). Le responsable logistique du fournisseur doit ensuite organiser les collectes à la main, puis prévenir les chauffeurs.

## 2. Problématique

Le manque de coordination entre les **magasins**, le **responsable logistique** et les **chauffeurs** entraîne :

- des **déplacements inutiles** (un camion se déplace pour un seul magasin alors que d'autres magasins voisins avaient aussi des retours) ;
- une **mauvaise utilisation de la capacité des véhicules** (camions partiellement vides) ;
- **aucune visibilité** pour le magasin sur l'état de sa demande ;
- **aucune trace** des décisions (qui a validé, refusé, quand et pourquoi).

> Comment centraliser les demandes de retour, accélérer leur validation et planifier automatiquement des collectes regroupées, tout en gardant la décision finale au responsable logistique ?

## 3. Objectifs

1. **Centraliser** les demandes de retour et simplifier leur validation.
2. **Automatiser la planification** des collectes (date, chauffeur, véhicule, itinéraire) grâce à un modèle d'IA et une carte interactive.
3. **Suivre en temps réel** l'état de chaque demande et de chaque collecte.
4. **Garder une trace** de chaque décision (historique des statuts).

## 4. Étude de l'existant et opportunité

| Solution existante | Limites pour notre cas |
|---|---|
| Téléphone, WhatsApp, e-mail | Informations dispersées, pas de statut, pas d'historique, aucune optimisation des tournées. |
| Tableur partagé (Excel / Google Sheets) | Saisie manuelle, pas adapté au mobile ni au chauffeur, pas de notifications, pas de règles d'accès par rôle. |
| ERP / WMS complets (modules de logistique inverse) | Coûteux, longs à déployer, surdimensionnés pour un fournisseur régional et ses magasins. |
| Logiciels d'optimisation de tournées | Optimisent les trajets mais ne gèrent ni la demande du magasin ni sa validation. |

**Opportunité :** une application mobile légère qui couvre **tout le cycle** — demande, validation, planification assistée par IA, exécution et suivi — pour des acteurs qui travaillent surtout sur smartphone. Le projet ne repose sur aucune donnée de marché chiffrée ; l'intérêt sera mesuré pendant les tests utilisateurs (voir `06-tests-utilisateurs.md`).

## 5. Acteurs et personas

Les personas ci-dessous sont **fictifs** ; ils guident les choix de conception.

### 5.1 Magasin — « Salma, gérante de magasin »
- **Profil :** 34 ans, gère un magasin de proximité à Gabès, utilise son smartphone toute la journée.
- **Objectifs :** déclarer un retour en moins de 2 minutes ; savoir quand la marchandise sera récupérée.
- **Frustrations :** relances téléphoniques sans réponse ; produits qui encombrent la réserve pendant des jours ; ne sait pas si sa demande a été prise en compte.

### 5.2 Fournisseur / Responsable logistique — « Sami, responsable logistique »
- **Profil :** 41 ans, gère les retours de plusieurs magasins de la région Sud et 3 chauffeurs.
- **Objectifs :** valider rapidement les demandes ; remplir les camions ; réduire les kilomètres parcourus.
- **Frustrations :** planifie les tournées sur papier ; découvre des demandes oubliées après le départ du camion ; aucune vue globale.

### 5.3 Chauffeur — « Karim, chauffeur-livreur »
- **Profil :** 29 ans, conduit un camion de 3,5 t, utilise son téléphone entre deux arrêts.
- **Objectifs :** connaître sa tournée et l'ordre des arrêts ; signaler simplement un problème.
- **Frustrations :** itinéraires changés au dernier moment par téléphone ; arrive dans un magasin où le retour n'est pas prêt.

### 5.4 Administrateur — « Ines, administratrice du système »
- **Profil :** 30 ans, profil informatique chez le fournisseur.
- **Objectifs :** créer les comptes et attribuer les bons rôles ; tenir à jour véhicules, chauffeurs et magasins.
- **Frustrations :** comptes partagés entre plusieurs personnes ; aucun contrôle sur qui voit quoi.

## 6. Exigences fonctionnelles

Chaque exigence est reliée aux user stories du backlog (`02-backlog-user-stories.md`).

| ID | Exigence | Acteur | User stories | MoSCoW |
|---|---|---|---|---|
| EF-01 | Se connecter avec e-mail et mot de passe. | Tous | US01 | Must |
| EF-02 | Accéder uniquement à l'espace et aux données de son rôle. | Tous | US02 | Must |
| EF-03 | Se déconnecter. | Tous | US03 | Must |
| EF-04 | Réinitialiser son mot de passe. | Tous | US04 | Should |
| EF-05 | Créer une demande de retour (magasin, date, produits, quantités, motifs, colis estimés). | Magasin | US05 | Must |
| EF-06 | Consulter ses demandes et leur statut en temps réel. | Magasin | US06 | Must |
| EF-07 | Corriger et renvoyer une demande « À corriger ». | Magasin | US07 | Should |
| EF-08 | Consulter le détail et l'historique d'une demande. | Magasin | US08 | Should |
| EF-09 | Consulter les demandes à examiner et leur détail. | Fournisseur | US09 | Must |
| EF-10 | Valider, refuser ou demander une correction (remarque obligatoire pour refus/correction). | Fournisseur | US10 | Must |
| EF-11 | Filtrer les demandes par statut et par magasin. | Fournisseur | US11 | Could |
| EF-12 | Regrouper les demandes validées par zone en collectes à planifier. | Fournisseur | US12 | Should |
| EF-13 | Générer par IA une proposition : date, chauffeur, véhicule, ordre des arrêts. | Fournisseur / IA | US13 | Should |
| EF-14 | Afficher le trajet et les arrêts sur une carte CARTO. | Fournisseur | US14 | Should |
| EF-15 | Accepter, modifier ou refuser la proposition de l'IA. | Fournisseur | US15 | Should |
| EF-16 | Consulter ses collectes attribuées avec l'itinéraire. | Chauffeur | US16 | Should |
| EF-17 | Mettre à jour le statut d'un arrêt (Arrivé, Collecté, Problème). | Chauffeur | US17 | Should |
| EF-18 | Recevoir des notifications de changement de statut. | Tous | US18 | Could |
| EF-19 | Créer un compte et lui attribuer un rôle. | Admin | US19 | Must |
| EF-20 | Modifier le rôle ou désactiver un compte. | Admin | US20 | Should |
| EF-21 | Gérer véhicules (capacité), chauffeurs et positions des magasins. | Admin | US21 | Should |
| EF-22 | Tableau de bord statistique. | Fournisseur | US22 | Won't (cette version) |

## 7. Exigences non fonctionnelles

| ID | Catégorie | Exigence |
|---|---|---|
| ENF-01 | Sécurité | Authentification Firebase ; mots de passe jamais stockés par l'application ; règles Firestore qui limitent la lecture/écriture selon le rôle et le propriétaire ; clé API Gemini uniquement côté serveur (Cloud Functions). |
| ENF-02 | Sécurité | Une décision (validation, refus, correction) n'est possible que par un compte Fournisseur ; chaque changement de statut est historisé (auteur, date, remarque). |
| ENF-03 | Performance | Les écrans de liste s'affichent en moins de 2 s sur un réseau 4G ; la génération IA d'une proposition se termine en moins de 20 s, avec un indicateur de chargement. |
| ENF-04 | Temps réel | Un changement de statut est visible par les autres acteurs sans rafraîchissement manuel (écoute Firestore). |
| ENF-05 | Disponibilité | Services managés Firebase ; cache hors ligne Firestore pour consulter les dernières données sans réseau. |
| ENF-06 | Ergonomie | Interface en français ; zones tactiles ≥ 44 px ; contrastes conformes WCAG AA ; statuts identifiés par libellé **et** couleur ; une action principale par écran. |
| ENF-07 | Confidentialité / RGPD | Données personnelles limitées au nécessaire (nom, e-mail, rôle) ; aucune donnée personnelle envoyée à l'IA (identifiants internes seulement) ; accès aux données restreint par rôle. |
| ENF-08 | Maintenabilité | Architecture par fonctionnalités, couche « repository » séparée de l'interface ; code analysé (`flutter analyze`) et testé ; revue de code avant fusion. |
| ENF-09 | Portabilité | Une seule base de code Flutter pour Android et iOS. |
| ENF-10 | Fiabilité IA | La réponse de l'IA est validée (schéma JSON, capacité, disponibilité) avant affichage ; en cas d'échec, une proposition de secours est calculée par une heuristique simple. |

## 8. Solution proposée

RetouLink est une application mobile Flutter connectée à Firebase :

- **Magasin :** crée une demande, suit son statut, corrige si besoin.
- **Fournisseur / Responsable logistique :** examine les demandes, puis vérifie la proposition de planification générée par l'IA (Gemini 2.5 Flash) et affichée sur une carte CARTO.
- **Chauffeur :** voit sa tournée sur la carte et met à jour chaque arrêt.
- **Administrateur :** gère les comptes, les rôles et les ressources (véhicules, chauffeurs, magasins).

La décision finale reste toujours humaine : l'IA **propose**, le responsable logistique **décide**.

## 9. Déroulement d'une opération et statuts

1. **Création** — le magasin crée une demande.
2. **Enregistrement** — la demande prend le statut **En attente**.
3. **Examen** — le fournisseur la **valide**, la **refuse** ou demande une **correction**.
4. **Regroupement** — la demande validée rejoint les collectes à planifier.
5. **Affectation IA** — l'IA propose date, chauffeur, véhicule et trajet.
6. **Vérification** — le responsable logistique accepte, modifie ou refuse la proposition.
7. **Exécution** — le chauffeur effectue la collecte et met à jour son statut.

| Statut affiché | Valeur technique | Signification |
|---|---|---|
| En attente | `pending` | Demande créée ou corrigée, en attente d'examen. |
| À corriger | `correction` | Le fournisseur demande une modification au magasin. |
| Refusée | `rejected` | Demande refusée (état final). |
| Validée | `approved` | Demande acceptée, à planifier. |
| Planifiée | `planned` | Intégrée à une collecte acceptée. |
| En cours de collecte | statut de la **collecte** `inProgress` | Le chauffeur a démarré la tournée qui contient la demande. |
| Collectée | `collected` | Marchandise récupérée (état final). |

## 10. Données nécessaires à l'IA

Pour que la planification soit réellement utile, les données suivantes doivent exister dans la base :

| Donnée | Source | Usage par l'IA |
|---|---|---|
| Position GPS (lat, lng) et adresse de chaque magasin | Admin (US21) | Regroupement par zone, ordre des arrêts, distance. |
| Nombre de colis estimé par demande | Magasin (US05) | Remplissage des véhicules. |
| Capacité de chaque véhicule (en colis) et immatriculation | Admin (US21) | Choix du véhicule, respect de la capacité. |
| Disponibilités des chauffeurs (jours, zone) | Admin (US21) | Choix du chauffeur et de la date. |
| Position du dépôt fournisseur | Paramètre | Point de départ et d'arrivée. |
| Date de création et contraintes du magasin (ex. « matin uniquement ») | Magasin (commentaire) | Choix de la date et du créneau. |

## 11. Contraintes

- **Délais :** calendrier du module (Sprint 1 démontré le 12/11/2026, Sprint 3 le 10/12/2026).
- **Technologies imposées par l'équipe et validées par l'enseignante :** Flutter, Firebase, CARTO, Gemini 2.5 Flash.
- **Méthode :** Scrum, suivi dans Jira ; code versionné sur Git avec branches de fonctionnalité.
- **Budget :** offres gratuites (Firebase Spark/Blaze avec quotas faibles, clé Gemini de développement).

## 12. Livrables

| Livrable | Échéance |
|---|---|
| Pitch de l'idée, espace Jira, rôles | Semaine 1 (08/10) |
| Cahier des charges, user stories MoSCoW, planning, dépôt Git | Semaine 2 (22/10) |
| Diagrammes UML, choix techniques, prototype Figma et tests utilisateurs | Semaine 3 (29/10) |
| Incrément du Sprint 1 (Must Have) | Semaine 6 (12/11) |
| Incrément du Sprint 2 | Semaines 7–8 (26/11) |
| Incrément du Sprint 3, APK, soutenance | Semaine 9 (10/12) |

## 13. Équipe et rôles Scrum

| Membre | Rôle Scrum |
|---|---|
| Abdelkader Guesmi | Product Owner |
| Mouadh Rejeb | Scrum Master + Développeur |
| Nacim Rached | Développeur |
| Raouf Nafkha | Développeur |
| Jalila Zagrouba | Développeuse |
| Shayma (Chaima) Othmeni | Développeuse / UX & tests — *compte Jira à ajouter (e-mail à venir)* |
