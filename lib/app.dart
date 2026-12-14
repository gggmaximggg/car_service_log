import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/auth/auth_repository.dart';
import 'core/data/cloud_journal.dart';
import 'core/data/media_state.dart';
import 'core/data/active_vehicle_store.dart';
import 'core/data/journal_state.dart';
import 'core/telemetry/telemetry.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/main_shell.dart';

class CarServiceApp extends StatelessWidget {
  const CarServiceApp({
    super.key,
    required this.repository,
    this.telemetry = const NoopTelemetry(),
    this.activeVehicleStore,
    this.environment,
  });
  final String? environment;
  final AuthRepository repository;
  final Telemetry telemetry;
  final ActiveVehicleStore Function(String uid)? activeVehicleStore;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: repository,
    child: Builder(
      builder: (context) {
        final (ready, uid) = context.select(
          (AuthRepository auth) => (auth.ready, auth.account?.uid),
        );
        final app = MaterialApp(
          key: ValueKey((ready, uid)),
          title: 'Журнал обслуговування авто',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: const Locale('uk'),
          supportedLocales: const [Locale('uk')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: !ready
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : uid == null
              ? LoginScreen(telemetry: telemetry)
              : MainShell(telemetry: telemetry),
        );
        if (!ready || uid == null) return app;
        final env = environment;
        return MultiProvider(
          key: ValueKey(uid),
          providers: [
            ChangeNotifierProvider(
              create: (_) => JournalState(
                remote: env == null ? null : FirestoreJournal(uid, env),
                activeVehicleStore: activeVehicleStore?.call(
                  env == null ? uid : '$env.$uid',
                ),
              ),
            ),
            if (env != null)
              ChangeNotifierProvider(
                create: (_) => MediaState(CloudMedia(uid, env)),
              ),
          ],
          child: app,
        );
      },
    ),
  );
}
