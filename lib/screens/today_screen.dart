import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../state/visits_controller.dart';
import 'log_visit_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<VisitsController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's visits"),
        actions: [
          if (c.syncing)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          Icon(c.offline ? Icons.wifi_off : Icons.wifi),
          Switch(
            key: const Key('offline-toggle'),
            value: !c.offline,
            onChanged: (online) => c.setOffline(!online),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: c.syncNow,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (c.olderUnsynced > 0)
              Container(
                color: Theme.of(context).colorScheme.errorContainer,
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${c.olderUnsynced} older '
                  'visit${c.olderUnsynced == 1 ? '' : 's'} unsynced, still retrying',
                ),
              ),
            if (c.today.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No visits logged today.')),
              ),
            for (final v in c.today) _VisitTile(visit: v),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LogVisitScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({required this.visit});
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final t = visit.createdAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return ListTile(
      title: Text(visit.shopName),
      subtitle: Text(
        [visit.outcome, if (visit.note.isNotEmpty) visit.note].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      leading: Text(time),
      trailing: _SyncBadge(visit: visit),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  const _SyncBadge({required this.visit});
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = switch (visit.status) {
      SyncStatus.synced => (Icons.cloud_done, 'Synced', Colors.green),
      SyncStatus.pending => (Icons.schedule, 'Pending', Colors.grey),
      SyncStatus.failed => (Icons.sync_problem, 'Failed', Colors.red),
    };
    return Tooltip(
      message: visit.lastError ?? label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          Text(label, style: TextStyle(color: color, fontSize: 11)),
        ],
      ),
    );
  }
}
