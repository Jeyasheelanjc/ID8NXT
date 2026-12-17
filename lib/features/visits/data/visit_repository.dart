import 'models/visit.dart';
import '../../../core/database/visit_store.dart';

/// A safe, user-facing message for a failed local visit write.
class VisitStorageException implements Exception {
  /// Creates a storage exception without exposing SQLite internals.
  const VisitStorageException();

  /// Returns a clear message suitable for the form's error toast.
  @override
  String toString() =>
      'Could not save this log on the device. Check available storage and try again.';
}

/// Repository that separates the view model from SQLite details.
class VisitRepository {
  /// Creates a repository backed by the local visit store.
  const VisitRepository(this.store);
  final VisitStore store;

  /// Reads saved visits from local storage.
  Future<List<Visit>> getVisits({bool? synced}) => store.all(synced: synced);

  /// Saves one visit before any upload attempt.
  Future<void> saveVisit(Visit visit) async {
    try {
      await store.save(visit);
    } catch (_) {
      throw const VisitStorageException();
    }
  }

  /// Marks a visit as successfully uploaded.
  Future<void> markSynced(String id) => store.markSynced(id);

  /// Records an upload error and retry deadline.
  Future<void> markFailed(Visit visit, String error, DateTime retryAt) =>
      store.markFailed(visit, error, retryAt);

  /// Reads the scheduled retry time for a visit.
  Future<DateTime?> nextRetryAt(String id) => store.nextRetryAt(id);
}
