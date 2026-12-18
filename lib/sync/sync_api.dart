import 'dart:math';

import '../models/visit.dart';

class SyncException implements Exception {
  SyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class SyncApi {
  Future<void> upload(Visit visit);
}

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
