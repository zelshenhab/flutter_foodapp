import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class SettingsTileSwitch extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SettingsTileSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.accent,
    );
  }
}
