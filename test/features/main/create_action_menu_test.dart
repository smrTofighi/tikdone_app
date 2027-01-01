import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/features/home/views/widgets/home_empty_state.dart';
import 'package:tikdone_app/features/main/view_model/main_view_model.dart';
import 'package:tikdone_app/features/main/views/widgets/create_action_menu_overlay.dart';
import 'package:tikdone_app/features/main/views/widgets/glassmorphic_bottom_nav.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(Get.reset);

  testWidgets('Bottom nav + button toggles animated create action menu',
      (tester) async {
    final controller = Get.put(MainViewModel());

    await tester.pumpWidget(
      GetMaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            extendBody: true,
            body: Stack(
              children: [
                const Center(child: Text('محتوای صفحه')),
                CreateActionMenuOverlay(controller: controller),
              ],
            ),
            bottomNavigationBar: const GlassmorphicBottomNav(),
          ),
        ),
      ),
    );

    // Initially closed
    expect(find.text('کار جدید'), findsNothing);
    expect(find.text('دسته‌بندی جدید'), findsNothing);

    // Tap center '+' button
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(controller.isCreateMenuOpen.value, isTrue);
    expect(find.text('کار جدید'), findsOneWidget);
    expect(find.text('دسته‌بندی جدید'), findsOneWidget);

    // Switching tabs closes the menu automatically
    controller.changePage(1);
    await tester.pumpAndSettle();

    expect(controller.isCreateMenuOpen.value, isFalse);
    expect(controller.selectedIndex.value, 1);
    expect(find.text('کار جدید'), findsNothing);
    expect(find.text('دسته‌بندی جدید'), findsNothing);

    // Re-open and dismiss by tapping the backdrop
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(controller.isCreateMenuOpen.value, isTrue);

    await tester.tapAt(const Offset(50, 50));
    await tester.pumpAndSettle();
    expect(controller.isCreateMenuOpen.value, isFalse);
  });

  testWidgets('HomeEmptyState no longer renders create task ElevatedButton',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HomeEmptyState()),
      ),
    );

    expect(find.text('هیچ کاری برای امروز نداری!'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.text('ایجاد کار جدید'), findsNothing);
  });
}
