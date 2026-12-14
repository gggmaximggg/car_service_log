import 'dart:async';

import 'package:flutter/services.dart' show appFlavor;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/data/journal_state.dart';
import '../../core/telemetry/telemetry.dart';
import '../../core/widgets/app_navigation_bar.dart';
import '../home/home_screen.dart';
import '../journal/journal_ui.dart';
import '../profile/profile_screen.dart';
import '../services/service_form_screen.dart';
import '../services/service_list_screen.dart';
import '../vehicles/vehicle_form_screen.dart';
import '../vehicles/vehicle_list_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  static const titles = [
    'Журнал обслуговування авто',
    'Ваші автомобілі',
    'Історія обслуговування',
    'Профіль',
  ];
  static const screenNames = ['home', 'vehicles', 'service_history', 'profile'];
  int index = 0;
  bool signingOut = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.telemetry.screen('home'));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  Future<void> refresh() async {
    try {
      await context.read<AuthRepository>().reload();
    } catch (_) {
      /* A failed background refresh does not discard a persisted session. */
    }
  }

  Future<void> logout() async {
    if (signingOut) return;
    setState(() => signingOut = true);
    try {
      await context.read<AuthRepository>().signOut();
      await widget.telemetry.event('logout_success');
    } catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              failure is AuthFailure
                  ? failure.message
                  : 'Не вдалося вийти. Повторіть спробу.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AuthRepository>().account;
    if (account == null) return const SizedBox.shrink();
    final hasVehicles = context.select(
      (JournalState journal) => journal.vehicles.isNotEmpty,
    );
    final journal = context.watch<JournalState>();
    final unavailable = journal.loading || journal.syncError != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          appFlavor == 'dev' ? 'DEV · ${titles[index]}' : titles[index],
          maxLines: 2,
        ),
        actions: [
          if (index == 3)
            TextButton.icon(
              onPressed: signingOut ? null : logout,
              icon: const Icon(Icons.logout),
              label: Text(signingOut ? 'Вихід…' : 'Вийти з акаунта'),
            ),
        ],
      ),
      body: unavailable && index != 3
          ? Center(
              child: journal.syncError == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(journal.syncError!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: journal.connect,
                          child: const Text('Завантажити повторно'),
                        ),
                      ],
                    ),
            )
          : switch (index) {
              0 => HomeScreen(account: account),
              1 => const VehicleListScreen(),
              2 => const ServiceListScreen(),
              _ => ProfileScreen(telemetry: widget.telemetry),
            },
      floatingActionButton: unavailable
          ? null
          : switch (index) {
              1 => FloatingActionButton(
                tooltip: 'Додати автомобіль',
                onPressed: () =>
                    openJournalScreen(context, const VehicleFormScreen()),
                child: const Icon(Icons.add),
              ),
              2 when hasVehicles => FloatingActionButton(
                tooltip: 'Додати запис',
                onPressed: () =>
                    openJournalScreen(context, const ServiceFormScreen()),
                child: const Icon(Icons.add),
              ),
              _ => null,
            },
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (journal.pending > 0) const LinearProgressIndicator(),
          AppNavigationBar(
            index: index,
            onChanged: (value) {
              if (value == index || signingOut) return;
              setState(() => index = value);
              unawaited(widget.telemetry.screen(screenNames[value]));
            },
          ),
        ],
      ),
    );
  }
}
