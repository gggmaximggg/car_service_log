import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/auth/validators.dart';
import '../../core/telemetry/telemetry.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/async_form_state.dart';
import 'widgets/auth_layout.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen>
    with AsyncFormState<ResetPasswordScreen> {
  final email = TextEditingController();
  String? notice;
  @override
  void initState() {
    super.initState();
    unawaited(widget.telemetry.screen('reset_password'));
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final ok = await submit(
      () => context.read<AuthRepository>().resetPassword(email.text),
      telemetry: widget.telemetry,
      event: 'password_reset_requested',
    );
    if (ok && mounted) {
      setState(
        () => notice = 'Якщо акаунт із такою поштою існує, інструкції для відновлення буде надіслано. Перевірте також спам.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AuthLayout(
      title: 'Відновлення пароля',
      subtitle: 'Вкажіть електронну пошту для відновлення доступу',
      children: [
        fields([
          AppTextField(
            label: 'Електронна пошта',
            controller: email,
            validator: Validators.email,
            keyboardType: TextInputType.emailAddress,
            icon: Icons.mail_outline,
          ),
          AppButton(
            label: 'Надіслати інструкції',
            loading: busy,
            onPressed: send,
          ),
          if (notice != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(notice!),
            ),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Повернутися до входу'),
          ),
        ]),
      ],
    ),
  );
}
