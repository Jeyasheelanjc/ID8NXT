import 'dart:async';

import '../../visits/data/models/visit.dart';
import '../../visits/data/visit_repository.dart';
import '../data/visit_api.dart';

/// Connection state derived from actual upload outcomes.
enum SyncStatus { online, offline, syncing }

/// Results from a completed upload pass.
class SyncRunResult {
  /// Creates a sync result with the current local data snapshot.
  const SyncRunResult({
    required this.visits,
    required this.status,
    this.lastSync,
  });

  final List<Visit> visits;
  final SyncStatus status;
  final DateTime? lastSync;
}

/// Coordinates API uploads, retry delays, idempotency, and sync status.
class SyncEngine {
  /// Creates an engine over the visit repository and API.
  SyncEngine({required this.repository, required this.api});

  final VisitRepository repository;
  final FakeVisitApi api;
  final StreamController<SyncStatus> _statusChanges =
      StreamController<SyncStatus>.broadcast();
  final Set<Timer> _retryTimers = {};
  Future<SyncRunResult>? _activeRun;
  bool _deviceConnected = false;
  bool _rerun = false;
  bool _forceNext = false;
  bool _uploadFailed = false;
  bool _closed = false;
  DateTime? lastSync;
  SyncStatus status = SyncStatus.offline;

  /// Emits status changes to the view model and shared header.
  Stream<SyncStatus> get statusChanges => _statusChanges.stream;

  /// Sets the latest device network signal without overriding upload failures.
  void updateConnectivity(bool connected) {
    _deviceConnected = connected;
    if (!connected) {
      _setStatus(SyncStatus.offline);
    } else if (!_uploadFailed && !api.offline && !api.simulateErrors) {
      _setStatus(SyncStatus.online);
    }
  }

  /// Updates demo network switches without claiming server reachability.
  void setSimulation({bool? offline, bool? errors}) {
    if (offline != null) api.offline = offline;
    if (errors != null) api.simulateErrors = errors;
    if (api.offline || api.simulateErrors) {
      _uploadFailed = true;
      _setStatus(SyncStatus.offline);
    }
  }

  /// Runs pending uploads serially, optionally ignoring their retry deadlines.
  Future<SyncRunResult> sync({bool force = false}) {
    final active = _activeRun;
    if (active != null) {
      _rerun = true;
      _forceNext = _forceNext || force;
      return active.then((result) async {
        // Let the active run's completion callback clear _activeRun first.
        await Future<void>.delayed(Duration.zero);
        if (_rerun && !_closed) {
          final queuedForce = _forceNext;
          _rerun = false;
          _forceNext = false;
          return sync(force: queuedForce);
        }
        return result;
      });
    }
    late final Future<SyncRunResult> trackedRun;
    trackedRun = _run(force: force).whenComplete(() {
      if (identical(_activeRun, trackedRun)) _activeRun = null;
    });
    _activeRun = trackedRun;
    return trackedRun;
  }

  /// Performs upload passes until no queued pass remains.
  Future<SyncRunResult> _run({required bool force}) async {
    var forceThisPass = force;
    do {
      _rerun = false;
      final pending = await repository.getVisits(synced: false);
      if (!_deviceConnected) {
        _uploadFailed = true;
        _setStatus(SyncStatus.offline);
        if (_rerun) {
          forceThisPass = _forceNext;
          _forceNext = false;
          continue;
        }
        break;
      }
      if (pending.isEmpty) {
        if (!api.offline && !api.simulateErrors && !_uploadFailed) {
          _setStatus(SyncStatus.online);
        }
        if (_rerun) {
          forceThisPass = _forceNext;
          _forceNext = false;
          continue;
        }
        break;
      }

      final ready = <Visit>[];
      for (final visit in pending) {
        if (forceThisPass || api.offline || api.simulateErrors) {
          ready.add(visit);
          continue;
        }
        final retryAt = await repository.nextRetryAt(visit.id);
        if (retryAt == null || !DateTime.now().isBefore(retryAt)) {
          ready.add(visit);
        }
      }
      if (ready.isEmpty) {
        _setStatus(_uploadFailed ? SyncStatus.offline : SyncStatus.online);
        if (_rerun) {
          forceThisPass = _forceNext;
          _forceNext = false;
          continue;
        }
        break;
      }

      _setStatus(SyncStatus.syncing);
      var anyFailure = false;
      for (final visit in ready) {
        if (!_deviceConnected) {
          anyFailure = true;
          _uploadFailed = true;
          _setStatus(SyncStatus.offline);
          break;
        }
        try {
          await api.upload(visit);
          await repository.markSynced(visit.id);
          lastSync = DateTime.now();
          _uploadFailed = false;
        } catch (error) {
          anyFailure = true;
          _uploadFailed = true;
          final seconds = _retrySeconds(visit.attempts);
          await repository.markFailed(
            visit,
            error.toString(),
            DateTime.now().add(Duration(seconds: seconds)),
          );
          _scheduleRetry(seconds);
        }
      }

      if (anyFailure || api.offline || api.simulateErrors) {
        _uploadFailed = true;
        _setStatus(SyncStatus.offline);
      } else if (_deviceConnected) {
        _uploadFailed = false;
        _setStatus(SyncStatus.online);
      }
      forceThisPass = _forceNext;
      _forceNext = false;
    } while (_rerun);

    return SyncRunResult(
      visits: await repository.getVisits(),
      status: status,
      lastSync: lastSync,
    );
  }

  /// Calculates the next retry delay, capped at 60 seconds.
  int _retrySeconds(int attempt) => attempt >= 5 ? 60 : 2 << attempt;

  /// Schedules a retry when the backoff deadline arrives.
  void _scheduleRetry(int seconds) {
    late final Timer timer;
    timer = Timer(Duration(seconds: seconds), () {
      _retryTimers.remove(timer);
      if (!_closed) unawaited(sync());
    });
    _retryTimers.add(timer);
  }

  /// Publishes a new status only when it changes.
  void _setStatus(SyncStatus value) {
    if (_closed || status == value) return;
    status = value;
    _statusChanges.add(value);
  }

  /// Cancels retry timers and closes the status stream.
  Future<void> close() async {
    _closed = true;
    for (final timer in _retryTimers) {
      timer.cancel();
    }
    _retryTimers.clear();
    await _statusChanges.close();
  }
}
