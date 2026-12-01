import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import '../../../view_model/create_task_view_model.dart'; // اضافه کردن ویومدل

class CreateTaskAppBar extends GetView<CreateTaskViewModel> {
  const CreateTaskAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // تغییر هوشمند عنوان
                  Text(controller.isEditing ? 'ویرایش تسک' : 'افزودن تسک جدید',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: context.appTextColor)),
                  // تغییر هوشمند زیرنویس
                  Text(
                      controller.isEditing
                          ? 'جزئیات تسک رو به‌روزرسانی کن!'
                          : 'انجامش بده و ذهنت رو آزاد کن!',
                      style: TextStyle(
                          fontSize: 11, color: context.appMutedTextColor)),
                ],
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, color: context.appMutedTextColor),
            onPressed: () => Get.back(),
            style: IconButton.styleFrom(backgroundColor: context.appCardColor),
          ),
        ],
      ),
    );
  }
}
