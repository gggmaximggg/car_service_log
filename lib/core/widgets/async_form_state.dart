import 'package:flutter/material.dart';

import '../auth/auth_repository.dart';
import '../telemetry/telemetry.dart';

mixin AsyncFormState<T extends StatefulWidget> on State<T> {
  final form = GlobalKey<FormState>();
  bool busy = false;
  String? error;
  Future<bool> submit(
    Future<void> Function() action, {
    Telemetry? telemetry,
    String? event,
    bool Function()? validate,
  }) async {
    if (busy || !(validate?.call() ?? form.currentState?.validate() ?? false)) {
      return false;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (telemetry != null && event != null) await telemetry.event(event);
      return true;
    } catch (failure) {
      if (mounted) {
        setState(
          () => error = failure is AuthFailure
              ? failure.message
              : 'Не вдалося виконати дію. Повторіть спробу.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget fields(List<Widget> children) => Form(
    key: form,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              error!,
              semanticsLabel: error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    ),
  );
}
