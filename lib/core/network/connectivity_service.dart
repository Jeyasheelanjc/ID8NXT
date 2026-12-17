import 'package:connectivity_plus/connectivity_plus.dart';

/// Describes the device network signal used to decide when uploads can run.
abstract interface class ConnectivityService {
  /// Reads whether a network interface is currently available.
  Future<bool> checkConnected();

  /// Emits device connectivity changes.
  Stream<bool> get connectionChanges;
}

/// Reads network-interface state from connectivity_plus.
class ConnectivityPlusService implements ConnectivityService {
  /// Creates a connectivity service.
  ConnectivityPlusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  /// Returns whether any network interface is available.
  @override
  Future<bool> checkConnected() async =>
      (await _connectivity.checkConnectivity()).any(
        (result) => result != ConnectivityResult.none,
      );

  /// Maps connectivity_plus updates to a simple connected value.
  @override
  Stream<bool> get connectionChanges => _connectivity.onConnectivityChanged.map(
    (results) => results.any((r) => r != ConnectivityResult.none),
  );
}
