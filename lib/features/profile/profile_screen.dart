import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/data/journal_state.dart';
import '../../core/telemetry/telemetry.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/screen_body.dart';
import 'edit_profile_screen.dart';
import 'change_password_screen.dart';
import 'widgets/profile_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool sendingError = false;
  String? diagnosticNotice;
  Future<void> open(Widget screen) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => screen));
    if (mounted) await widget.telemetry.screen('profile');
  }

  Future<void> testError() async {
    if (sendingError) return;
    setState(() => sendingError = true);
    try {
      await widget.telemetry.reportTestError();
      if (mounted) {
        setState(
          () => diagnosticNotice = 'Тестову помилку передано SDK. Перевірте її появу в Firebase Console.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => diagnosticNotice = 'Не вдалося передати тестову помилку. Перевірте налаштування й повторіть спробу.',
        );
      }
    } finally {
      if (mounted) setState(() => sendingError = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AuthRepository>().account;
    final journal = context.watch<JournalState>();
    if (account == null) return const SizedBox.shrink();
    return ScreenBody(
      children: [
        const SizedBox(height: 16),
        Center(
          child: ProfileAvatar(name: account.name, photoUrl: account.photoUrl),
        ),
        const SizedBox(height: 16),
        Text(
          account.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(account.email, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        AppCard(
          child: Column(
            children: [
              const Text('Статистика журналу'),
              const SizedBox(height: 8),
              Text(
                'Автомобілі: ${journal.vehicles.length} • Записи ТО: ${journal.recordCount}',
              ),
            ],
          ),
        ),
        const SectionTitle('Обліковий запис'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Редагувати профіль'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    open(EditProfileScreen(telemetry: widget.telemetry)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Змінити пароль'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    open(ChangePasswordScreen(telemetry: widget.telemetry)),
              ),
            ],
          ),
        ),
        if (const bool.fromEnvironment('LAB4_DIAGNOSTICS')) ...[
          const SectionTitle('Перевірка звіту про помилки'),
          OutlinedButton(
            onPressed: sendingError ? null : testError,
            child: Text(
              sendingError ? 'Надсилання…' : 'Надіслати тестову помилку',
            ),
          ),
          if (diagnosticNotice != null) Text(diagnosticNotice!),
        ],
        const SizedBox(height: 32),
        const Text(
          'Журнал обслуговування авто\nВерсія 1.0.0',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
