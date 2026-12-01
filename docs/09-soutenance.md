# Soutenance — RetouLink (T19)

Responsable : Abdelkader Guesmi (Product Owner). Durée : **15 minutes de présentation + démonstration**, puis questions du jury.

Matériel : téléphone Android avec l'APK de démo **et** l'APK Firebase installés (voir `docs/08-installation.md`), ordinateur avec les diapositives, le tableau Jira et un terminal (`flutter test`) ; câble de recopie d'écran ou application de duplication. Plan B : `flutter run -d chrome --dart-define=DEMO=true` et une vidéo de la démonstration enregistrée la veille.

## 1. Déroulé et répartition (15 min)

| Temps | Partie | Présentateur |
|---|---|---|
| 0:00 – 1:30 | Problème, idée, objectifs | Abdelkader Guesmi (PO) |
| 1:30 – 3:00 | Organisation Scrum, Jira, vélocité | Mouadh Rejeb (Scrum Master) |
| 3:00 – 4:30 | Architecture et choix techniques | Raouf Nafkha |
| 4:30 – 5:30 | Sécurité (règles Firestore) | Shayma (Chaima) Othmeni |
| 5:30 – 12:30 | Démonstration des 3 sprints | Jalila Zagrouba (manipulation) et Nacim Rached (commentaire) |
| 12:30 – 14:00 | Qualité : tests, recette, UX | Nacim Rached |
| 14:00 – 15:00 | Bilan, limites, perspectives | Abdelkader Guesmi |

## 2. Diapositives et messages clés

1. **Titre** — RetouLink, gestion des retours fournisseur ; équipe et rôles Scrum ; ISG Gabès, encadrante Mme Nadia Ghaibi.
2. **Problème** — retours de marchandise gérés par téléphone et papier : pas de suivi, tournées mal remplies, litiges. *Message : un seul outil partagé entre magasins, fournisseur et chauffeurs.*
3. **Solution et rôles** — Magasin (crée et suit), Fournisseur/logistique (valide, planifie), Chauffeur (collecte), Administrateur (comptes et ressources). *Message : chaque rôle ne voit que ce qui le concerne.*
4. **Scrum** — Sprint 0 (cadrage) puis 3 sprints de 2 semaines, MoSCoW, backlog Jira `SCRUM`, cérémonies, une branche Git par story. Vélocité : 39 points (Sprint 1), 36 points (Sprint 2), 23 points engagés au Sprint 3 (dont T11 reporté). *Message : livraison incrémentale démontrée à chaque revue.*
5. **Architecture** — Flutter (Android + Web), Riverpod, go_router ; par fonctionnalité `domain` (Dart pur, testé) / `data` (dépôt Firebase **et** dépôt démo derrière la même interface) / `presentation`. *Message : la démo fonctionne sans réseau et les règles métier sont testées sans Firebase.*
6. **Données** — Firestore : `users`, `stores`, `returnRequests` (historique), `vehicles`, `collections` (arrêts), `notifications`, `settings`. Cycle de vie : En attente → Validée / À corriger / Refusée → Planifiée → Collectée.
7. **Sécurité** — règles Firestore par rôle (profil `users/{uid}` actif), champs modifiables limités (`diff().affectedKeys().hasOnly`), transitions de statut contrôlées, chauffeur limité à sa collecte, notifications lisibles par leur seul destinataire, aucune clé d'API dans l'application (Firebase AI Logic). *Message : la sécurité ne dépend pas de l'interface.*
8. **IA** — Gemini (3.8 Flash, puis 3.5 Flash-Lite) via **Firebase AI Logic**, sans serveur ni carte bancaire : entrée = identifiants, positions et nombres uniquement, sortie JSON imposée par un schéma puis revérifiée (capacité, dates, doublons), **heuristique locale de secours** (plus proche voisin, plus petit véhicule suffisant). Variante « production » prête : Cloud Function `planCollection` avec la clé en secret côté serveur. *Message : l'IA propose, l'humain décide (accepter / modifier / refuser).*
9. **Démonstration** (voir §3).
10. **Qualité** — `flutter analyze` sans remarque, tests automatisés (règles métier, dépôts, parcours d'écrans, tests sur téléphone et accessibilité), tests de la Cloud Function, recette `docs/07-recette.md`. *Message : chaque story livrée avec ses tests.*
11. **UX** — maquettes Figma, tests utilisateurs (T11), couleurs contrastées, cibles de 48 dp, info-bulles, états vides.
12. **Bilan et perspectives** — livré : US01–US21 (selon la recette). Limites : push FCM nécessitant le plan Blaze et l'enregistrement des jetons dans l'application, carte sans calcul d'itinéraire routier, quota gratuit de Gemini limité (repli sur l'heuristique), CARTO soumis à une clé d'API (fond OpenStreetMap utilisé). Perspectives : application iOS, optimisation multi-véhicules, statistiques de retours, preuve de collecte (photo/signature).

