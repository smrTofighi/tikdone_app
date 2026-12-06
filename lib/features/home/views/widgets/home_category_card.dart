import 'dart:ui';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/values/icons.dart';
import 'package:tikdone_app/data/models/category_model.dart';

/// Compact category card displayed inside the Homepage top-categories slider.
class HomeCategoryCard extends StatelessWidget {
  final CategoryModel category;

  const HomeCategoryCard({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final color = ThemeHelper.parsePrimaryColor(category.theme);
    final icon = AppIcons.getIconFromCode(category.icon);

    return GestureDetector(
      onTap: () => Get.toNamed(AppPages.categoryWorkspace, arguments: category),
      child: Container(
        width: 120,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: context.appCardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              bottom: -20,
              left: -20,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: context.appTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        toPersianNumber('${category.activeTasks} تسک فعال'),
                        style: TextStyle(
                          fontSize: 10,
                          color: context.appMutedTextColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
