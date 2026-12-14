import '../../core/widgets/photo_picker.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/auth/validators.dart';
import '../../core/telemetry/telemetry.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/async_form_state.dart';
import '../../core/widgets/password_confirmation_dialog.dart';
import '../../core/widgets/screen_body.dart';
import 'widgets/profile_avatar.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.telemetry});
  final Telemetry telemetry;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with AsyncFormState<EditProfileScreen> {
  late final name = TextEditingController(
    text: context.read<AuthRepository>().account?.name ?? '',
  );
  late final email = TextEditingController(
    text: context.read<AuthRepository>().account?.email ?? '',
  );
  String? photo;
  bool confirmingPassword = false;

  @override
  void initState() {
    super.initState();
    unawaited(widget.telemetry.screen('edit_profile'));
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || confirmingPassword || !form.currentState!.validate()) return;
    final repository = context.read<AuthRepository>();
    final account = repository.account;
    if (account == null) return;
    final requestedName = name.text.trim();
    final requestedEmail = email.text.trim();
    final nameChanged = requestedName != account.name;
    final emailChanged = requestedEmail != account.email;
    String? password;
    if (emailChanged) {
      setState(() => confirmingPassword = true);
      password = await showDialog<String>(
        context: context,
        builder: (_) => const PasswordConfirmationDialog(),
      );
      if (!mounted) return;
      setState(() => confirmingPassword = false);
      if (password == null ||
          context.read<AuthRepository>().account?.uid != account.uid) {
        return;
      }
    }

    bool nameSaved = false;
    final ok = await submit(() async {
      if (photo != null) await repository.updatePhoto(photo!);
      if (nameChanged) {
        await repository.updateProfile(name: requestedName);
        nameSaved = true;
        await widget.telemetry.event('profile_updated');
      }
      if (emailChanged) {
        await repository.requestEmailChange(
          email: requestedEmail,
          currentPassword: password!,
        );
        await widget.telemetry.event('email_change_requested');
      }
    });
    if (!mounted) return;
    if (!ok) {
      if (nameSaved) {
        setState(() => error = 'Ім’я збережено. $error');
      }
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          emailChanged
              ? 'Профіль збережено. Підтвердьте нову пошту за посиланням у листі. До підтвердження діє попередня адреса.'
              : 'Профіль збережено.',
        ),
        duration: Duration(seconds: emailChanged ? 7 : 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && !confirmingPassword,
    child: Scaffold(
      appBar: AppBar(title: const Text('Редагування профілю')),
      body: ScreenBody(
        children: [
          fields([
            const SizedBox(height: 16),
            Center(
              child: ProfileAvatar(
                name: name.text,
                photoUrl:
                    photo ?? context.watch<AuthRepository>().account?.photoUrl,
              ),
            ),
            PhotoPicker('Змінити фото', (url) => setState(() => photo = url)),
            const SizedBox(height: 20),
            AppTextField(
              label: 'Ім’я',
              controller: name,
              validator: Validators.name,
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'Електронна пошта',
              controller: email,
              validator: Validators.email,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Зберегти зміни',
              loading: busy,
              onPressed: confirmingPassword ? null : save,
            ),
            TextButton(
              onPressed: busy || confirmingPassword
                  ? null
                  : () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
          ]),
        ],
      ),
    ),
  );
}
