# Field Visit Logger implementation overview

This document records the current implementation. The app is an offline-first Flutter field visit logger built with Cubit and a feature-oriented MVVM structure.

## Screens

- **Logs**: visits created during the current local calendar day.
- **Unsynced**: queued visits, saved errors, and a manual **Sync Now** action.
- **Add Visit**: shop, outcome, optional note and photo; the visit is persisted locally before upload.
- **Reports**: date, outcome, and sync-status filters in a filter sheet; CSV and PDF exports in an export sheet.
- **Settings**: persisted radio selection for automatic sync on or off.

## Data and synchronization

The SQLite `visits` table stores a UUID, shop name, outcome, note, local photo filename, UTC creation time, sync state, retry count, last error, and next retry timestamp. The `VisitCubit` coordinates the screens and services. `VisitRepository` isolates storage operations, and `SyncEngine` uploads pending visits with UUID-based idempotency and exponential retry delays.

Connectivity is rechecked when the app resumes. When auto sync is enabled, queued visits are attempted after connectivity returns. With auto sync disabled, users start uploads from **Unsynced**.

The current upload implementation is `FakeVisitApi` and keeps accepted IDs in memory. A production API and background uploads are not implemented. Photos are kept on the device and are not uploaded.

## Run and verify

```sh
flutter pub get
flutter run
flutter analyze lib test
flutter test
```

See the root [README](../README.md) for setup, architecture, workflow, and build details. The original Stitch screen exports are documented in [docs/stitch/README.md](stitch/README.md).
