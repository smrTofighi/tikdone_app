import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/widgets/offline_status_icon.dart';

class CategoriesAppBar extends StatelessWidget {
  const CategoriesAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('دسته‌بندی‌های من',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.appTextColor)),
              Text('مدیریت فضاها، کارها و روتین‌ها',
                  style: TextStyle(
                      fontSize: 12, color: context.appMutedTextColor)),
            ],
          ),
          const OfflineStatusIcon(),
        ],
      ),
    );
  }
}
