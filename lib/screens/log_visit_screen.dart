import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/visit.dart';
import '../state/visits_controller.dart';
import '../ui/styles.dart';

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key});

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  String _outcome = outcomes.first;
  bool _saving = false;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await context.read<VisitsController>().logVisit(
      shopName: _shop.text.trim(),
      outcome: _outcome,
      note: _note.text.trim(),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = Theme.of(context).textTheme.titleSmall
        ?.copyWith(color: scheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('Shop', style: label),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('shop-field'),
              controller: _shop,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Shop name',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter the shop name'
                  : null,
            ),
            const SizedBox(height: 24),
            Text('Outcome', style: label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final o in outcomes) _outcomeChip(o)],
            ),
            const SizedBox(height: 24),
            Text('Note', style: label),
            const SizedBox(height: 8),
            TextFormField(
              controller: _note,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Anything worth remembering (optional)',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('save-button'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: const Text('Save visit'),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.offline_pin_outlined,
                  size: 16,
                  color: scheme.outline,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Saved on this phone first, synced when there is signal.',
                    style: TextStyle(color: scheme.outline, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _outcomeChip(String o) {
    final (icon, color) = outcomeStyle(o);
    final selected = _outcome == o;
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => setState(() => _outcome = o),
      showCheckmark: false,
      avatar: Icon(icon, size: 18, color: selected ? Colors.white : color),
      label: Text(o),
      labelStyle: TextStyle(
        color: selected ? Colors.white : color,
        fontWeight: FontWeight.w600,
      ),
      selectedColor: color,
      backgroundColor: color.withValues(alpha: 0.08),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    );
  }
}
