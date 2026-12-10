# MediBridge app

Flutter app for MediBridge. It turns a photo of a prescription or lab report into a plain-English action plan: what each medicine is for, how to take it, warning signs to watch for, and questions to ask at the next appointment.

The app talks to Firebase (Auth and Firestore) directly. All AI calls go through the proxy in `../server` (`POST /api/translate`). The app holds no API keys.

## Features

- Email and password sign-in and registration (Firebase Auth)
- Visits: save a visit, view it and edit it, with a status badge such as Waiting
- Medications: add and edit medicines and their dose times
- Appointments: add and edit upcoming appointments
- Today tab, Capture tab and a drawer with Profile, Reminders, Settings, Help, About and Privacy
- Light and dark theme that follows the system setting

Some screens are still placeholders (Today, Capture and the drawer pages).

## Tech stack

| Concern | Package |
|---|---|
| State | `flutter_riverpod` (`Provider`, `StreamProvider`, `NotifierProvider`) |
| Navigation | `go_router` (bottom tabs in a shell route) |
| Auth | `firebase_auth` |
| Data | `cloud_firestore` (offline cache is on by default on Android) |
| Formatting | `intl` |

## Project structure

```
lib/
  main.dart          app entry, Firebase init, ProviderScope, theme
  models/            Medication, Appointment, Visit (fromMap / toMap)
  services/          the only code that imports Firebase (auth, Firestore)
  providers/         state and actions (Riverpod)
  screens/           one widget per screen, UI only
  widgets/           shared UI parts (app bar, drawer, form fields, state views)
  utils/             router, theme, validators, formatters
test/
  utils_test.dart    unit tests for validators and formatters
```

The app follows MVVM. Screens and widgets only build UI, providers hold state and actions, and services are the only code that talks to Firebase.

## Data

All user data lives under the signed-in user:

```
users/{uid}/medications/{id}
users/{uid}/appointments/{id}
users/{uid}/visits/{id}
```

Firestore rules (`../firestore.rules`) only let a user read and write their own `users/{uid}` tree. Writes are not awaited in the UI. The Firestore stream updates the screen, so the app keeps working offline.

## Getting started

You need the Flutter SDK (Dart `^3.13.7`) and an Android emulator or device.

1. Put the Firebase Android config at `android/app/google-services.json`.
2. Install the packages and run the app:

```
flutter pub get
flutter run
```

## Checks

```
flutter analyze
flutter test
dart format --output=none --set-exit-if-changed .
```

## Release build

```
flutter build apk --release
```
