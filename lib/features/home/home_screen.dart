import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/screen_body.dart';
import '../journal/journal_ui.dart';
import '../services/service_details_screen.dart';
import '../services/service_form_screen.dart';
import '../vehicles/mileage_screen.dart';
import '../vehicles/vehicle_details_screen.dart';
import '../vehicles/vehicle_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.account});
  final Account account;

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final vehicle = journal.activeVehicle;
    final recent = vehicle == null
        ? const <ServiceRecord>[]
        : journal.recordsFor(vehicleId: vehicle.id).take(2);
    return ScreenBody(
      children: [
        Text(
          'Вітаємо, ${account.name}!',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        const Text(
          'Ваш автомобіль під контролем',
          style: TextStyle(color: AppColors.muted),
        ),
        const SectionTitle('Ваш автомобіль'),
        if (vehicle == null)
          AppButton(
            label: 'Додати авто',
            icon: Icons.add,
            onPressed: () =>
                openJournalScreen(context, const VehicleFormScreen()),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              title: Text(vehicle.name),
              subtitle: Text(
                '${vehicle.description}\n'
                '${odometerLabel(journal.currentMileage(vehicle.id))}',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openJournalScreen(
                context,
                VehicleDetailsScreen(vehicleId: vehicle.id),
              ),
            ),
          ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Загальні витрати',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 8),
              Text(
                costLabel(journal.totalExpenses),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'За всіма автомобілями',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
        if (vehicle != null) ...[
          const SectionTitle('Швидкі дії'),
          AppButton(
            label: 'Додати запис',
            icon: Icons.add,
            onPressed: () => openJournalScreen(
              context,
              ServiceFormScreen(vehicleId: vehicle.id),
            ),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Оновити пробіг',
            icon: Icons.speed_outlined,
            outlined: true,
            onPressed: () => openJournalScreen(
              context,
              MileageScreen(vehicleId: vehicle.id),
            ),
          ),
          const SectionTitle('Останні записи'),
          if (recent.isEmpty) const Text('Для цього авто записів ще немає'),
          for (final record in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: Text(record.title),
                  subtitle: Text(
                    '${journalDate(record.date)}  •  ${odometerLabel(record.odometer)}',
                  ),
                  trailing: Text(costLabel(record.total)),
                  onTap: () => openJournalScreen(
                    context,
                    ServiceDetailsScreen(recordId: record.id),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
