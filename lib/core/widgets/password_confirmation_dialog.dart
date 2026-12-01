import 'package:flutter/material.dart';

import '../auth/validators.dart';
import 'app_text_field.dart';

class PasswordConfirmationDialog extends StatefulWidget {
  const PasswordConfirmationDialog({super.key});

  @override
  State<PasswordConfirmationDialog> createState() =>
      _PasswordConfirmationDialogState();
}

class _PasswordConfirmationDialogState
    extends State<PasswordConfirmationDialog> {
  final form = GlobalKey<FormState>();
  final password = TextEditingController();
  bool closing = false;

  void close([String? value]) {
    if (closing) return;
    setState(() => closing = true);
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Підтвердження зміни пошти'),
    scrollable: true,
    content: Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Для зміни пошти введіть поточний пароль.'),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Поточний пароль',
            controller: password,
            password: true,
            validator: Validators.requiredPassword,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: closing ? null : close,
        child: const Text('Скасувати'),
      ),
      FilledButton(
        onPressed: closing
            ? null
            : () {
                if (form.currentState!.validate()) close(password.text);
              },
        child: const Text('Підтвердити'),
      ),
    ],
  );
}
