import 'package:flutter/material.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/features/analytics/views/pages/analytics_page.dart';
import 'package:tikdone_app/features/category/views/pages/categories_page.dart';
import 'package:tikdone_app/features/home/views/home_page.dart';
import 'package:tikdone_app/features/main/view_model/main_view_model.dart';
import 'package:tikdone_app/features/settings/views/settings_page.dart';
import 'widgets/create_action_menu_overlay.dart';
import 'widgets/glassmorphic_bottom_nav.dart';

class MainPage extends StatelessWidget {
  MainPage({super.key});
  final controller = Get.find<MainViewModel>();
  final List<Widget> pages = [
    HomePage(),
    CategoriesPage(),
    AnalyticsPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope(
        canPop: !controller.isCreateMenuOpen.value,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && controller.isCreateMenuOpen.value) {
            controller.closeCreateMenu();
          }
        },
        child: Scaffold(
          backgroundColor: context.appBackgroundColor,
          extendBody: true,
          body: Stack(
            children: [
              pages[controller.selectedIndex.value],
              CreateActionMenuOverlay(controller: controller),
            ],
          ),
          bottomNavigationBar: const GlassmorphicBottomNav(),
        ),
      ),
    );
  }
}
