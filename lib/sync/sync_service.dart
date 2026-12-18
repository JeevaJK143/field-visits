import '../data/visit_repository.dart';
import 'sync_api.dart';

class SyncService {
  SyncService(this._repo, this._api);

  final VisitRepository _repo;
  final SyncApi _api;

  Future<void>? _inFlight;
  bool _runAgain = false;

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
