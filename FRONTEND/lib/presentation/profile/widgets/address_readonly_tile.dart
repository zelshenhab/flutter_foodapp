import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class AddressReadonlyTile extends StatelessWidget {
  final String address;
  const AddressReadonlyTile({super.key, required this.address});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.location_on, color: AppColors.accent),
      title: Text(address),
    );
  }
}