## 3. Script de démonstration (7 minutes, APK de démo, mot de passe `demo123`)

Préparation : APK de démo lancé, écran de connexion affiché ; luminosité au maximum ; mode avion **désactivé** (fond de carte OpenStreetMap). Pour montrer l'IA Gemini, utiliser l'APK **Firebase** (le mode démo planifie avec l'heuristique locale).

**Sprint 1 — demandes et validation**
1. *Magasin* (`magasin@retoulink.tn`) : « Mes retours », compteurs et badges ; **Nouvelle demande** avec 2 produits, motifs et 2 colis → « En attente », référence RET-0149.
2. Déconnexion → *Fournisseur* (`fournisseur@retoulink.tn`) : filtre « À examiner » ; ouvrir RET-0149 ; « Refuser » sans remarque → bloqué ; **Valider**.

**Sprint 2 — planification et carte**
3. Toujours *Fournisseur* : **filtres combinés (US11)** : magasin « Magasin Médenine Nord » + « Validées » → « 1 demande ».
4. Onglet **Collectes** : demandes validées regroupées par zone (US12) ; « Proposer une planification » sur *Mareth – Médenine* : date, chauffeur, véhicule, remplissage, carte (OpenStreetMap) avec dépôt et arrêts numérotés (US13, US14).
5. « Modifier » → fourgonnette de 8 colis : capacité dépassée, acceptation bloquée → camion → **Accepter** (US15).

**Sprint 3 — tournée du chauffeur et notifications**
6. *Chauffeur* (`chauffeur@retoulink.tn`) : cloche avec 1 notification « Nouvelle collecte attribuée » ; **Ma tournée** : collecte d'aujourd'hui, 4 arrêts avec heures prévues, adresses et colis, trajet sur la carte (US16).
7. Arrêt 1 : **Je suis arrivé** → **Collecté** (heure affichée, 1 / 4) ; arrêt 2 : **Problème** sans commentaire → refusé, puis « Magasin fermé » (US17).
8. *Magasin* : cloche « RET-0125 : Collectée » → ouverture → statut **Collectée** et historique avec l'heure (US17, US18).
9. *Fournisseur* : notification « colis collectés », onglet Collectes → avancement de la tournée, états des arrêts et problème signalé.
10. (Si le temps le permet) *Admin* : comptes, véhicules, magasins (US19–US21).

Phrase de transition vers la qualité : « Tout ce que vous venez de voir est couvert par des tests automatiques » → montrer `flutter test` (résultat déjà exécuté dans le terminal).

## 4. Questions probables du jury

| Question | Réponse courte |
|---|---|
| Pourquoi pas CARTO pour la carte ? | CARTO était prévu au cahier des charges, mais ses fonds de carte exigent désormais une clé d'API (tuiles « API KEY REQUIRED ») : OpenStreetMap est utilisé par défaut, CARTO se réactive avec `--dart-define=CARTO_API_KEY`. |
| Pourquoi Flutter et Firebase ? | Une seule base de code Android + Web, interface fidèle aux maquettes ; Firebase fournit authentification, base temps réel et règles de sécurité sans serveur à maintenir ; adapté à une équipe de 6 sur 8 semaines. |
| Comment l'application fonctionne-t-elle sans Firebase ? | Chaque dépôt est une interface avec deux implémentations (Firebase et mémoire). `main.dart` choisit au démarrage ; les écrans ne connaissent que l'interface. Le mode démo sert aussi aux tests. |
| Où sont les règles métier ? | Dans `domain/` en Dart pur (ex. `decideReview`, `decidePlanning`, `decideStopUpdate`), appelées par les deux dépôts et testées unitairement. |
| Un utilisateur malveillant peut-il contourner l'application ? | Non pour l'essentiel : les règles Firestore vérifient le rôle actif, le propriétaire (magasin, chauffeur de la collecte, destinataire d'une notification), les transitions de statut et les champs modifiables. Limite connue : les règles ne peuvent pas vérifier arrêt par arrêt le contenu du tableau `stops` (même nombre d'arrêts imposé). |
| Que se passe-t-il si Gemini se trompe ou ne répond pas ? | Le format est imposé par un schéma JSON, puis la réponse est revérifiée (capacité, dimanche, dates passées, identifiants inconnus, doublons) ; si le premier modèle est surchargé, le second est essayé ; en cas d'erreur ou de délai, l'heuristique locale propose une tournée et l'écran l'indique. Le responsable peut toujours modifier ou refuser. |
| Quelles données envoyez-vous à l'IA ? | Uniquement des identifiants, des coordonnées et des nombres de colis — aucun nom ni donnée personnelle (vérifié par un test). L'accès passe par Firebase AI Logic : aucune clé Gemini n'est dans l'application. App Check est en surveillance pour la démonstration ; avant le Play Store : App Check + Play Integrity. |
| Comment le temps réel est-il assuré ? | Flux `snapshots()` de Firestore exposés par Riverpod ; en démo, une base en mémoire qui notifie ses flux. |
| Les notifications push fonctionnent-elles ? | Le centre de notifications in-app fonctionne (plan gratuit). La Cloud Function `sendPushOnNotification` envoie le push FCM ; elle requiert le plan Blaze, et l'enregistrement des jetons d'appareil dans l'application reste à faire. |
| Comment avez-vous appliqué Scrum ? | Rôles PO / SM / équipe, Sprint Planning, daily en ligne, revue avec l'encadrante, rétrospective avec actions ; backlog MoSCoW et story points dans Jira ; une branche par story, commit lié à la clé Jira, fusion dans `develop` après analyse et tests. |
| Comment avez-vous testé ? | Tests unitaires des règles, tests des dépôts de démo, tests de widgets par parcours et par rôle, tests sur écran de téléphone et guidelines d'accessibilité, tests Node de la Cloud Function ; recette manuelle documentée (`docs/07-recette.md`). |
| Qu'auriez-vous fait avec plus de temps ? | Jetons FCM dans l'application, itinéraires routiers réels, optimisation sur plusieurs véhicules, tableau de bord statistique, mode hors ligne pour le chauffeur. |

## 5. Check-list de la veille

- [ ] APK démo et Firebase installés et testés sur le téléphone de démonstration.
- [ ] Comptes Firebase de test opérationnels (`tools/create_test_accounts.py`).
- [ ] Recette manuelle (`docs/07-recette.md`) jouée et statuts mis à jour.
- [ ] Tableau Jira à jour (toutes les stories du Sprint 3 « Terminé »), burndown exporté.
- [ ] Vidéo de secours de la démonstration.
- [ ] Répétition chronométrée (15 min) avec passage de parole.
