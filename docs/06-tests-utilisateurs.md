# Protocole de tests utilisateurs — RetouLink

Responsable : Nacim Rached — tâche T11. Support testé : prototype interactif Figma (puis l'application au Sprint 1).

## Kit prêt à l'emploi

- **Fiche testeur à imprimer** (une par testeur) : [`tests-utilisateurs/RetouLink-fiche-testeur.pdf`](tests-utilisateurs/RetouLink-fiche-testeur.pdf) — accord de prise de notes, scénarios avec cases réussite / temps / erreurs / aide, questionnaire SUS et entretien.
- **Classeur de résultats** : [`tests-utilisateurs/RetouLink-tests-utilisateurs.xlsx`](tests-utilisateurs/RetouLink-tests-utilisateurs.xlsx) — feuilles Testeurs, Tâches, SUS, Problèmes ; la feuille **Synthèse** calcule automatiquement le taux de réussite sans aide, le temps moyen, le nombre d'erreurs et le **score SUS moyen** (vérifié dans Excel : réponses 5-1-5-1-… → 100, toutes à 3 → 50).
- Support : APK démo v1.3.0 (comptes `…@retoulink.tn`, mot de passe `demo123`) ou prototype Figma. Deux tâches couvrent les écrans ajoutés à la fin : T-M4 (*Suivi*) et T-F3 (*Statistiques*).

## 1. Objectifs

- Vérifier qu'un utilisateur de chaque rôle réalise ses tâches principales **sans aide**.
- Repérer les écrans, libellés ou boutons qui posent problème.
- Mesurer la satisfaction perçue avec le questionnaire **SUS**.

## 2. Participants

5 testeurs, recrutés hors de l'équipe projet (étudiants, commerçants, proches) :

| Testeur | Rôle joué | Profil (à compléter) |
|---|---|---|
| P1 | Magasin | |
| P2 | Magasin | |
| P3 | Fournisseur / Responsable logistique | |
| P4 | Chauffeur | |
| P5 | Administrateur | |

## 3. Déroulement (20 minutes par testeur)

1. **Accueil (2 min)** : présenter le but ; rappeler que c'est l'application qui est testée, pas la personne ; demander l'accord pour prendre des notes (pas d'enregistrement sans accord).
2. **Tâches (12 min)** : lire chaque scénario ; le testeur pense à voix haute ; l'observateur n'aide pas.
3. **Questionnaire SUS (3 min)**.
4. **Entretien (3 min)** : ce qui a plu, ce qui a gêné, ce qui manque.

Rôles dans l'équipe pendant un test : 1 animateur, 1 observateur qui chronomètre et note.

## 4. Scénarios par rôle

| ID | Rôle | Scénario | Critère de réussite |
|---|---|---|---|
| T-M1 | Magasin | « Connectez-vous et trouvez le statut de votre dernière demande. » | Statut lu correctement |
| T-M2 | Magasin | « Vous devez renvoyer 12 yaourts à date courte et 6 bouteilles de lait endommagées (3 colis). Créez la demande. » | Demande envoyée avec les bons produits, quantités et motifs |
| T-M3 | Magasin | « Une de vos demandes doit être corrigée. Trouvez ce que le fournisseur demande. » | Remarque du fournisseur trouvée |
| T-M4 | Magasin | « Dans Suivi, à quelle étape en est votre demande planifiée et quand sera-t-elle collectée ? » | Étape et date lues |
| T-F1 | Fournisseur | « Examinez la demande RET-0148 et demandez au magasin de préciser le numéro de lot. » | Correction envoyée avec une remarque |
| T-F2 | Fournisseur | « Vérifiez la proposition de collecte de la zone Mareth – Médenine et acceptez-la si le véhicule n'est pas surchargé. » | Remplissage lu, proposition acceptée |
| T-F3 | Fournisseur | « Dans Statistiques, quel est le motif de retour le plus fréquent ce mois-ci ? » | Bon motif cité |
| T-C1 | Chauffeur | « Quel est votre prochain arrêt et à quelle heure ? » | Bonne réponse |
| T-C2 | Chauffeur | « Vous venez de récupérer la marchandise : indiquez-le. » | Arrêt marqué « Collecté » |
| T-A1 | Admin | « Créez un compte chauffeur pour un nouvel employé. » | Compte créé avec le rôle Chauffeur |

## 5. Mesures

| Mesure | Définition |
|---|---|
| Taux de réussite | Tâches réussies sans aide ÷ tâches tentées |
| Temps | Durée entre la fin de la lecture du scénario et la réussite (ou l'abandon) |
| Erreurs | Nombre de mauvais chemins ou d'actions incorrectes |
| Aide | L'animateur a-t-il dû intervenir ? (oui / non) |
| Score SUS | Sur 100 (voir calcul ci-dessous) |

## 6. Questionnaire SUS (version française)

Réponses de 1 (« pas du tout d'accord ») à 5 (« tout à fait d'accord »).

1. Je pense que j'utiliserais cette application fréquemment.
2. J'ai trouvé l'application inutilement complexe.
3. J'ai trouvé l'application facile à utiliser.
4. Je pense que j'aurais besoin de l'aide d'une personne technique pour utiliser l'application.
5. J'ai trouvé que les différentes fonctions de l'application étaient bien intégrées.
6. J'ai trouvé qu'il y avait trop d'incohérences dans l'application.
7. J'imagine que la plupart des gens apprendraient à utiliser l'application très rapidement.
8. J'ai trouvé l'application très lourde à utiliser.
9. Je me suis senti(e) très en confiance en utilisant l'application.
10. J'ai dû apprendre beaucoup de choses avant de pouvoir utiliser l'application.

**Calcul :** questions impaires → (réponse − 1) ; questions paires → (5 − réponse) ; additionner et multiplier par 2,5. Un score supérieur à 68 est généralement considéré comme au-dessus de la moyenne.

## 7. Résultats (à remplir)

### 7.1 Résultats par tâche

| Testeur | Tâche | Réussite (oui/non) | Temps (s) | Erreurs | Aide | Observations |
|---|---|---|---|---|---|---|
| P1 | T-M1 | | | | | |
| P1 | T-M2 | | | | | |
| P1 | T-M3 | | | | | |
| P2 | T-M1 | | | | | |
| P2 | T-M2 | | | | | |
| P2 | T-M3 | | | | | |
| P3 | T-F1 | | | | | |
| P3 | T-F2 | | | | | |
| P4 | T-C1 | | | | | |
| P4 | T-C2 | | | | | |
| P5 | T-A1 | | | | | |

### 7.2 Scores SUS

| Testeur | Q1 | Q2 | Q3 | Q4 | Q5 | Q6 | Q7 | Q8 | Q9 | Q10 | Score |
|---|---|---|---|---|---|---|---|---|---|---|---|
| P1 | | | | | | | | | | | |
| P2 | | | | | | | | | | | |
| P3 | | | | | | | | | | | |
| P4 | | | | | | | | | | | |
| P5 | | | | | | | | | | | |
| **Moyenne** | | | | | | | | | | | |

### 7.3 Problèmes relevés et actions

| # | Problème observé | Écran | Gravité (bloquant / majeur / mineur) | Action proposée | Ticket Jira |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
