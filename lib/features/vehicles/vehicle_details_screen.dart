import '../../core/widgets/photo_picker.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/screen_body.dart';
import '../journal/journal_ui.dart';
import '../services/service_list_screen.dart';
import 'mileage_screen.dart';
import 'vehicle_form_screen.dart';

class VehicleDetailsScreen extends StatelessWidget {
  const VehicleDetailsScreen({super.key, required this.vehicleId});

  final int vehicleId;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await confirmDeletion(
      context,
      title: 'Видалити автомобіль?',
      message:
          'Разом з авто будуть видалені його записи ТО та історія пробігу.',
    );
    if (!confirmed || !context.mounted) return;
    context.read<JournalState>().removeVehicle(vehicleId);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final vehicle = journal.vehicleById(vehicleId);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Дані автомобіля'),
        actions: [
          if (vehicle != null)
            IconButton(
              tooltip: 'Видалити автомобіль',
              color: Theme.of(context).colorScheme.error,
              onPressed: () => _delete(context),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      floatingActionButton: vehicle == null
          ? null
          : FloatingActionButton(
              tooltip: 'Редагувати авто',
              onPressed: () => openJournalScreen(
                context,
                VehicleFormScreen(vehicle: vehicle),
              ),
              child: const Icon(Icons.edit),
            ),
      body: vehicle == null
          ? const Center(child: Text('Автомобіль відсутній'))
          : ScreenBody(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(vehicle.description),
                      if (vehicle.photo != null) JournalPhoto(vehicle.photo!),
                      if (vehicle.vin.isNotEmpty) Text('VIN  ${vehicle.vin}'),
                    ],
                  ),
                ),
                const SectionTitle('Пробіг і витрати'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text('Історія пробігу'),
                        subtitle: Text(
                          odometerLabel(journal.currentMileage(vehicleId)),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => openJournalScreen(
                          context,
                          MileageScreen(vehicleId: vehicleId),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Історія обслуговування'),
                        subtitle: Text(
                          costLabel(journal.expensesFor(vehicleId)),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => openJournalScreen(
                          context,
                          VehicleServiceHistory(vehicleId: vehicleId),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
