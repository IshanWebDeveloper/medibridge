# MediBridge app

Flutter app for MediBridge. It turns a photo of a prescription or lab report into a plain-English action plan: what each medicine is for, how to take it, warning signs to watch for, and questions to ask at the next appointment.

The app talks to Firebase (Auth and Firestore) directly. All AI calls go through the proxy in `../server` (`POST /api/translate`). 

## Features

- Sign in and register with email and password (Firebase Auth).
- Capture: take a photo of a prescription or lab report, or hold the photo box to pick one from the gallery. The visit is saved as "To translate", even offline.
- Visit detail: Translate sends the photo to the proxy and shows the plain-English plan with each medicine, what to watch for and 3 suggested questions. A medicine whose purpose and side effects come from openFDA says so. If translating fails, you can try again, retake the photo, fill the visit in by hand or delete it. Tap the photo to see it full screen.
- From a visit, "Add to my medicines" opens the medicine form already filled in, and each suggested question can be added to the next appointment.
- Visits, Medications and Appointments: add, edit and delete, with search on Visits.
- Today: a week strip to pick a day, that day's doses grouped by time with Taken and Skipped, past days shown as taken, skipped or missed, and the next appointment.
- Profile in the drawer (name, email, About, Log out), an offline banner, and light and dark themes that follow the phone's setting.

## Tech stack

| Concern        | Package                                                               |
| -------------- | --------------------------------------------------------------------- |
| State          | `flutter_riverpod` (`Provider`, `StreamProvider`, `NotifierProvider`) |
| Navigation     | `go_router` (bottom tabs in a shell route)                            |
| Auth           | `firebase_auth`                                                       |
| Data           | `cloud_firestore` (offline cache is on by default on Android)         |
| Proxy calls    | `dio`                                                                 |
| Photos         | `image_picker`, `path_provider`                                       |
| Offline banner | `connectivity_plus`                                                   |
| Week strip     | `table_calendar`                                                      |
| Formatting     | `intl`                                                                |

## Project structure

```
lib/
  main.dart          app entry, Firebase init, ProviderScope, theme
  models/            Medication, Appointment, Visit, DoseLog (fromMap / toMap)
  services/          auth, Firestore, the proxy call and photo storage
  providers/         state and actions (Riverpod)
  screens/           one widget per screen, UI only
  widgets/           shared UI parts (app bar, drawer, week strip, dose and medicine cards, state views)
  utils/             router, theme, validators, formatters, day schedule
test/
  utils_test.dart    validators and formatters
  schedule_test.dart building a day's doses from medicines and dose logs
```

The app follows MVVM. Screens and widgets only build UI, providers hold state and actions, and services are the only code that talks to Firebase or the proxy.

## Data

All user data lives under the signed-in user:

```
users/{uid}/medications/{id}
users/{uid}/appointments/{id}
users/{uid}/visits/{id}
users/{uid}/doseLogs/{id}
```

Firestore rules (`../firestore.rules`) only let a user read and write their own `users/{uid}` tree. The UI never awaits a Firestore write. It starts the write and lets the Firestore stream update the screen, so the app keeps working offline. Photos are saved in the app's folder on the phone and are never uploaded to Firebase.

## Getting started

You need the Flutter SDK (Dart `^3.13.7`) and an Android emulator or device.

1. Put the Firebase Android config at `android/app/google-services.json`.
2. Install the packages and run the app:

```
flutter pub get
flutter run
```

## Running the app

Run these from the `app/` folder. List the connected devices and emulators first:

```
flutter devices
```

Debug mode (hot reload with `r`, hot restart with `R`, quit with `q`):

```
flutter run --debug
flutter run --debug -d <device-id>    # pick a device when more than one is connected
```

Release mode on a device:

```
flutter run --release -d <device-id>
```

Build the release APK and install it on a connected device:

```
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Checks

```
flutter analyze
flutter test
dart format --output=none --set-exit-if-changed .
```

## Demo data

`../scripts/seed.mjs` fills one account with demo medicines, visits, appointments and dose logs. Run it from the repo root (not `app/`), with Node 18 or later:

```
pnpm run seed           # add the demo data
pnpm run seed:reset     # delete all of the account's data, then add the demo data
pnpm run seed:delete    # delete all of the account's data
```

It reads the login from environment variables (PowerShell):

```
$env:SEED_EMAIL = "demo@medibridge.test"
$env:SEED_PASSWORD = "your-password"
$env:SEED_NAME = "Demo user"     # optional, used only when the account is created
```

You can pass `--email`, `--password` and `--name` instead, for example `pnpm run seed:reset --email demo@medibridge.test --password your-password`.

- `seed` and `seed:reset` create the account first if it doesn't exist.
- `seed:reset` and `seed:delete` ask you to type `yes` first. Add `--yes` to skip the question.
- The script signs in as that user, so the normal Firestore rules apply and it can only change that account's own data. The login itself is never deleted.
- Dates are relative to the day you run it. Run `seed:reset` again before a demo or screenshots so today's doses look right.

## Release build

```
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.
