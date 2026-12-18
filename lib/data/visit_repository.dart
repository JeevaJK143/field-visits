import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/visit.dart';

/// Visits stored on the phone in SQLite. The local DB is the source of truth;
/// the server only ever receives copies.
class VisitRepository {
  VisitRepository._(this._db);

  final Database _db;

  /// [factory] and [path] are injectable so tests can use sqflite_common_ffi.
  static Future<VisitRepository> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'visits.db');
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute('''
          CREATE TABLE visits (
            id TEXT PRIMARY KEY,
            shop_name TEXT NOT NULL,
            outcome TEXT NOT NULL,
            note TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            sync_status TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )
        '''),
      ),
    );
    return VisitRepository._(db);
  }

  Future<void> insert(Visit visit) => _db.insert('visits', visit.toRow());

  Future<Visit?> byId(String id) async {
    final rows = await _db.query('visits', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Visit.fromRow(rows.first);
  }

  /// Visits created at or after [start], newest first.
  Future<List<Visit>> visitsSince(DateTime start) async {
    final rows = await _db.query(
      'visits',
      where: 'created_at >= ?',
      whereArgs: [start.millisecondsSinceEpoch],
      orderBy: 'created_at DESC',
    );
    return rows.map(Visit.fromRow).toList();
  }

  /// Unsynced visits from before [start]. They are not on the Today screen
  /// but still retry, so the screen shows how many there are.
  Future<int> countUnsyncedBefore(DateTime start) async {
    final rows = await _db.rawQuery(
      "SELECT COUNT(*) AS n FROM visits WHERE created_at < ? AND sync_status != 'synced'",
      [start.millisecondsSinceEpoch],
    );
    return rows.first['n'] as int;
  }

  /// Everything still to upload (pending or failed), oldest first.
  Future<List<Visit>> unsynced() async {
    final rows = await _db.query(
      'visits',
      where: 'sync_status != ?',
      whereArgs: [SyncStatus.synced.name],
      orderBy: 'created_at ASC',
    );
    return rows.map(Visit.fromRow).toList();
  }

  Future<void> markSynced(String id) => _db.rawUpdate(
        'UPDATE visits SET sync_status = ?, attempts = attempts + 1, last_error = NULL WHERE id = ?',
        [SyncStatus.synced.name, id],
      );

  Future<void> markFailed(String id, String error) => _db.rawUpdate(
        'UPDATE visits SET sync_status = ?, attempts = attempts + 1, last_error = ? WHERE id = ?',
        [SyncStatus.failed.name, error, id],
      );

  Future<void> close() => _db.close();
}
