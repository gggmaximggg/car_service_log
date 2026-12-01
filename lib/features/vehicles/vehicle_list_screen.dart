import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_state.dart';
import '../../core/widgets/app_card.dart';
import '../journal/journal_ui.dart';
import 'vehicle_details_screen.dart';

class VehicleListScreen extends StatelessWidget {
  const VehicleListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final vehicles = journal.vehicles;
    if (vehicles.isEmpty) {
      return const Center(child: Text('Додайте перший автомобіль кнопкою +'));
    }
    return SafeArea(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 92),
        itemCount: vehicles.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final vehicle = vehicles[index];
          final active = journal.activeVehicle?.id == vehicle.id;
          return AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              title: Text(vehicle.name),
              subtitle: Text(
                '${vehicle.description}${active ? '\nАктивне авто' : ''}',
              ),
              onTap: () => openJournalScreen(
                context,
                VehicleDetailsScreen(vehicleId: vehicle.id),
              ),
              trailing: IconButton(
                tooltip: active ? 'Активне авто' : 'Зробити активним',
                isSelected: active,
                selectedIcon: const Icon(Icons.check_circle),
                icon: const Icon(Icons.radio_button_unchecked),
                onPressed: () =>
                    context.read<JournalState>().selectVehicle(vehicle.id),
              ),
            ),
          );
        },
      ),
    );
  }
}
