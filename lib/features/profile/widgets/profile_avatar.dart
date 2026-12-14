import '../../../core/widgets/photo_picker.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.name, this.photoUrl});
  final String name;
  final String? photoUrl;
  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        name.isEmpty ? 'К' : name.characters.first.toUpperCase(),
        style: const TextStyle(fontSize: 34, color: AppColors.primary),
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: 84,
        height: 84,
        child: ColoredBox(
          color: AppColors.tint,
          child: photoUrl == null || photoUrl!.isEmpty
              ? fallback
              : PrivatePhoto(photoUrl!, fit: BoxFit.cover),
        ),
      ),
    );
  }
}
