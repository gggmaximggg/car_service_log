import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/auth/validators.dart';
import '../../core/telemetry/telemetry.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/async_form_state.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';
import 'widgets/auth_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with AsyncFormState<LoginScreen> {
  final email = TextEditingController(), password = TextEditingController();
  @override
  void initState() {
    super.initState();
    unawaited(widget.telemetry.screen('login'));
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> open(Widget screen) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => screen));
    if (mounted) unawaited(widget.telemetry.screen('login'));
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    back: false,
    title: 'Вхід',
    subtitle:
        'Журнал обслуговування авто\nУсе про ваш автомобіль в одному місці',
    children: [
      fields([
        AppTextField(
          label: 'Електронна пошта',
          controller: email,
          keyboardType: TextInputType.emailAddress,
          validator: Validators.email,
          icon: Icons.mail_outline,
        ),
        AppTextField(
          label: 'Пароль',
          controller: password,
          password: true,
          validator: Validators.requiredPassword,
          icon: Icons.lock_outline,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: busy
                ? null
                : () => open(ResetPasswordScreen(telemetry: widget.telemetry)),
            child: const Text('Забули пароль?'),
          ),
        ),
        AppButton(
          label: 'Увійти',
          loading: busy,
          onPressed: () => submit(
            () => context.read<AuthRepository>().signIn(
              email: email.text,
              password: password.text,
            ),
            telemetry: widget.telemetry,
            event: 'login_email_success',
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: busy
              ? null
              : () => open(RegisterScreen(telemetry: widget.telemetry)),
          child: const Text('Зареєструватися'),
        ),
      ]),
    ],
  );
}
