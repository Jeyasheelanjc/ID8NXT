# ID8NXT Field Visit Logger

ID8NXT (shown in the app as **FieldLog**) is an offline-first Flutter app for recording field visits. Each visit is saved to the device's SQLite database before any network upload is attempted.

## Features

- Add a visit with a shop, outcome, note, and optional photo.
- Browse local-day logs and see whether each visit is synced or waiting.
- Keep visits queued offline and retry failed uploads with backoff.
- Choose automatic or manual sync in the **Settings** tab. When automatic sync is off, use **Sync Now** in **Unsynced**.
- Filter reports by date, outcome, and sync status, then export CSV or PDF using the system share sheet.
- Show live connectivity and sync status in the shared app header.

## Requirements

- Flutter SDK whose bundled Dart SDK satisfies the constraint in `pubspec.yaml` (Dart `^3.9.2`).
- Android Studio/Android SDK for Android builds, or Xcode on macOS for iOS builds.
- A connected device or running emulator for `flutter run`.

Check the local Flutter setup with:

```sh
flutter doctor
```

## Run the app

From the project root:

```sh
flutter pub get
flutter devices
flutter run
```

To select a particular device:

```sh
flutter run -d <device-id>
```

For a debug Android APK:

```sh
flutter build apk --debug
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

## Project workflow

1. Open **Add Visit** with the center `+` button and enter the shop, outcome, optional note, and optional photo.
2. The app writes the visit to SQLite on the phone first and shows a save toast. A photo is copied into the app's private documents directory.
3. With **Auto sync on**, the app attempts uploads when online and rechecks connectivity when it resumes. With **Auto sync off**, logs stay queued until **Sync Now** is pressed in **Unsynced**.
4. A successful upload marks the local visit as synced. Failed uploads remain stored, show as waiting, and are retried using exponential backoff.
5. Open **Reports** to filter the local visit list and share a CSV or PDF export.

## Architecture

The app follows a feature-oriented MVVM structure. Screens are the views, `VisitCubit` is the view model/state holder, repositories separate feature logic from storage, and services handle SQLite, connectivity, preferences, and uploads.

```text
lib/
  app/                         app shell, navigation, theme
  core/database/               SQLite visit store
  core/network/                connectivity service
  features/visits/
    data/                      visit model and repository
    domain/                    local-day filtering
    presentation/              Cubit and Logs/Unsynced/Add Visit screens
  features/sync/
    data/                      upload API and auto-sync preferences
    domain/                    upload queue, status, and retry engine
  features/reports/presentation/ CSV/PDF reports and filter/export sheets
  features/settings/presentation/ automatic sync preferences
  shared/widgets/              app header, page frame, reusable visit widgets
```

Data flow:

```text
Screen → VisitCubit → VisitRepository → VisitStore (SQLite)
                           ↓
                      SyncEngine → VisitApi
```

Connectivity changes and app resume events update the status indicator. The auto-sync preference is persisted with `shared_preferences`.

## Tests and analysis

```sh
flutter analyze lib test
flutter test
```

Workflow tests cover online upload, offline queueing and recovery, manual sync with auto-sync disabled, failed upload status, resume-time connectivity refresh, idempotent retries, friendly storage errors, and local-day date filtering.

## Upload service status

The current `VisitApi` implementation is `FakeVisitApi`, an in-memory demo service for exercising success, offline, server-error, and lost-reply behavior. It does not send visits to a production backend. Connect a real API implementation before using the app for production uploads. Visit records and optional photos are stored locally; photo upload is not implemented.

## Design references

The Stitch exports and screen IDs are retained under [`docs/stitch`](docs/stitch/README.md). They are design references; the Flutter interface uses native Material widgets.
