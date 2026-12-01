import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/widgets/app_card.dart';
import '../journal/journal_ui.dart';
import 'service_details_screen.dart';
import 'service_form_screen.dart';

class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key, this.vehicleId});

  final int? vehicleId;

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  String _query = '';
  ServiceType? _type;

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final records = journal.recordsFor(
      vehicleId: widget.vehicleId,
      query: _query,
      type: _type,
    );
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Пошук за назвою або СТО',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: DropdownButtonFormField<ServiceType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Тип запису'),
              hint: const Text('Усі типи'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Усі типи')),
                for (final type in ServiceType.values)
                  DropdownMenuItem(value: type, child: Text(type.label)),
              ],
              onChanged: (value) => setState(() => _type = value),
            ),
          ),
          Expanded(
            child: records.isEmpty
                ? Center(
                    child: Text(
                      _query.trim().isNotEmpty || _type != null
                          ? 'За цими умовами записів немає'
                          : 'Записів обслуговування ще немає',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 92),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: records.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final record = records[index];
                      final vehicle = journal.vehicleById(record.vehicleId);
                      return AppCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          title: Text(record.title),
                          subtitle: Text(
                            '${record.type.label}  •  ${journalDate(record.date)}\n'
                            '${vehicle?.name ?? ''}  •  ${costLabel(record.total)}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openJournalScreen(
                            context,
                            ServiceDetailsScreen(recordId: record.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class VehicleServiceHistory extends StatelessWidget {
  const VehicleServiceHistory({super.key, required this.vehicleId});
  final int vehicleId;

  @override
  Widget build(BuildContext context) {
    final name = context.watch<JournalState>().vehicleById(vehicleId)?.name;
    return Scaffold(
      appBar: AppBar(title: Text(name ?? 'Історія обслуговування')),
      floatingActionButton: name == null
          ? null
          : FloatingActionButton(
              tooltip: 'Додати запис',
              onPressed: () => openJournalScreen(
                context,
                ServiceFormScreen(vehicleId: vehicleId),
              ),
              child: const Icon(Icons.add),
            ),
      body: ServiceListScreen(vehicleId: vehicleId),
    );
  }
}
