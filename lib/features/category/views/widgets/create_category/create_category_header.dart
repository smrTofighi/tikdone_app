import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/features/category/view-model/create_category_view_model.dart';

class CreateCategoryHeader extends GetView<CreateCategoryViewModel> {
  const CreateCategoryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.close_rounded, color: context.appMutedTextColor),
            onPressed: () => Get.back(),
          ),
          Text(
            controller.isEditing ? 'ویرایش دسته‌بندی' : 'ساخت دسته‌بندی',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: context.appTextColor,
            ),
          ),
          const SizedBox(width: 48), // برای وسط‌چین ماندن تایتل
        ],
      ),
    );
  }
}
