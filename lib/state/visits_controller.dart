import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/visit_repository.dart';
import '../models/visit.dart';
import '../sync/sync_api.dart';
import '../sync/sync_service.dart';

class VisitsController extends ChangeNotifier {
  VisitsController(this._repo, this._sync, this._api);

  static const retryInterval = Duration(seconds: 30);

  final VisitRepository _repo;
  final SyncService _sync;
  final FakeSyncApi _api;
  Timer? _timer;

  List<Visit> today = [];
  int olderUnsynced = 0;
  bool syncing = false;

  bool get offline => _api.offline;

  /// Called once at app start: load from disk, sync now, then every 30s.
  Future<void> start() async {
    await refresh();
    _timer = Timer.periodic(retryInterval, (_) => syncNow());
    unawaited(syncNow());
  }

  Future<void> refresh() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    today = await _repo.visitsSince(startOfDay);
    olderUnsynced = await _repo.countUnsyncedBefore(startOfDay);
    notifyListeners();
  }

  /// Saves locally first (this is what makes the visit safe), then tries to
  /// sync in the background. The form never waits on the network.
  Future<void> logVisit({
    required String shopName,
    required String outcome,
    required String note,
  }) async {
    await _repo.insert(Visit(
      id: const Uuid().v4(),
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: DateTime.now(),
    ));
    await refresh();
    unawaited(syncNow());
  }

  Future<void> syncNow() async {
    syncing = true;
    notifyListeners();
    try {
      await _sync.syncPending();
    } finally {
      syncing = false;
      await refresh();
    }
  }

  void setOffline(bool value) {
    _api.offline = value;
    notifyListeners();
    if (!value) unawaited(syncNow());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
