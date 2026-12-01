import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/themes/app_theme_colors.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/core/values/icons.dart';
import 'package:tikdone_app/features/main/widgets/loading.dart';
import 'package:tikdone_app/data/models/todo_model.dart';
import 'package:tikdone_app/data/models/category_model.dart';

import '../view_model/home_view_model.dart';
import 'package:tikdone_app/features/main/view_model/main_view_model.dart';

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
              _buildGreetingBanner(context),
              const SizedBox(height: 24),
              _buildCategoriesSlider(context),
              const SizedBox(height: 24),

              // مدیریت لودینگ و خطا برای لیست تسک‌ها با controller.obx
              controller.obx(
                (state) => Column(
                  children: [
                    _buildActiveTasksHeader(context),
                    const SizedBox(height: 12),
                    _buildActiveTasksList(context),
                    const SizedBox(height: 24),
                    _buildCompletedTasksSection(context),
                  ],
                ),
                onLoading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40.0),
                  child: Center(child: Loading(color: AppColors.primary)),
                ),
                onError: (error) => Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Center(
                      child: Text(error ?? 'خطا در دریافت اطلاعات',
                          style: const TextStyle(color: Colors.red))),
                ),
                // حالت کلاً خالی (هیچ تسکی برای امروز نیست)
                onEmpty: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40.0),
                  child: Column(
                    children: [
                      const Text('🎉', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 16),
                      Text('هیچ تسکی برای امروز نداری!',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: context.appTextColor)),
                      const SizedBox(height: 8),
                      Text('میتونی استراحت کنی یا یک کار جدید تعریف کنی.',
                          style: TextStyle(
                              fontSize: 12, color: context.appMutedTextColor)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Get.toNamed(AppPages.createTask),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                        child: const Text('ایجاد تسک جدید'),
                      )
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // ۱. بنر خوش‌آمدگویی و پروگرس روزانه
  // ==========================================
  Widget _buildGreetingBanner(BuildContext context) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            left: -40,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.15))),
            ),
          ),
          Positioned(
            bottom: -30,
            right: -30,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.purpleAccent.withValues(alpha: 0.15))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text('سلام، ${controller.userName} عزیز',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.appTextColor)),
                        const SizedBox(width: 6),
                        const Text('👋', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(controller.todayDate,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('روز پرانرژی و موفقی داشته باشی! برنامه‌ات آماده است:',
                    style: TextStyle(
                        fontSize: 12, color: context.appMutedTextColor)),
                const SizedBox(height: 16),

                // پروگرس‌بار واکنش‌گرا
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: context.appBackgroundColor.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_rounded,
                                  size: 16, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Obx(() => Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                            text:
                                                '${controller.completedTasksCount}',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary)),
                                        const TextSpan(
                                            text: ' تسک انجام شده از '),
                                        TextSpan(
                                            text:
                                                '${controller.totalTasksCount} کار امروز'),
                                      ],
                                    ),
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: context.appTextColor),
                                  )),
                            ],
                          ),
                          Obx(() => Text('${controller.progressPercentInt}٪',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 8,
                        width: double.infinity,
                        decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(10)),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Obx(() => AnimatedContainer(
                                duration: const Duration(milliseconds: 800),
                                curve: Curves.easeOut,
                                width:
                                    (MediaQuery.of(context).size.width - 90) *
                                        controller.progressPercent,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [
                                    AppColors.primary,
                                    Colors.blueAccent
                                  ]),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              )),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ۲. اسلایدر دسته‌بندی‌ها
  // ==========================================
  Widget _buildCategoriesSlider(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(4))),
                const SizedBox(width: 6),
                Text('دسته‌بندی‌های برتر',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor)),
              ],
            ),
            InkWell(
              onTap: () {
                // سوییچ به تب دوم (تب دسته‌بندی‌ها) در باتم‌نویگیشن
                if (Get.isRegistered<MainViewModel>()) {
                  Get.find<MainViewModel>().changePage(1);
                }
              },
              child: Row(
                children: [
                  Text('مشاهده همه',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold)),
                  Icon(Icons.chevron_right_rounded,
                      size: 16, color: AppColors.primary),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: Obx(() {
            final categories = controller.topCategories;

            // مدیریت حالت خالی
            if (categories.isEmpty) {
              return Center(
                child: TextButton.icon(
                  onPressed: () => Get.toNamed(AppPages.createCategory),
                  icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                  label: const Text('ساخت اولین دسته‌بندی',
                      style: TextStyle(color: AppColors.primary)),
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
                return _buildCategoryCard(context, categories[index]);
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCategoryCard(BuildContext context, CategoryModel category) {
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
                offset: const Offset(0, 2))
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
                        color: color.withValues(alpha: 0.3))),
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
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(category.title,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: context.appTextColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text('${category.activeTasks} تسک فعال',
                          style: TextStyle(
                              fontSize: 10, color: context.appMutedTextColor)),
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

  // ==========================================
  // ۳. لیست تسک‌های در انتظار
  // ==========================================
  Widget _buildActiveTasksHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 6),
            Text('وظایف در انتظار',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.appTextColor)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12)),
              child: Obx(() => Text('${controller.pendingTasks.length}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange))),
            )
          ],
        ),
      ],
    );
  }

  Widget _buildActiveTasksList(BuildContext context) {
    return Obx(() {
      final tasks = controller.pendingTasks;

      if (tasks.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: context.appCardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade100)),
          child: Row(
            children: [
              Text('😎', style: TextStyle(fontSize: 24)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('عالیه!',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.green)),
                    Text('تمام وظایف امروزت رو انجام دادی.',
                        style: TextStyle(
                            fontSize: 12, color: context.appMutedTextColor)),
                  ],
                ),
              )
            ],
          ),
        );
      }

      return Column(
        children:
            tasks.map((task) => _buildActiveTaskItem(context, task)).toList(),
      );
    });
  }

  Widget _buildActiveTaskItem(BuildContext context, TodoModel task) {
    // پیدا کردن نام و رنگ دسته‌بندی تسک از حافظه
    String catName = 'بدون دسته';
    Color catColor = Colors.grey;

    // اگر لیست دسته‌بندی‌ها در حافظه باشد، اطلاعات آن را می‌خوانیم
    // if (Get.isRegistered<CategoriesViewModel>()) {
    //   final cat = Get.find<CategoriesViewModel>().allCategories.firstWhereOrNull((c) => c.id == task.categoryId);
    //   if (cat != null) {
    //     catName = cat.title;
    //     catColor = ThemeHelper.parsePrimaryColor(cat.theme);
    //   }
    // }

    // فرمت‌بندی ساعت یادآوری
    String timeStr = '';
    if (task.remindAt != null) {
      timeStr =
          '${task.remindAt!.hour.toString().padLeft(2, '0')}:${task.remindAt!.minute.toString().padLeft(2, '0')}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appCardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // دکمه چک‌باکس (وقتی روش کلیک شه باید بره تو لیست تکمیل شده‌ها)
          InkWell(
            onTap: () {
              controller.toggleTaskStatus(task);
            },
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                  color: context.appBackgroundColor,
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.check_rounded,
                  size: 16, color: Colors.transparent),
            ),
          ),
          const SizedBox(width: 12),
          // متن و تگ‌ها
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: context.appTextColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildTag(catName, catColor),
                    if (task.priority > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.priority_high_rounded,
                                size: 10, color: Colors.red),
                            const SizedBox(width: 2),
                            const Text('فوری',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors
                                        .red)), // بر اساس منطق خودت عوض کن
                          ],
                        ),
                      ),
                    if (timeStr.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded,
                              size: 12, color: context.appMutedTextColor),
                          const SizedBox(width: 4),
                          Text(timeStr,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: context.appMutedTextColor)),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: color),
          const SizedBox(width: 4),
          Text(text,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  // ==========================================
  // ۴. تسک‌های تکمیل شده (Collapsible)
  // ==========================================
  Widget _buildCompletedTasksSection(BuildContext context) {
    return Obx(() {
      final tasks = controller.completedTasks;

      if (tasks.isEmpty) {
        return const SizedBox
            .shrink(); // اگر تسک تکمیلی نبود کلاً بخش را مخفی کن
      }

      return Column(
        children: [
          InkWell(
            onTap: controller.toggleCompleted,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: context.appBackgroundColor,
                  borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text('تسک‌های انجام‌شده امروز',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: context.appMutedTextColor)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(12)),
                        child: Text('${tasks.length}',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: context.appTextColor)),
                      )
                    ],
                  ),
                  AnimatedRotation(
                    turns: controller.isCompletedExpanded.value ? 0 : -0.25,
                    duration: const Duration(milliseconds: 300),
                    child: Icon(Icons.expand_more_rounded,
                        size: 20, color: context.appMutedTextColor),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Column(
                children: tasks
                    .map((task) => _buildCompletedTaskItem(context, task))
                    .toList(),
              ),
            ),
            secondChild: const SizedBox(width: double.infinity, height: 0),
            crossFadeState: controller.isCompletedExpanded.value
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      );
    });
  }

  Widget _buildCompletedTaskItem(BuildContext context, TodoModel task) {
    String timeStr = '';
    if (task.remindAt != null) {
      timeStr =
          '${task.remindAt!.hour.toString().padLeft(2, '0')}:${task.remindAt!.minute.toString().padLeft(2, '0')}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: context.appCardColor.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          InkWell(
            onTap: () => controller.toggleTaskStatus(task),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.check_rounded,
                  size: 16, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title,
                    style: const TextStyle(
                        fontSize: 13,
                        decoration: TextDecoration.lineThrough,
                        color: Colors.grey)),
                if (timeStr.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(timeStr,
                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ]
              ],
            ),
          ),
          const Icon(Icons.done_all_rounded,
              size: 18, color: AppColors.primary),
        ],
      ),
    );
  }
}
