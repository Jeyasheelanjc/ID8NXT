import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/visits/data/models/visit.dart';

/// Opens and manages the offline SQLite visit database.
class VisitStore {
  /// Creates a store that can use an injected database factory and path in tests.
  VisitStore({DatabaseFactory? databaseFactory, String? databasePath})
    : _factory = databaseFactory,
      _databasePath = databasePath;

  final DatabaseFactory? _factory;
  final String? _databasePath;
  Database? _db;

  /// Opens the database and creates the visit table and index.
  Future<void> open() async {
    final path =
        _databasePath ??
        p.join((await getApplicationDocumentsDirectory()).path, 'visits.db');
    _db = await (_factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE visits (id TEXT PRIMARY KEY, shop_name TEXT NOT NULL, outcome TEXT NOT NULL, note TEXT NOT NULL DEFAULT \'\', photo_path TEXT, created_at INTEGER NOT NULL, is_synced INTEGER NOT NULL DEFAULT 0 CHECK (is_synced IN (0,1)), synced_at INTEGER, attempt_count INTEGER NOT NULL DEFAULT 0, last_error TEXT, next_retry_at INTEGER)',
          );
          await db.execute(
            'CREATE INDEX idx_visits_sync ON visits (is_synced, created_at)',
          );
        },
      ),
    );
  }

  /// Returns visits newest first, optionally filtered by sync state.
  Future<List<Visit>> all({bool? synced}) async {
    final rows = await _db!.query(
      'visits',
      where: synced == null ? null : 'is_synced = ?',
      whereArgs: synced == null ? null : [synced ? 1 : 0],
      orderBy: 'created_at DESC',
    );
    return rows.map(Visit.fromMap).toList();
  }

  /// Persists a visit before any network attempt.
  Future<void> save(Visit visit) async => _db!.insert(
    'visits',
    visit.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  /// Marks a visit as uploaded and clears its previous error.
  Future<void> markSynced(String id) async => _db!.update(
    'visits',
    {
      'is_synced': 1,
      'synced_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      'last_error': null,
      'next_retry_at': null,
    },
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Records a failed attempt and its next retry time.
  Future<void> markFailed(Visit visit, String error, DateTime retryAt) async =>
      _db!.update(
        'visits',
        {
          'attempt_count': visit.attempts + 1,
          'last_error': error,
          'next_retry_at': retryAt.millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [visit.id],
      );

  /// Returns the next retry timestamp for a visit.
  Future<DateTime?> nextRetryAt(String id) async {
    final rows = await _db!.query(
      'visits',
      columns: ['next_retry_at'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    final value = rows.first['next_retry_at'] as int?;
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  /// Closes the database connection.
  Future<void> close() async => _db?.close();
}
