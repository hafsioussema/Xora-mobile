# PromptChain Mobile

Application mobile Flutter pour la plateforme PromptChain

## Architecture MVVM

```
lib/
├── main.dart                  # Point d'entrée de l'application
├── models/                    # Modèles de données
│   ├── user_model.dart
│   ├── auth_response_model.dart
│   └── auth_request_model.dart
├── services/                  # Services (API, Storage)
│   ├── api_service.dart
│   └── local_storage_service.dart
├── repositories/              # Repositories (logique métier)
│   └── auth_repository.dart
├── viewmodels/               # ViewModels (logique UI)
│   └── auth_viewmodel.dart
└── screens/                  # Écrans UI
    ├── auth/
    │   ├── login_screen.dart
    │   └── register_screen.dart
    └── dashboard/
        └── dashboard_screen.dart
```

## Installation

### Prérequis
- Flutter SDK 3.0+
- Dart 3.0+

### Setup

```bash
flutter pub get
```

### Configuration

Éditer le fichier `lib/services/api_service.dart` pour configurer l'API URL:

```dart
final String baseUrl = const String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:3001/api',
);
```

## Démarrage

### Mode développement

```bash
flutter run
```

### Mode release

```bash
flutter run --release
```

## Fonctionnalités

- ✓ Authentification JWT
- ✓ Gestion des tokens (access + refresh)
- ✓ Stockage local des données (SharedPreferences)
- ✓ Écrans de login et registration
- ✓ Dashboard utilisateur
- ✓ Architecture MVVM propre
- ✓ Gestion d'erreurs robuste

## Technologies

- **Framework**: Flutter
- **State Management**: Provider
- **HTTP Client**: Dio
- **Storage**: SharedPreferences, Hive
- **Architecture**: MVVM
- **JWT**: jwt_decoder

## Commandes utiles

```bash
# Générer le code Hive
flutter pub run build_runner build

# Nettoyer le cache
flutter clean

# Vérifier l'analyse du code
flutter analyze

# Format du code
dart format .

# Construire APK (Android)
flutter build apk --release

# Construire IPA (iOS)
flutter build ipa --release
```

## Structure des données

### User Model
```dart
{
  "id": "string",
  "email": "string",
  "firstName": "string",
  "lastName": "string",
  "role": "user|admin|developer",
  "bio": "string",
  "walletAddress": "string|null"
}
```

### Auth Response
```dart
{
  "access_token": "string",
  "refresh_token": "string",
  "user": UserModel
}
```
