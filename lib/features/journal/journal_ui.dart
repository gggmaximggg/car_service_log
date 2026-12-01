import 'package:flutter/material.dart';

Future<void> openJournalScreen(BuildContext context, Widget screen) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen));

Future<bool> confirmDeletion(
  BuildContext context, {
  required String title,
  required String message,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    ) ??
    false;

String? requiredText(String? value) =>
    (value ?? '').trim().isEmpty ? 'Заповніть це поле' : null;

bool validateJournalForm(FormState form) {
  final invalid = form.validateGranularly();
  if (invalid.isEmpty) return true;
  Scrollable.ensureVisible(
    invalid.first.context,
    alignment: 0.15,
    duration: const Duration(milliseconds: 220),
  );
  return false;
}

int? readOdometer(String? value) {
  final input = (value ?? '').trim();
  return RegExp(r'^\d{1,7}$').hasMatch(input) ? int.parse(input) : null;
}

int? readCost(String? value) {
  final input = (value ?? '').trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(input)) return null;
  final amounts = input.split('.');
  final fraction = amounts.length == 2
      ? int.parse(amounts[1].padRight(2, '0'))
      : 0;
  return int.parse(amounts.first) * 100 + fraction;
}

String costInput(int amount) {
  final whole = amount ~/ 100;
  final fraction = amount % 100;
  return fraction == 0
      ? '$whole'
      : '$whole,${fraction.toString().padLeft(2, '0')}';
}
