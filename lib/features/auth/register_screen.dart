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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with AsyncFormState<RegisterScreen> {
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  @override
  void initState() {
    super.initState();
    unawaited(widget.telemetry.screen('register'));
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AuthLayout(
      title: 'Реєстрація',
      subtitle: 'Створіть обліковий запис',
      children: [
        fields([
          AppTextField(
            label: 'Ім’я',
            controller: name,
            validator: Validators.name,
            icon: Icons.person_outline,
          ),
          AppTextField(
            label: 'Електронна пошта',
            controller: email,
            validator: Validators.email,
            keyboardType: TextInputType.emailAddress,
            icon: Icons.mail_outline,
          ),
          AppTextField(
            label: 'Пароль',
            controller: password,
            password: true,
            validator: Validators.newPassword,
            icon: Icons.lock_outline,
          ),
          AppTextField(
            label: 'Підтвердження пароля',
            controller: confirmation,
            password: true,
            validator: (v) => v == password.text && v != null && v.isNotEmpty
                ? null
                : 'Паролі не збігаються',
          ),
          AppButton(
            label: 'Зареєструватися',
            loading: busy,
            onPressed: () => submit(
              () => context.read<AuthRepository>().signUp(
                name: name.text,
                email: email.text,
                password: password.text,
              ),
              telemetry: widget.telemetry,
              event: 'sign_up_email_success',
            ),
          ),
        ]),
      ],
    ),
  );
}
