# Scénario complet de l'application — RetouLink v1.4.0

Ce scénario parcourt **toutes les fonctionnalités**, rôle par rôle, dans l'ordre de vie d'une demande de retour : création par le magasin → examen par le fournisseur → planification par l'IA → collecte par le chauffeur → suivi et statistiques. Durée complète : environ 25 minutes (version courte de 10 minutes pour la soutenance : [`09-soutenance.md`](09-soutenance.md)).

## 0. Préparation

| Élément | Version Firebase (données réelles) | Version démo (sans réseau) |
|---|---|---|
| APK | `RetouLink-v1.4.0-firebase.apk` | `RetouLink-v1.4.0-demo.apk` |
| Comptes | `rejebmouadhh@gmail.com` (admin), `gabes@`, `medenine@`, `fournisseur@`, `chauffeur@retoulink.tn` | `magasin@`, `medenine@`, `fournisseur@`, `chauffeur@`, `chauffeur2@`, `chauffeur3@`, `admin@retoulink.tn` |
| Mots de passe | choisis par l'équipe (console Firebase, `tools/create_test_accounts.py`) | `demo123` pour tous |
| Données de planification | une fois : `python tools/seed_planning_data.py` (GPS et zones des magasins, 4 véhicules) | déjà présentes |
| IA de planification | Gemini via Firebase AI Logic (quota gratuit), heuristique locale en secours | heuristique locale |

En version Firebase, les références commencent à `RET-0001` ; les exemples ci-dessous utilisent les références de la version démo.

## 1. Connexion et sécurité (tous les rôles)

