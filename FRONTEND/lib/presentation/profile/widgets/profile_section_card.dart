import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class ProfileSectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const ProfileSectionCard({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const Divider(color: AppColors.border),
            ...children,
          ],
        ),
      ),
    );
  }
}
