import 'dart:async';

import 'package:field_visit_logger/core/database/visit_store.dart';
import 'package:field_visit_logger/core/network/connectivity_service.dart';
import 'package:field_visit_logger/features/sync/data/visit_api.dart';
import 'package:field_visit_logger/features/sync/data/auto_sync_settings.dart';
import 'package:field_visit_logger/features/sync/domain/sync_engine.dart';
import 'package:field_visit_logger/features/visits/data/models/visit.dart';
import 'package:field_visit_logger/features/visits/data/visit_repository.dart';
import 'package:field_visit_logger/features/visits/domain/visit_date_filter.dart';
import 'package:field_visit_logger/features/visits/presentation/cubit/visit_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TestConnectivityService implements ConnectivityService {
  _TestConnectivityService(this.connected);

  bool connected;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  @override
  Future<bool> checkConnected() async => connected;

  @override
  Stream<bool> get connectionChanges => _changes.stream;

  void setConnected(bool value) {
    connected = value;
    _changes.add(value);
  }

  Future<void> close() => _changes.close();
}

class _MemoryAutoSyncSettings implements AutoSyncSettings {
  _MemoryAutoSyncSettings(this.enabled);

  bool enabled;

  @override
  Future<bool> load() async => enabled;

  @override
  Future<void> save(bool value) async => enabled = value;
}

class _Fixture {
  _Fixture({
    required this.store,
    required this.repository,
    required this.api,
    required this.engine,
    required this.connectivity,
    required this.settings,
    required this.cubit,
  });

  final VisitStore store;
  final VisitRepository repository;
  final FakeVisitApi api;
  final SyncEngine engine;
  final _TestConnectivityService connectivity;
  final _MemoryAutoSyncSettings settings;
  final VisitCubit cubit;

  Future<void> close() async {
    await cubit.close();
    await store.close();
    await connectivity.close();
  }
}

