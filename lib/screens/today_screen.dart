import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../state/visits_controller.dart';
import '../ui/styles.dart';
import 'log_visit_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<VisitsController>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Today's visits"),
            Text(
              dateLabel(DateTime.now()),
              style: text.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary
                    .withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        actions: [
          _NetworkChip(
            offline: c.offline,
            onToggle: () => c.setOffline(!c.offline),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: c.syncNow,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            if (c.offline)
              const _Banner(
                icon: Icons.cloud_off,
                text:
                    "You're offline. Visits are saved on this phone "
                    'and will sync when you are back online.',
              ),
            _SummaryCard(visits: c.today, syncing: c.syncing),
            if (c.olderUnsynced > 0)
              _Banner(
                icon: Icons.history,
                error: true,
                text:
                    '${c.olderUnsynced} older '
                    'visit${c.olderUnsynced == 1 ? '' : 's'} not synced yet, still retrying',
              ),
            if (c.today.isEmpty) const _EmptyState(),
            for (final v in c.today) _VisitCard(visit: v),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const LogVisitScreen())),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Log visit'),
      ),
    );
  }
}

class _NetworkChip extends StatelessWidget {
  const _NetworkChip({required this.offline, required this.onToggle});

  final bool offline;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final color = offline ? Colors.red.shade700 : Colors.green.shade700;
    return Tooltip(
      message:
          'Tap to simulate ${offline ? 'getting signal back' : 'losing signal'}',
      child: ActionChip(
        key: const Key('offline-toggle'),
        onPressed: onToggle,
        avatar: Icon(
          offline ? Icons.wifi_off : Icons.wifi,
          color: color,
          size: 18,
        ),
        label: Text(offline ? 'Offline' : 'Online'),
        labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
        side: BorderSide.none,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const StadiumBorder(),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, this.error = false});

  final IconData icon;
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = error ? scheme.errorContainer : scheme.tertiaryContainer;
    final fg = error ? scheme.onErrorContainer : scheme.onTertiaryContainer;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: fg)),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.visits, required this.syncing});

  final List<Visit> visits;
  final bool syncing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final synced = visits.where((v) => v.status == SyncStatus.synced).length;
    final waiting = visits.length - synced;

    final (IconData icon, String line, Color color) = syncing
        ? (Icons.sync, 'Syncing…', scheme.primary)
        : waiting > 0
        ? (
            Icons.schedule,
            '$waiting waiting · pull down to retry now',
            Colors.orange.shade800,
          )
        : visits.isEmpty
        ? (Icons.cloud_queue, 'Nothing to sync yet', scheme.outline)
        : (Icons.cloud_done, 'Everything is synced', Colors.green.shade700);

    return Card(
      color: scheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Stat(value: visits.length, label: 'Visits'),
                _Stat(value: synced, label: 'Synced'),
                _Stat(value: waiting, label: 'Waiting'),
              ],
            ),
            const SizedBox(height: 12),
            if (syncing)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: LinearProgressIndicator(),
              ),
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    line,
                    style: TextStyle(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onPrimaryContainer,
            ),
          ),
          Text(label, style: TextStyle(color: scheme.onPrimaryContainer)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.storefront_outlined, size: 64, color: scheme.outline),
          const SizedBox(height: 12),
          Text(
            'No visits yet today',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Tap "Log visit" after each shop.',
            style: TextStyle(color: scheme.outline),
          ),
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (outcomeIcon, outcomeColor) = outcomeStyle(visit.outcome);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: outcomeColor.withValues(alpha: 0.12),
              child: Icon(outcomeIcon, color: outcomeColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          visit.shopName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _StatusPill(status: visit.status),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${visit.outcome} · ${timeLabel(visit.createdAt)}',
                    style: TextStyle(
                      color: outcomeColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (visit.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      visit.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                  if (visit.status == SyncStatus.failed &&
                      visit.lastError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${visit.lastError} · will retry (${visit.attempts} '
                      'attempt${visit.attempts == 1 ? '' : 's'})',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = statusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
