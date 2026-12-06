import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/shimmer_loading.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/main/view_model/main_view_model.dart';

import '../../view_model/home_view_model.dart';
import 'home_category_card.dart';
import 'home_section_header.dart';

/// Horizontal slider displaying top categories or a prompt to create the first category.
class CategoriesSlider extends GetView<HomeViewModel> {
  const CategoriesSlider({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        HomeSectionHeader(
          title: 'دسته‌بندی‌های برتر',
          accentColor: AppColors.primary,
          trailing: InkWell(
            onTap: () {
              // سوییچ به تب دوم (تب دسته‌بندی‌ها) در باتم‌نویگیشن
              if (Get.isRegistered<MainViewModel>()) {
                Get.find<MainViewModel>().changePage(1);
              }
            },
            child: Row(
              children: [
                Text(
                  'مشاهده همه',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: Get.isRegistered<CategoriesViewModel>()
              ? GetBuilder<CategoriesViewModel>(
                  builder: (catVM) => Obx(
                    () => _buildCategoriesContent(
                      isLoading: catVM.status.isLoading,
                    ),
                  ),
                )
              : Obx(() => _buildCategoriesContent()),
        ),
      ],
    );
  }

  Widget _buildCategoriesContent({bool isLoading = false}) {
    final categories = controller.topCategories;

    if (isLoading && categories.isEmpty) {
      return const HomeCategoriesSliderShimmer();
    }

    if (categories.isEmpty) {
      return Center(
        child: TextButton.icon(
          onPressed: () => Get.toNamed(AppPages.createCategory),
          icon: const Icon(Icons.add_rounded, color: AppColors.primary),
          label: const Text(
            'ساخت اولین دسته‌بندی',
            style: TextStyle(color: AppColors.primary),
          ),
        ),
      );
    }

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      itemCount: categories.length,
      separatorBuilder: (context, index) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        return HomeCategoryCard(category: categories[index]);
      },
    );
  }
}
