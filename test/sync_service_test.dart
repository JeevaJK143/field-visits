import 'dart:io';

import 'package:field_visits/data/visit_repository.dart';
import 'package:field_visits/models/visit.dart';
import 'package:field_visits/sync/sync_api.dart';
import 'package:field_visits/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// API whose answers are scripted: true = succeed, false = fail.
class ScriptedApi implements SyncApi {
  ScriptedApi(this.script);
  final List<bool> script;
  final List<String> uploads = [];

  @override
  Future<void> upload(Visit visit) async {
    final ok = script[uploads.length];
    uploads.add(visit.id);
    if (!ok) throw SyncException('boom ${uploads.length}');
  }
}

void main() {
  sqfliteFfiInit();
  late VisitRepository repo;

  setUp(() async {
    repo = await VisitRepository.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => repo.close());

  test('a visit that fails twice is kept, retried, then synced once', () async {
    final api = ScriptedApi([false, false, true]);
    final sync = SyncService(repo, api);
    await repo.insert(Visit(
      id: 'v1',
      shopName: 'Corner Shop',
      outcome: 'Order placed',
      note: '',
      createdAt: DateTime.now(),
    ));

    await sync.syncPending();
    var v = (await repo.byId('v1'))!;
    expect(v.status, SyncStatus.failed);
    expect(v.attempts, 1);
    expect(v.lastError, 'boom 1');

    await sync.syncPending();
    v = (await repo.byId('v1'))!;
    expect(v.status, SyncStatus.failed);
    expect(v.attempts, 2);

    await sync.syncPending();
    v = (await repo.byId('v1'))!;
    expect(v.status, SyncStatus.synced);
    expect(v.attempts, 3);
    expect(v.lastError, isNull);

    // Once synced, it is never sent again.
    await sync.syncPending();
    expect(api.uploads, ['v1', 'v1', 'v1']);
  });

  test('visits survive closing and reopening the database', () async {
    final dir = await Directory.systemTemp.createTemp('visits');
    final path = '${dir.path}/visits.db';
    var fileRepo =
        await VisitRepository.open(factory: databaseFactoryFfi, path: path);
    await fileRepo.insert(Visit(
      id: 'v2',
      shopName: 'Baker',
      outcome: 'No order',
      note: 'closed early',
      createdAt: DateTime.now(),
    ));
    await fileRepo.markFailed('v2', 'No network');
    await fileRepo.close();

    fileRepo =
        await VisitRepository.open(factory: databaseFactoryFfi, path: path);
    final v = (await fileRepo.byId('v2'))!;
    expect(v.shopName, 'Baker');
    expect(v.status, SyncStatus.failed);
    expect((await fileRepo.unsynced()).map((v) => v.id), ['v2']);
    await fileRepo.close();
    await dir.delete(recursive: true);
  });
}
