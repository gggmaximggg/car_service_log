import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/widgets/app_card.dart';
import '../journal/journal_ui.dart';

class MileageScreen extends StatelessWidget {
  const MileageScreen({super.key, required this.vehicleId});

  final int vehicleId;

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final entries = journal.mileageFor(vehicleId);
    final current = journal.currentMileage(vehicleId);
    return Scaffold(
      appBar: AppBar(title: const Text('Історія пробігу')),
      floatingActionButton: journal.vehicleById(vehicleId) == null
          ? null
          : FloatingActionButton(
              tooltip: 'Додати пробіг',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => _MileageDialog(vehicleId: vehicleId),
              ),
              child: const Icon(Icons.add),
            ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 92),
          itemCount: entries.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return AppCard(
                child: Text('Поточний пробіг  ${odometerLabel(current)}'),
              );
            }
            final entry = entries[index - 1];
            return AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(odometerLabel(entry.odometer)),
                subtitle: Text(
                  '${journalDate(entry.date)}  •  ${entry.source}',
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MileageDialog extends StatefulWidget {
  const _MileageDialog({required this.vehicleId});
  final int vehicleId;

  @override
  State<_MileageDialog> createState() => _MileageDialogState();
}

class _MileageDialogState extends State<_MileageDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = readOdometer(_controller.text);
    if (value == null) {
      setState(() => _error = 'Вкажіть ціле число від 0 до 9 999 999');
      return;
    }
    if (!context.read<JournalState>().addMileage(widget.vehicleId, value)) {
      setState(() => _error = 'Новий пробіг має перевищувати поточний');
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Оновити пробіг'),
    content: TextField(
      controller: _controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: 'Пробіг, км', errorText: _error),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Скасувати'),
      ),
      FilledButton(onPressed: _save, child: const Text('Зберегти пробіг')),
    ],
  );
}
