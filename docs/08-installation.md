# Guide d'installation — RetouLink 1.0.0 (T18)

Version de l'application : `1.0.0+3` (`pubspec.yaml`). Nom affiché sur Android : **RetouLink** ; identifiant : `tn.isggabes.retoulink`.

## 1. Installer l'APK sur un téléphone Android

Deux APK sont produits à chaque livraison :

| Fichier | Données | Comptes |
|---|---|---|
| `RetouLink-<version>.apk` (mode démo) | en mémoire, réinitialisées à chaque lancement, aucun réseau requis (sauf fond de carte) | `…@retoulink.tn` / `demo123` (proposés sur l'écran de connexion) |
| `RetouLink-<version>-firebase.apk` | projet Firebase `retoulink` (temps réel) | comptes créés par l'administrateur ou par `tools/create_test_accounts.py` |

1. Copier l'APK sur le téléphone (câble USB, lien de la release GitHub ou Drive).
2. Ouvrir le fichier ; si Android le demande, autoriser l'installation d'applications depuis cette source (**Paramètres → Sécurité → Sources inconnues** ou « Installer des applis inconnues » pour le navigateur / gestionnaire de fichiers).
3. Lancer **RetouLink** (icône bleue avec un colis). Android 6.0 ou plus récent ; Internet nécessaire pour Firebase et les tuiles de la carte.
4. Pour mettre à jour : installer le nouvel APK par-dessus (même signature), sinon désinstaller l'ancien d'abord.

### Construire les APK (équipe)

```bash
flutter pub get
flutter build apk --release --dart-define=DEMO=true   # APK de démo
flutter build apk --release                           # APK Firebase
# fichier produit : build/app/outputs/flutter-apk/app-release.apk (à renommer)
```

L'icône de lancement est générée par `python tools/generate_launcher_icon.py` (Pillow) dans `android/app/src/main/res/mipmap-*/ic_launcher.png`.

## 2. Mode démo ou mode Firebase

| | Mode démo | Mode Firebase |
|---|---|---|
| Quand | `--dart-define=DEMO=true`, ou plateforme sans configuration Firebase (iOS, tests) | Android et Web avec `lib/firebase_options.dart` |
| Données | `lib/core/demo/demo_database.dart` : 7 magasins de la région de Gabès, demandes dans tous les statuts, 4 véhicules, 3 chauffeurs, une tournée du jour pour `chauffeur@retoulink.tn`, quelques notifications | Cloud Firestore |
| Planification (US13) | heuristique locale | Gemini 2.5 Flash via la Cloud Function `planCollection`, heuristique en secours |
| Notifications (US18) | centre de notifications in-app | centre in-app (plan gratuit) + push FCM si la fonction est déployée (plan Blaze) |

Les écrans ne dépendent que des interfaces de dépôt : le comportement est identique dans les deux modes.

## 3. Mettre en place le projet Firebase

Prérequis : [Firebase CLI](https://firebase.google.com/docs/cli) (`npm install -g firebase-tools`), `firebase login`, Node.js 22 pour les fonctions, Python 3 pour le script de comptes.

1. **Projet** : `retoulink` (déjà créé et branché dans `lib/firebase_options.dart`). Pour un autre projet : `flutterfire configure` puis remplacer `PROJECT` et `API_KEY` dans `tools/create_test_accounts.py`.
2. **Authentication** : activer le fournisseur *E-mail/Mot de passe*.
3. **Cloud Firestore** : base `(default)` en mode production.
4. **Premier administrateur** : *Authentication → Ajouter un utilisateur*, puis document `users/{uid}` `{ name, email, role: "admin", active: true }`.
5. **Données de référence** (en tant qu'administrateur dans l'application) : magasins avec zone et coordonnées GPS, véhicules (capacité en colis), dépôt (`settings/depot`), chauffeurs (téléphone, disponibilité).
6. **Comptes de test** :

   ```bash
   python tools/create_test_accounts.py
   ```

   Le script demande l'e-mail et le mot de passe de l'administrateur, puis le mot de passe commun des comptes de test ; il crée ou met à jour `gabes@`, `medenine@`, `fournisseur@` et `chauffeur@retoulink.tn` avec leur document `users/{uid}`. Aucun mot de passe n'est enregistré.

## 4. Règles de sécurité et index

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

(ou copier `firestore.rules` dans *Console → Firestore → Règles*). Points clés du Sprint 3 :

- le chauffeur lit ses collectes (`driverId == uid`) et ne modifie que l'état des arrêts et l'avancement de **sa** collecte (`stops`, `status`, `completedAt`) ;
- il ne peut passer une demande que de « Planifiée » à « Collectée », si elle appartient à sa collecte (statut + une entrée d'historique) ;
- `notifications/{id}` : chacun lit et marque comme lues uniquement les siennes ; création par le responsable logistique ou par le chauffeur de la collecte concernée, horodatage serveur, champs limités ;
- chacun peut enregistrer ses propres jetons d'appareil `users/{uid}.fcmTokens` (et rien d'autre).

## 5. Cloud Functions (plan Blaze)

Les fonctions nécessitent le **plan Blaze** (paiement à l'usage ; le quota gratuit suffit pour la démonstration).

```bash
cd functions
npm install
node --test                                   # tests unitaires (sans dépendance)
firebase functions:secrets:set GEMINI_API_KEY # clé Gemini (Google AI Studio)
firebase deploy --only functions
```

| Fonction | Déclencheur | Rôle |
|---|---|---|
| `planCollection` | appel (callable), région `europe-west1` | proposition de planification par Gemini 2.5 Flash, validée côté serveur (US13) |
| `sendPushOnNotification` | création de `notifications/{id}` | push FCM vers `users/{uid}.fcmTokens`, suppression des jetons invalides (US18) |

Sans déploiement (plan Spark) : la planification utilise l'heuristique locale et les notifications restent visibles dans le centre de notifications de l'application. L'application n'enregistre pas encore de jeton FCM (`firebase_messaging` non intégré) : tant que ce n'est pas fait, `sendPushOnNotification` n'a aucun appareil à notifier.

## 6. Lancer depuis les sources

```bash
flutter pub get
flutter run -d chrome --dart-define=DEMO=true   # navigateur, mode démo
flutter run                                     # téléphone ou émulateur (Firebase)
flutter analyze && flutter test                 # qualité
```