| # | Action | Résultat attendu | Story |
|---|---|---|---|
| 1.1 | Ouvrir l'application | Écran « Connexion » : logo, e-mail, mot de passe | US01 |
| 1.2 | Saisir un mauvais mot de passe | Encadré rouge « E-mail ou mot de passe incorrect » | US01 |
| 1.3 | « Mot de passe oublié ? » → saisir un e-mail inconnu | Même message de confirmation que pour un compte existant (aucune fuite d'information) | US04 |
| 1.4 | Se connecter avec chaque rôle | Chacun arrive directement dans **son** espace (Magasin, Fournisseur, Chauffeur, Admin) ; les écrans des autres rôles sont inaccessibles | US02 |
| 1.5 | Icône de déconnexion (en haut à droite) | Retour à l'écran de connexion | US03 |

## 2. Magasin — créer et suivre ses retours

Compte : **Magasin Gabès Centre**.

| # | Action | Résultat attendu | Story |
|---|---|---|---|
| 2.1 | Onglet **Retours** | Compteurs (En attente, À corriger, Planifiées), liste des demandes avec badges de statut, du plus récent au plus ancien | US06 |
| 2.2 | Filtres « En cours » / « Terminées » | La liste se réduit aux demandes concernées | US06 |
| 2.3 | **Nouvelle demande** | Magasin et date remplis automatiquement | US05 |
| 2.4 | Ajouter « Yaourt nature 500 g », lot L2611, quantité 12, motif « Date courte » ; « Ajouter un produit » : « Lait 1 L », 6, « Produit endommagé » ; colis : 3 ; commentaire « Disponible le matin » | Résumé « 2 produits · 18 unités » en bas | US05 |
| 2.5 | Envoyer sans produit ou avec une quantité à 0 | Envoi refusé avec un message clair | US05 |
| 2.6 | **Envoyer la demande** | Nouvelle référence (ex. RET-0149), statut **En attente**, en tête de liste, en temps réel | US05 |
| 2.7 | Ouvrir une demande | Détail : produits, quantités, motifs, colis, **historique** (statut, date, auteur, remarque) | US08 |
| 2.8 | Ouvrir **RET-0146 « À corriger »** | Remarque du fournisseur visible ; bouton **Corriger et renvoyer** | US07 |
| 2.9 | Corriger (ajouter le numéro de lot) et renvoyer | Statut redevient **En attente** ; nouvelle ligne d'historique | US07 |
| 2.10 | Onglet **Suivi** | Demandes en cours avec frise **Créée → Examinée → Planifiée → Collectée**, date de collecte prévue, « Récemment collectées » | — |
| 2.11 | Cloche 🔔 | Notifications (décision du fournisseur, collecte planifiée, colis collectés) ; « Tout marquer comme lu » | US18 |
| 2.12 | Onglet **Profil** | Nom, e-mail, rôle, magasin, version ; « Changer mon mot de passe », « Se déconnecter » | — |
| 2.13 | Se connecter avec **Médenine Nord** | Il ne voit **que** ses propres demandes (règles Firestore) | US02 |

## 3. Fournisseur / responsable logistique — examiner, planifier, analyser

Compte : **fournisseur@retoulink.tn**.

| # | Action | Résultat attendu | Story |
|---|---|---|---|
| 3.1 | Onglet **Demandes** | Demandes « À examiner » en premier ; avatar du magasin, référence, nombre de produits, unités et colis | US09 |
| 3.2 | Filtres de statut (À examiner, Validées, À corriger, Planifiées, Collectées, Refusées, Toutes) **et** filtre magasin | Filtres combinables ; compteur « N demandes » | US11 |
| 3.3 | Ouvrir RET-0149 | Produits, Unités, Colis ; lignes de produits ; commentaire du magasin | US09 |
| 3.4 | **Refuser** sans remarque | Refusé : la remarque est obligatoire | US10 |
| 3.5 | **Demander une correction** avec une remarque | Statut « À corriger » ; notification au magasin | US10, US18 |
| 3.6 | **Valider** une autre demande | Statut « Validée » ; historique et notification | US10 |
| 3.7 | Onglet **Collectes** | « Collectes planifiées » puis les **demandes validées regroupées par zone** (Mareth – Médenine, Gabès Nord, Gabès Ville, El Hamma) avec le total de colis | US12 |
| 3.8 | **Proposer une planification** sur « Mareth – Médenine » | Proposition : date, heure de départ, chauffeur, véhicule, **taux de remplissage**, distance, durée, ordre des arrêts, justification ; badge « Gemini » ou « Heuristique locale » | US13 |
| 3.9 | Carte | Dépôt et arrêts numérotés sur fond OpenStreetMap ; **itinéraire routier réel** (la route suivie par le chauffeur) avec l'encart « Par la route · km · min » | US14 |
| 3.10 | **Modifier** → choisir la fourgonnette de 8 colis | Capacité dépassée : acceptation bloquée | US15 |
| 3.11 | Choisir un véhicule suffisant → **Accepter** | Collecte créée ; demandes « Planifiée » ; notifications au chauffeur et aux magasins | US15, US18 |
| 3.12 | Proposer puis **Refuser** sur une autre zone | Les demandes restent à planifier | US15 |
| 3.13 | Ouvrir une collecte planifiée | Avancement des arrêts en temps réel (à faire, arrivé, collecté, problème) | US17 |
| 3.14 | Onglet **Statistiques** | Période 30 j / 90 j / Tout ; demandes reçues, colis retournés, taux de validation, délai moyen de décision ; barres par statut, par motif, par magasin ; indicateurs de collectes | US22 |
| 3.15 | Onglet **Profil** | Identité, rôle, mot de passe, déconnexion | — |

## 4. Chauffeur — réaliser la tournée

Compte : **chauffeur@retoulink.tn** (Karim B.).

| # | Action | Résultat attendu | Story |
|---|---|---|---|
| 4.1 | Cloche 🔔 | « Nouvelle collecte attribuée » | US18 |
| 4.2 | Onglet **Tournée** | Collecte du jour : zone, véhicule, nombre d'arrêts et de colis, heure de départ ; carte avec l'itinéraire par la route (encart « Par la route · 41,2 km · 1 h 03 ») ; arrêts dans l'ordre avec heure prévue, adresse et colis | US16 |
| 4.3 | Arrêt 1 : **Je suis arrivé** puis **Collecté** | Heure enregistrée ; « 1 / 4 arrêts terminés » ; la collecte passe « En cours » | US17 |
| 4.4 | Arrêt 2 : **Problème** sans commentaire | Refusé : commentaire obligatoire | US17 |
| 4.5 | Problème avec « Magasin fermé » | Arrêt marqué « Problème » ; notification au magasin et au fournisseur | US17, US18 |
| 4.6 | Collecter les arrêts restants | Collecte **Terminée** ; les demandes collectées passent « Collectée » | US17 |
| 4.7 | Onglet **Planning** | Collectes à venir regroupées par jour (Aujourd'hui, Demain…) et celles des 7 derniers jours ; un appui ouvre la tournée correspondante | — |
| 4.8 | Onglet **Profil** | Identité, rôle, mot de passe, déconnexion | — |
| 4.9 | Se connecter avec **chauffeur2** (démo) | « Aucune collecte attribuée » | US16 |

## 5. Retour côté magasin et fournisseur après la collecte

| # | Action | Résultat attendu | Story |
|---|---|---|---|
| 5.1 | **Magasin** → 🔔 « RET-0125 : Collectée » | Ouverture directe de la demande : statut **Collectée**, heure et chauffeur dans l'historique | US17, US18 |
| 5.2 | Magasin → **Suivi** | La demande apparaît dans « Récemment collectées » | — |
| 5.3 | **Fournisseur** → 🔔 « colis collectés », « problème signalé », « Tournée terminée » | Notifications reçues | US18 |
| 5.4 | Fournisseur → Statistiques | Colis collectés et arrêts en problème mis à jour | US22 |

## 6. Administrateur — comptes et ressources

Compte : **rejebmouadhh@gmail.com** (Firebase) ou **admin@retoulink.tn** (démo).

| # | Action | Résultat attendu | Story |
|---|---|---|---|
| 6.1 | Onglet **Utilisateurs** | Recherche par nom ou e-mail ; filtres par rôle ; badge de rôle | US19 |
| 6.2 | **Nouveau compte** : nom, e-mail, mot de passe provisoire, rôle « Magasin », magasin rattaché | Compte créé, visible dans la liste ; l'administrateur reste connecté | US19 |
| 6.3 | Ouvrir un compte chauffeur → modifier le rôle / **désactiver** | Le compte désactivé ne peut plus se connecter | US20 |
| 6.4 | Tenter de se désactiver soi-même | Impossible | US20 |
| 6.5 | Onglet **Flotte** | Véhicules (immatriculation, capacité en colis, actif/inactif) ; chauffeurs (téléphone, disponibilité) | US21 |
| 6.6 | Onglet **Magasins** | Adresse, **zone** et **coordonnées GPS** de chaque magasin ; dépôt de départ des tournées | US21 |

## 7. Qualité (à montrer en fin de démonstration)

```bash
flutter analyze          # No issues found
flutter test             # 182 tests passent
cd functions && node --test   # Cloud Functions
```

Recette détaillée : [`07-recette.md`](07-recette.md) ; tests utilisateurs : [`06-tests-utilisateurs.md`](06-tests-utilisateurs.md) et le kit dans [`tests-utilisateurs/`](tests-utilisateurs/).

## 8. Si quelque chose ne se passe pas comme prévu

| Situation | Explication | Que faire |
|---|---|---|
| La proposition affiche « Heuristique locale » | Quota gratuit de Gemini atteint ou réseau lent : l'algorithme local prend le relais (comportement prévu) | Attendre une minute et relancer pour montrer Gemini |
| Aucune zone dans « Collectes » | Aucune demande « Validée », ou magasins sans zone/GPS | Valider une demande ; lancer `tools/seed_planning_data.py` |
| Le chauffeur ne voit aucune tournée | Aucune proposition acceptée pour lui | Accepter une proposition côté fournisseur |
| Pas de réseau | — | Utiliser l'APK **démo** (données intégrées) |
