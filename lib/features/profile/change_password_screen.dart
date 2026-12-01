import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/auth/validators.dart';
import '../../core/telemetry/telemetry.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/async_form_state.dart';
import '../../core/widgets/screen_body.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen>
    with AsyncFormState<ChangePasswordScreen> {
  final current = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  String? notice;
  @override
  void initState() {
    super.initState();
    unawaited(widget.telemetry.screen('change_password'));
  }

  @override
  void dispose() {
    current.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> change() async {
    final ok = await submit(
      () => context.read<AuthRepository>().changePassword(
        currentPassword: current.text,
        newPassword: password.text,
      ),
      telemetry: widget.telemetry,
      event: 'password_changed',
    );
    if (ok && mounted) {
      // Clear before resetting validators, so fields do not retain secret text.
      current.clear();
      password.clear();
      confirmation.clear();
      form.currentState?.reset();
      setState(
        () => notice = 'Пароль змінено. Під час наступного входу використовуйте новий пароль.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Зміна пароля')),
      body: ScreenBody(
        children: [
          fields([
            AppTextField(
              label: 'Поточний пароль',
              controller: current,
              password: true,
              validator: Validators.requiredPassword,
            ),
            AppTextField(
              label: 'Новий пароль',
              controller: password,
              password: true,
              validator: (v) {
                final result = Validators.newPassword(v);
                return result ??
                    (v == current.text
                        ? 'Новий пароль має відрізнятися від поточного'
                        : null);
              },
            ),
            AppTextField(
              label: 'Підтвердження нового пароля',
              controller: confirmation,
              password: true,
              validator: (v) => v == password.text && v != null && v.isNotEmpty
                  ? null
                  : 'Паролі не збігаються',
            ),
            AppButton(
              label: 'Змінити пароль',
              loading: busy,
              onPressed: change,
            ),
            if (notice != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(notice!),
              ),
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
          ]),
        ],
      ),
    ),
  );
}
