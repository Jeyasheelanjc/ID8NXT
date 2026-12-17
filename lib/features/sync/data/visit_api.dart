import 'dart:io';
import '../../visits/data/models/visit.dart';

/// Defines the upload boundary so a server implementation can replace the fake.
abstract interface class VisitApi {
  /// Uploads one visit using its UUID as an idempotency key.
  Future<void> upload(Visit visit);
}

/// In-memory API used by default for a one-command offline demo.
class FakeVisitApi implements VisitApi {
  final Set<String> _accepted = {};
  bool offline = false, simulateErrors = false;
  bool loseNextReply = false;
  int uploadRequests = 0;

  /// Returns the unique IDs accepted by the simulated server.
  Set<String> get acceptedIds => Set.unmodifiable(_accepted);

  /// Creates a fake service with configurable upload latency.
  FakeVisitApi({this.uploadDelay = const Duration(milliseconds: 350)});
  final Duration uploadDelay;

  /// Simulates network delay, offline errors, and idempotent server storage.
  @override
  Future<void> upload(Visit visit) async {
    uploadRequests++;
    await Future<void>.delayed(uploadDelay);
    if (offline) {
      throw const SocketException('Simulated offline mode');
    }
    if (simulateErrors) {
      throw const HttpException('Simulated server error (503)');
    }
    if (_accepted.contains(visit.id)) return;
    _accepted.add(visit.id);
    if (loseNextReply) {
      loseNextReply = false;
      throw const SocketException('Upload reply was lost');
    }
  }
}
