import '../../core/widgets/photo_picker.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/screen_body.dart';
import '../journal/journal_ui.dart';
import 'service_form_screen.dart';

class ServiceDetailsScreen extends StatelessWidget {
  const ServiceDetailsScreen({super.key, required this.recordId});

  final int recordId;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await confirmDeletion(
      context,
      title: 'Видалити запис?',
      message: 'Запис зникне з історії, а витрати буде перераховано.',
    );
    if (!confirmed || !context.mounted) return;
    context.read<JournalState>().removeRecord(recordId);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final record = journal.recordById(recordId);
    final vehicle = record == null
        ? null
        : journal.vehicleById(record.vehicleId);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Деталі обслуговування'),
        actions: [
          if (record != null)
            IconButton(
              tooltip: 'Видалити запис',
              color: Theme.of(context).colorScheme.error,
              onPressed: () => _delete(context),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      floatingActionButton: record == null
          ? null
          : FloatingActionButton(
              tooltip: 'Редагувати запис',
              onPressed: () =>
                  openJournalScreen(context, ServiceFormScreen(record: record)),
              child: const Icon(Icons.edit),
            ),
      body: record == null
          ? const Center(child: Text('Запис відсутній'))
          : ScreenBody(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${record.type.label}  •  ${journalDate(record.date)}',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${vehicle?.name ?? ''}  •  ${odometerLabel(record.odometer)}',
                      ),
                      if (record.workshop.isNotEmpty) Text(record.workshop),
                      if (record.notes.isNotEmpty) Text(record.notes),
                    ],
                  ),
                ),
                const SectionTitle('Витрати'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Роботи  ${costLabel(record.laborCost)}'),
                      Text('Деталі  ${costLabel(record.partsCost)}'),
                      Text('Інші витрати  ${costLabel(record.otherCost)}'),
                      const Divider(),
                      Text(
                        'Усього  ${costLabel(record.total)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Замінені деталі'),
                if (record.parts.isEmpty) const Text('Деталі не додано'),
                for (final part in record.parts)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(part.name),
                    subtitle: Text(
                      '${part.quantity} × ${costLabel(part.unitCost)}',
                    ),
                    trailing: Text(costLabel(part.total)),
                  ),
                const SectionTitle('Вкладення'),
                for (final url in record.photos) JournalPhoto(url),
                if (record.attachment case final String asset)
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.image_outlined),
                      title: const Text('Демонстраційне фото СТО'),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Демонстраційне фото СТО'),
                          content: Image.asset(asset, fit: BoxFit.contain),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Закрити'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (record.photos.isEmpty)
                  const Text('Вкладень немає'),
                const SizedBox(height: 64),
              ],
            ),
    );
  }
}
