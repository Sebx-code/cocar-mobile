# 🚀 Guide de Configuration Supabase — CoCar

## 1. Créer un projet Supabase

1. Aller sur [https://app.supabase.com](https://app.supabase.com)
2. Cliquer **"New project"**
3. Renseigner :
   - **Name** : `cocar`
   - **Database Password** : (choisir un mot de passe fort)
   - **Region** : `West EU (Ireland)` ou le plus proche
4. Cliquer **"Create new project"** et attendre ~2 minutes

---

## 2. Exécuter le schéma SQL

1. Dans le dashboard Supabase → **SQL Editor** → **New query**
2. Copier tout le contenu du fichier `supabase/schema.sql`
3. Coller dans l'éditeur et cliquer **"Run"**

Ce script crée automatiquement :
- ✅ Toutes les tables (profiles, trips, bookings, payments, wallets, messages, etc.)
- ✅ Les triggers (création automatique de profil et wallet à l'inscription)
- ✅ Les politiques RLS (Row Level Security)
- ✅ Les buckets Storage (avatars, vehicles)
- ✅ La configuration Realtime

---

## 3. Récupérer vos clés API

1. Dashboard Supabase → **Settings** → **API**
2. Copier :
   - **Project URL** → `supabaseUrl`
   - **anon / public key** → `supabaseAnonKey`

---

## 4. Configurer l'application Flutter

Ouvrir `lib/utils/supabase_config.dart` et remplacer :

```dart
class SupabaseConfig {
  static const String supabaseUrl = 'https://XXXXXXXXXXXX.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
  static const String avatarsBucket = 'avatars';
  static const String vehiclesBucket = 'vehicles';
}
```

---

## 5. Configurer l'authentification Supabase

1. Dashboard → **Authentication** → **Providers**
2. **Email** : activer "Enable Email Signup"
3. Optionnel : désactiver "Confirm email" pour les tests en dev

### Paramètres recommandés :
- **Minimum password length** : 6
- **Enable email confirmations** : désactivé en dev, activé en production

---

## 6. Installer les dépendances Flutter

```bash
flutter pub get
```

---

## 7. Lancer l'application

```bash
# Android
flutter run -d android

# iOS
flutter run -d ios

# Web (dev)
flutter run -d chrome
```

---

## 8. Configuration Android (Deep Links)

Dans `android/app/src/main/AndroidManifest.xml`, ajouter dans `<activity>` :

```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="io.supabase.cocar" android:host="login-callback" />
</intent-filter>
```

---

## 9. Configuration iOS (Deep Links)

Dans `ios/Runner/Info.plist`, ajouter :

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>io.supabase.cocar</string>
    </array>
  </dict>
</array>
```

---

## 10. Structure de la base de données

| Table | Description |
|-------|-------------|
| `profiles` | Profils utilisateurs (extension de auth.users) |
| `user_vehicles` | Véhicules des conducteurs |
| `user_vehicle_photos` | Photos des véhicules |
| `trips` | Trajets proposés |
| `bookings` | Réservations passagers |
| `payments` | Paiements et transactions |
| `wallets` | Portefeuilles utilisateurs |
| `wallet_transactions` | Historique des transactions |
| `ratings` | Évaluations conducteurs/passagers |
| `notifications` | Notifications en temps réel |
| `conversations` | Conversations de messagerie |
| `conversation_user` | Participants des conversations |
| `messages` | Messages de chat |

---

## 11. Services disponibles

| Service | Fichier | Fonctionnalités |
|---------|---------|-----------------|
| `SupabaseService` | `lib/services/supabase_service.dart` | Init, Storage, helpers |
| `TripService` | `lib/services/trip_service.dart` | CRUD trajets, recherche, realtime |
| `BookingService` | `lib/services/booking_service.dart` | Réservations, confirmation départ |
| `WalletService` | `lib/services/wallet_service.dart` | Wallet, dépôt, retrait, escrow |
| `MessageService` | `lib/services/message_service.dart` | Chat temps réel |
| `NotificationService` | `lib/services/notification_service.dart` | Notifications temps réel |
| `VehicleService` | `lib/services/vehicle_service.dart` | CRUD véhicules, photos |
| `RatingService` | `lib/services/rating_service.dart` | Évaluations |

---

## 12. Fonctionnalités Realtime activées

- 💬 **Messages** : nouveaux messages en temps réel dans les conversations
- 🔔 **Notifications** : réception instantanée des notifications
- 📋 **Bookings** : mise à jour des statuts de réservation
- 🚗 **Trips** : mise à jour des trajets en cours

---

## Dépannage

### Erreur "Invalid API key"
→ Vérifier `supabaseUrl` et `supabaseAnonKey` dans `supabase_config.dart`

### Erreur RLS "permission denied"
→ Vérifier que les politiques RLS ont bien été créées via le script SQL

### Erreur "relation does not exist"
→ Le script SQL n'a pas été exécuté complètement. Relancer depuis le début.

### Images ne s'affichent pas
→ Vérifier que les buckets `avatars` et `vehicles` sont bien créés et publics dans Storage.
