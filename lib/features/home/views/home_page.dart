import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/widgets/loading.dart';

import '../view_model/home_view_model.dart';
import 'widgets/active_tasks_section.dart';
import 'widgets/categories_slider.dart';
import 'widgets/completed_tasks_section.dart';
import 'widgets/greeting_banner.dart';
import 'widgets/home_empty_state.dart';

class HomePage extends GetView<HomeViewModel> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding:
              const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GreetingBanner(),
              const SizedBox(height: 24),
              const CategoriesSlider(),
              const SizedBox(height: 24),

              // مدیریت لودینگ و خطا برای لیست تسک‌ها با controller.obx
              controller.obx(
                (state) => const Column(
                  children: [
                    ActiveTasksSection(),
                    SizedBox(height: 24),
                    CompletedTasksSection(),
                  ],
                ),
                onLoading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40.0),
                  child: Center(child: Loading(color: AppColors.primary)),
                ),
                onError: (error) => Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Center(
                    child: Text(
                      error ?? 'خطا در دریافت اطلاعات',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
                onEmpty: const HomeEmptyState(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
