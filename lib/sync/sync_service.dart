import '../data/visit_repository.dart';
import 'sync_api.dart';

/// Pushes every pending or failed visit to the API. A failure marks the row
/// `failed` and leaves it in the DB; the next run (timer, save, app start,
/// pull-to-refresh) tries it again. Nothing is ever deleted.
class SyncService {
  SyncService(this._repo, this._api);

  final VisitRepository _repo;
  final SyncApi _api;

  Future<void>? _inFlight;
  bool _runAgain = false;

  /// Only one run at a time. A call during a run gets that run's future and
  /// asks for one more pass, so a visit saved mid-sync is not left waiting
  /// for the next 30s tick.
  Future<void> syncPending() {
    if (_inFlight != null) {
      _runAgain = true;
      return _inFlight!;
    }
    return _inFlight = _run().whenComplete(() => _inFlight = null);
  }

  Future<void> _run() async {
    do {
      _runAgain = false;
      for (final visit in await _repo.unsynced()) {
        try {
          await _api.upload(visit);
          await _repo.markSynced(visit.id);
        } catch (e) {
          await _repo.markFailed(visit.id, e.toString());
        }
      }
    } while (_runAgain);
  }
}
