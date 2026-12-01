import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'telemetry.dart';

class FirebaseTelemetry implements Telemetry {
  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      debugPrint('Telemetry event was not delivered.');
    }
  }

  @override
  Future<void> event(String name) =>
      _safe(() => FirebaseAnalytics.instance.logEvent(name: name));
  @override
  Future<void> screen(String name) =>
      _safe(() => FirebaseAnalytics.instance.logScreenView(screenName: name));
  @override
  Future<void> reportTestError() async {
    await FirebaseCrashlytics.instance.log('lab4_native_test_crash');
    FirebaseCrashlytics.instance.crash();
  }
}
