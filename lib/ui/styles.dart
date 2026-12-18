import 'package:flutter/material.dart';

import '../models/visit.dart';

/// Icon and colour for each outcome, used on the cards and the form chips.
(IconData, Color) outcomeStyle(String outcome) => switch (outcome) {
      'Order placed' => (Icons.shopping_bag_outlined, Colors.green.shade700),
      'No order' => (Icons.remove_shopping_cart_outlined, Colors.blueGrey),
      'Follow-up needed' => (Icons.event_repeat, Colors.orange.shade800),
      'Shop closed' => (Icons.lock_clock_outlined, Colors.red.shade700),
      _ => (Icons.storefront, Colors.blueGrey),
    };

(IconData, String, Color) statusStyle(SyncStatus status) => switch (status) {
      SyncStatus.synced => (Icons.cloud_done, 'Synced', Colors.green.shade700),
      SyncStatus.pending => (Icons.schedule, 'Pending', Colors.blueGrey),
      SyncStatus.failed => (Icons.sync_problem, 'Not synced', Colors.red.shade700),
    };

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String dateLabel(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

String timeLabel(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