Future<_Fixture> _fixture({bool connected = true}) async {
  final store = VisitStore(
    databaseFactory: databaseFactoryFfi,
    databasePath: inMemoryDatabasePath,
  );
  await store.open();
  final repository = VisitRepository(store);
  final api = FakeVisitApi(uploadDelay: Duration.zero);
  final engine = SyncEngine(repository: repository, api: api);
  final connectivity = _TestConnectivityService(connected);
  final settings = _MemoryAutoSyncSettings(true);
  final cubit = VisitCubit(
    repository: repository,
    syncEngine: engine,
    connectivityService: connectivity,
    autoSyncSettings: settings,
  );
  final fixture = _Fixture(
    store: store,
    repository: repository,
    api: api,
    engine: engine,
    connectivity: connectivity,
    settings: settings,
    cubit: cubit,
  );
  await cubit.ready;
  return fixture;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('online form save uploads and clears the pending flag', () async {
    final f = await _fixture();
    addTearDown(f.close);

    await f.cubit.addVisit('City Mart', 'order_placed', 'Weekly order', null);
    await f.cubit.sync(force: true);

    final saved = await f.repository.getVisits();
    expect(saved, hasLength(1));
    expect(saved.single.synced, isTrue);
    expect(f.api.acceptedIds, hasLength(1));
    expect(f.cubit.state.syncStatus, SyncStatus.online);
  });

  test(
    'simulated offline save stays local, then syncs immediately online',
    () async {
      final f = await _fixture();
      addTearDown(f.close);
      f.cubit.setSimulation(offline: true);

      await f.cubit.addVisit('Lakshmi Stores', 'follow_up', '', null);
      await f.cubit.sync(force: true);
      var saved = await f.repository.getVisits();
      expect(saved.single.synced, isFalse);
      expect(saved.single.error, contains('Simulated offline mode'));
      expect(f.cubit.state.syncStatus, SyncStatus.offline);

      f.cubit.setSimulation(offline: false);
      await f.cubit.sync(force: true);
      saved = await f.repository.getVisits();
      expect(saved.single.synced, isTrue);
      expect(f.cubit.state.syncStatus, SyncStatus.online);
    },
  );

  test('auto-sync off waits until Sync Now is used', () async {
    final f = await _fixture(connected: false);
    addTearDown(f.close);
    await f.cubit.setAutoSync(false);

    await f.cubit.addVisit('Corner Shop', 'follow_up', '', null);
    f.connectivity.setConnected(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(f.settings.enabled, isFalse);
    expect((await f.repository.getVisits()).single.synced, isFalse);
    expect(f.api.uploadRequests, 0);

    await f.cubit.sync(force: true);
    expect((await f.repository.getVisits()).single.synced, isTrue);
  });

  test(
    'failed upload reports offline even when the phone has a network',
    () async {
      final f = await _fixture();
      addTearDown(f.close);
      f.api.simulateErrors = true;
      await f.cubit.addVisit('ARS', 'order_placed', 'Wholesale', null);
      await f.cubit.sync(force: true);

      expect(f.cubit.state.connected, isTrue);
      expect(f.cubit.state.syncStatus, SyncStatus.offline);
      expect((await f.repository.getVisits()).single.synced, isFalse);
    },
  );

  test(
    'restored connectivity retries queued visits without duplicates',
    () async {
      final f = await _fixture(connected: false);
      addTearDown(f.close);

      await f.cubit.addVisit('City Mart', 'shop_closed', '', null);
      await f.cubit.sync();
      expect((await f.repository.getVisits()).single.synced, isFalse);

      f.connectivity.setConnected(true);
      await f.cubit.sync(force: true);
      final saved = await f.repository.getVisits();
      expect(saved.single.synced, isTrue);
      expect(f.api.acceptedIds, hasLength(1));
    },
  );

  test(
    'resume rechecks connectivity and syncs after the network returns',
    () async {
      final f = await _fixture(connected: false);
      addTearDown(f.close);

      await f.cubit.addVisit('City Mart', 'order_placed', 'Weekly order', null);
      expect((await f.repository.getVisits()).single.synced, isFalse);
      expect(f.cubit.state.connected, isFalse);

      // Model a network change missed while the app was suspended: update the
      // actual device reading without delivering the connectivity stream event.
      f.connectivity.connected = true;
      f.cubit.didChangeAppLifecycleState(AppLifecycleState.resumed);
      for (var attempt = 0; attempt < 40; attempt++) {
        if ((await f.repository.getVisits()).single.synced) break;
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }

      expect(f.cubit.state.connected, isTrue);
      expect(
        (await f.repository.getVisits()).single.synced,
        isTrue,
        reason: 'requests=${f.api.uploadRequests}, status=${f.engine.status}',
      );
      expect(f.cubit.state.syncStatus, SyncStatus.online);
    },
  );

  test('lost upload reply retries with the same idempotency key', () async {
    final f = await _fixture();
    addTearDown(f.close);
    f.api.loseNextReply = true;

    await f.cubit.addVisit('ARS', 'order_placed', 'Wholesale', null);
    await f.cubit.sync(force: true);

    final saved = await f.repository.getVisits();
    expect(saved.single.synced, isTrue);
    expect(f.api.uploadRequests, 2);
    expect(f.api.acceptedIds, hasLength(1));
  });

  test('database errors are mapped to a safe form message', () async {
    final repository = VisitRepository(_FailingVisitStore());
    final visit = Visit(
      id: 'test-id',
      shop: 'Shop',
      outcome: 'order_placed',
      note: '',
      createdAt: DateTime.now().toUtc(),
    );

    await expectLater(
      repository.saveVisit(visit),
      throwsA(
        isA<VisitStorageException>().having(
          (error) => error.toString(),
          'safe message',
          contains('Could not save this log'),
        ),
      ),
    );
  });

  test('local day filter includes midnight and excludes adjacent dates', () {
    final day = DateTime(2026, 12, 17);
    final start = DateTime(2026, 12, 17).toUtc();
    final end = DateTime(2026, 12, 18).toUtc();
    final visits = [
      _visit('before', start.subtract(const Duration(milliseconds: 1))),
      _visit('at-start', start),
      _visit('before-end', end.subtract(const Duration(milliseconds: 1))),
      _visit('at-end', end),
    ];

    final matches = VisitDateFilter.forLocalDay(visits, day);
    expect(matches.map((visit) => visit.id), ['at-start', 'before-end']);
  });
}

class _FailingVisitStore extends VisitStore {
  /// Creates a store that simulates a local write failure.
  _FailingVisitStore() : super();

  /// Throws a low-level exception to verify safe error mapping.
  @override
  Future<void> save(Visit visit) async => throw StateError('SQLite internals');
}

Visit _visit(String id, DateTime createdAt) => Visit(
  id: id,
  shop: 'Shop $id',
  outcome: 'order_placed',
  note: '',
  createdAt: createdAt,
);
