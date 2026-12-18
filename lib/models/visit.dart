enum SyncStatus { pending, synced, failed }

const outcomes = [
  'Order placed',
  'No order',
  'Follow-up needed',
  'Shop closed',
];

class Visit {
  Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.status = SyncStatus.pending,
    this.attempts = 0,
    this.lastError,
  });

  /// Generated on the phone. Doubles as the idempotency key for the server,
  /// so a retry after a lost response cannot create a duplicate.
  final String id;
  final String shopName;
  final String outcome;
  final String note;
  final DateTime createdAt;
  final SyncStatus status;

  /// How many times an upload has been tried.
  final int attempts;
  final String? lastError;

  Map<String, Object?> toRow() => {
        'id': id,
        'shop_name': shopName,
        'outcome': outcome,
        'note': note,
        'created_at': createdAt.millisecondsSinceEpoch,
        'sync_status': status.name,
        'attempts': attempts,
        'last_error': lastError,
      };

  static Visit fromRow(Map<String, Object?> row) => Visit(
        id: row['id'] as String,
        shopName: row['shop_name'] as String,
        outcome: row['outcome'] as String,
        note: row['note'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
        status: SyncStatus.values.byName(row['sync_status'] as String),
        attempts: row['attempts'] as int,
        lastError: row['last_error'] as String?,
      );
}
