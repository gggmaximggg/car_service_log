import 'dart:async';

import 'package:flutter/services.dart' show appFlavor;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/auth/firebase_auth_repository.dart';
import 'core/data/active_vehicle_store.dart';
import 'core/telemetry/firebase_telemetry.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError(
        'Ця підготовлена інтеграція розрахована на Android.',
      );
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      unawaited(
        _recordSafely(
          () => FirebaseCrashlytics.instance.recordFlutterFatalError(details),
        ),
      );
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(
        _recordSafely(
          () => FirebaseCrashlytics.instance.recordError(
            error,
            stack,
            fatal: true,
          ),
        ),
      );
      return true;
    };
    runApp(
      CarServiceApp(
        environment: appFlavor == 'dev' ? 'dev' : 'prod',
        repository: FirebaseAuthRepository(),
        telemetry: FirebaseTelemetry(),
        activeVehicleStore: ActiveVehicleStore.new,
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Не вдалося запустити застосунок. Перевірте налаштування Firebase для Android і повторіть запуск.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _recordSafely(Future<void> Function() report) async {
  try {
    await report();
  } catch (_) {
    debugPrint('Crash report could not be delivered.');
  }
}
