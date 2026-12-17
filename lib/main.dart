import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app.dart';
import 'core/database/visit_store.dart';
import 'core/network/connectivity_service.dart';
import 'features/sync/data/visit_api.dart';
import 'features/sync/data/auto_sync_settings.dart';
import 'features/sync/domain/sync_engine.dart';
import 'features/visits/data/visit_repository.dart';
import 'features/visits/presentation/cubit/visit_cubit.dart';

/// Opens local storage and launches FieldLog.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = VisitStore();
  await store.open();
  final repository = VisitRepository(store);
  final api = FakeVisitApi();
  final syncEngine = SyncEngine(repository: repository, api: api);
  final connectivityService = ConnectivityPlusService();
  runApp(
    BlocProvider(
      create: (_) => VisitCubit(
        repository: repository,
        syncEngine: syncEngine,
        connectivityService: connectivityService,
        autoSyncSettings: const SharedPreferencesAutoSyncSettings(),
      ),
      child: const FieldVisitApp(),
    ),
  );
}
