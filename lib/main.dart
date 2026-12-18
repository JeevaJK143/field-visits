import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/visit_repository.dart';
import 'screens/today_screen.dart';
import 'state/visits_controller.dart';
import 'sync/sync_api.dart';
import 'sync/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await VisitRepository.open();
  // e.g. flutter run --dart-define=FAILURE_RATE=0 for a server that never fails.
  final api = FakeSyncApi(
    failureRate: double.parse(
      const String.fromEnvironment('FAILURE_RATE', defaultValue: '0.3'),
    ),
  );
  final controller = VisitsController(repo, SyncService(repo, api), api);
  await controller.start();
  runApp(ChangeNotifierProvider.value(
    value: controller,
    child: MaterialApp(
      title: 'Field Visits',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const TodayScreen(),
    ),
  ));
}
