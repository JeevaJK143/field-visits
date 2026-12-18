import 'dart:math';

import '../models/visit.dart';

class SyncException implements Exception {
  SyncException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What the app needs from a backend: upload one visit, throw on failure.
abstract class SyncApi {
  Future<void> upload(Visit visit);
}

/// Stand-in for a real server. Slow, sometimes fails, and can be switched
/// fully offline from the app bar to simulate "no signal".
class FakeSyncApi implements SyncApi {
  FakeSyncApi({
    this.failureRate = 0.3,
    this.latency = const Duration(milliseconds: 600),
    Random? random,
  }) : _random = random ?? Random();

  final double failureRate;
  final Duration latency;
  final Random _random;

  bool offline = false;

  /// The "server" store, keyed by visit id. Re-uploading the same id
  /// overwrites rather than duplicates (idempotent).
  final Map<String, Visit> received = {};

  @override
  Future<void> upload(Visit visit) async {
    await Future<void>.delayed(latency);
    if (offline) throw SyncException('No network');
    if (_random.nextDouble() < failureRate) {
      throw SyncException('Server error (simulated)');
    }
    received[visit.id] = visit;
  }
}
