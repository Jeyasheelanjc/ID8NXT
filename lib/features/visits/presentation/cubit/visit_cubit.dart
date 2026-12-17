import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../../../sync/data/auto_sync_settings.dart';
import '../../../sync/domain/sync_engine.dart';
import '../../data/models/visit.dart';
import '../../data/visit_repository.dart';

/// Immutable view state for logs, reports, and the connection indicator.
class VisitState {
  /// Creates a snapshot of saved visits and connection state.
  const VisitState({
    this.visits = const [],
    this.connected = false,
    this.offline = false,
    this.simulateErrors = false,
    this.autoSync = true,
    this.syncStatus = SyncStatus.offline,
    this.lastSync,
  });

  final List<Visit> visits;
  final bool connected;
  final bool offline;
  final bool simulateErrors;
  final bool autoSync;
  final SyncStatus syncStatus;
  final DateTime? lastSync;

  /// Copies state while replacing only supplied values.
  VisitState copyWith({
    List<Visit>? visits,
    bool? connected,
    bool? offline,
    bool? simulateErrors,
    bool? autoSync,
    SyncStatus? syncStatus,
    DateTime? lastSync,
  }) => VisitState(
    visits: visits ?? this.visits,
    connected: connected ?? this.connected,
    offline: offline ?? this.offline,
    simulateErrors: simulateErrors ?? this.simulateErrors,
    autoSync: autoSync ?? this.autoSync,
    syncStatus: syncStatus ?? this.syncStatus,
    lastSync: lastSync ?? this.lastSync,
  );
}

/// View model that coordinates form actions, local storage, and sync updates.
class VisitCubit extends Cubit<VisitState> with WidgetsBindingObserver {
  /// Creates the Cubit and starts loading storage and connectivity.
  VisitCubit({
    required this.repository,
    required this.syncEngine,
    required this.connectivityService,
    required this.autoSyncSettings,
  }) : super(VisitState(syncStatus: syncEngine.status)) {
    WidgetsBinding.instance.addObserver(this);
    _connectivitySubscription = connectivityService.connectionChanges.listen(
      _onConnectivityChanged,
    );
    _syncStatusSubscription = syncEngine.statusChanges.listen((status) {
      if (!isClosed) emit(state.copyWith(syncStatus: status));
    });
    _ready = _initialize();
  }

  final VisitRepository repository;
  final SyncEngine syncEngine;
  final ConnectivityService connectivityService;
  final AutoSyncSettings autoSyncSettings;
  late final Future<void> _ready;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<SyncStatus>? _syncStatusSubscription;

  /// Completes after the initial local load and connectivity check.
  Future<void> get ready => _ready;

  /// Loads persisted visits before starting an initial server sync.
  Future<void> _initialize() async {
    final visits = await repository.getVisits();
    final autoSync = await autoSyncSettings.load();
    final connected = await connectivityService.checkConnected();
    syncEngine.updateConnectivity(connected);
    if (!isClosed) {
      emit(
        state.copyWith(
          visits: visits,
          autoSync: autoSync,
          connected: connected,
          syncStatus: syncEngine.status,
        ),
      );
    }
    if (connected && autoSync) await sync();
  }

  /// Responds to network changes and uploads queued visits when restored.
  void _onConnectivityChanged(bool connected) {
    final wasConnected = state.connected;
    syncEngine.updateConnectivity(connected);
    emit(state.copyWith(connected: connected, syncStatus: syncEngine.status));
    if (connected && !wasConnected && state.autoSync) {
      unawaited(sync(force: true));
    }
  }

  /// Syncs when the application returns to the foreground.
  @override
  void didChangeAppLifecycleState(AppLifecycleState appState) {
    if (appState == AppLifecycleState.resumed) {
      unawaited(_refreshConnectivityAndSync());
    }
  }

  Future<void> _refreshConnectivityAndSync() async {
    try {
      final connected = await connectivityService.checkConnected();
      if (isClosed) return;
      final wasConnected = state.connected;
      syncEngine.updateConnectivity(connected);
      emit(state.copyWith(connected: connected, syncStatus: syncEngine.status));
      if (connected && state.autoSync) await sync(force: !wasConnected);
    } catch (_) {
      if (isClosed) return;
      syncEngine.updateConnectivity(false);
      emit(state.copyWith(connected: false, syncStatus: SyncStatus.offline));
    }
  }

  /// Validates and stores a new log locally before returning to the form.
  Future<void> addVisit(
    String shop,
    String outcome,
    String note,
    String? photo,
  ) async {
    if (shop.trim().isEmpty) throw ArgumentError('Shop name is required');
    final visit = Visit(
      id: const Uuid().v4(),
      shop: shop.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: DateTime.now().toUtc(),
      photo: photo,
    );
    await repository.saveVisit(visit);
    emit(state.copyWith(visits: [visit, ...state.visits]));
    if (state.autoSync) unawaited(sync());
  }

  /// Updates and persists the auto-sync setting selected from the form.
  Future<void> setAutoSync(bool enabled) async {
    await autoSyncSettings.save(enabled);
    if (isClosed) return;
    emit(state.copyWith(autoSync: enabled));
    if (enabled && state.connected) unawaited(sync(force: true));
  }

  /// Updates simulation controls and immediately retries when failures stop.
  void setSimulation({bool? offline, bool? errors}) {
    final wasSimulating = state.offline || state.simulateErrors;
    syncEngine.setSimulation(offline: offline, errors: errors);
    final isOffline = syncEngine.api.offline;
    final hasErrors = syncEngine.api.simulateErrors;
    emit(
      state.copyWith(
        offline: isOffline,
        simulateErrors: hasErrors,
        syncStatus: syncEngine.status,
      ),
    );
    if (wasSimulating && !isOffline && !hasErrors) {
      unawaited(sync(force: true));
    }
  }

  /// Runs the sync engine then refreshes the local log snapshot.
  Future<SyncRunResult> sync({
    bool force = false,
    bool ignoreDelay = false,
  }) async {
    final result = await syncEngine.sync(force: force || ignoreDelay);
    if (!isClosed) {
      emit(
        state.copyWith(
          visits: result.visits,
          lastSync: result.lastSync,
          syncStatus: result.status,
        ),
      );
    }
    return result;
  }

  /// Removes observers and closes owned service subscriptions.
  @override
  Future<void> close() async {
    WidgetsBinding.instance.removeObserver(this);
    await _connectivitySubscription?.cancel();
    await _syncStatusSubscription?.cancel();
    await syncEngine.close();
    return super.close();
  }
}
