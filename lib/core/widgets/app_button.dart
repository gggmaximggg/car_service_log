import 'package:flutter/material.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool outlined, loading;
  @override
  Widget build(BuildContext context) {
    final indicator = loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : (icon == null ? null : Icon(icon));
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton.icon(
              onPressed: loading ? null : onPressed,
              icon: indicator,
              label: Text(loading ? 'Зачекайте…' : label),
            )
          : FilledButton.icon(
              onPressed: loading ? null : onPressed,
              icon: indicator,
              label: Text(loading ? 'Зачекайте…' : label),
            ),
    );
  }
}
