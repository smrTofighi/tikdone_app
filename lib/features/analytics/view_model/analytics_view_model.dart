import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/values/colors.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class AnalyticsViewModel extends GetxController with StateMixin {
  late final TaskRepository _taskRepository;

  AnalyticsViewModel() {
    _taskRepository = TaskRepository();
  }

  final RxList<TaskModel> allTasks = <TaskModel>[].obs;

  final RxString activeTimeRange = 'week'.obs;

  final RxInt totalTasks = 0.obs;
  final RxInt completedTasks = 0.obs;
  final RxInt currentStreak = 0.obs;
  final RxInt currentLevel = 1.obs;
  final RxInt averageTasksPerDay = 0.obs;

  final RxList<double> weeklyData = <double>[0, 0, 0, 0, 0, 0, 0].obs;

  final RxList categoryStats = [].obs;

  final RxString bestCategoryName = 'در حال بررسی ...'.obs;
  final RxInt bestCategoryPercent = 0.obs;

  double get compeletionRate => totalTasks.value == 0
      ? 0.0
      : (completedTasks.value / totalTasks.value) * 100;

  @override
  void onInit() {
    super.onInit();
    fetchAnalyticsData();
  }

  void setTimeRange(String range) {
    if (activeTimeRange.value == range) return;
    activeTimeRange.value = range;
    _calculateAnalytics(); // محاسبه مجدد آنی بدون درخواست به سرور
  }

  Future<void> fetchAnalyticsData() async {
    change(null, status: RxStatus.loading());

    final result = await _taskRepository.getAllUserTasks();

    result.fold(
      (failure) {
        change(null, status: RxStatus.error(failure.message));
      },
      (tasks) {
        allTasks.assignAll(tasks);
        _calculateGlobalStreakAndLevel();
        _calculateAnalytics();
        if (tasks.isEmpty) {
          change(tasks, status: RxStatus.empty());
        } else {
          change(tasks, status: RxStatus.success());
        }
      },
    );
  }

  void _calculateAnalytics() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    // filter tasks based on the selected time range
    List<TaskModel> filteredTasks = allTasks.where((task) {
      final date = task.dueDate;
      if (date == null) {
        return activeTimeRange.value == 'year';
      }

      switch (activeTimeRange.value) {
        case "today":
          return date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;
        case "week":
          final weekAgo = todayStart.subtract(Duration(days: 7));
          return date.isAfter(weekAgo) &&
              date.isBefore(todayStart.add(Duration(days: 1)));
        case "month":
          final monthAgo = DateTime(now.year, now.month - 1, now.day);
          return date.isAfter(monthAgo) &&
              date.isBefore(todayStart.add(Duration(days: 1)));
        case "year":
        default:
          return true;
      }
    }).toList();

    totalTasks.value = filteredTasks.length;
    final completedList =
        filteredTasks.where((task) => task.completed).toList();
    completedTasks.value = completedList.length;

    int daysDivisor = 1;
    if (activeTimeRange.value == 'week') daysDivisor = 7;
    if (activeTimeRange.value == 'month') daysDivisor = 30;
    if (activeTimeRange.value == 'year') daysDivisor = 365;
    averageTasksPerDay.value = (completedTasks.value / daysDivisor).ceil();

    List<double> daysCount = [0, 0, 0, 0, 0, 0, 0];
    for (var task in completedList) {
      if (task.dueDate != null) {
        int shamsiDayIndex = (task.dueDate!.weekday + 1) % 7;
        daysCount[shamsiDayIndex] += 1;
      }
    }

    weeklyData.assignAll(daysCount);

    _calculateCategoryBreakdown(filteredTasks);
  }

  void _calculateCategoryBreakdown(List<TaskModel> tasks) {
    if (!Get.isRegistered<CategoriesViewModel>() || tasks.isEmpty) {
      categoryStats.clear();
      bestCategoryName.value = 'داده‌ای ثبت نشده';
      bestCategoryPercent.value = 0;
      return;
    }
    final categories = Get.find<CategoriesViewModel>().allCategories;
    List stats = [];
    String topCatName = 'عمومی';
    int maxCompletedRate = -1;
    for (var cat in categories) {
      final catTasks = tasks.where((t) => t.categoryId == cat.id).toList();
      if (catTasks.isNotEmpty) {
        final percent = ((catTasks.length / tasks.length) * 100).round();
        final Color catColor = ThemeHelper.parsePrimaryColor(cat.theme);

        stats.add({
          'title': cat.title,
          'tasks': catTasks.length,
          'percent': percent,
          'color': catColor.toARGB32(),
        });

        final catCompleted = catTasks.where((t) => t.completed).length;
        final catSuccessRate = ((catCompleted / catTasks.length) * 100).round();
        if (catSuccessRate > maxCompletedRate) {
          maxCompletedRate = catSuccessRate;
          topCatName = cat.title;
        }
      }
    }

    stats.sort((a, b) => (b['tasks'] as int).compareTo(a['tasks'] as int));
    categoryStats.assignAll(stats);

    bestCategoryName.value = topCatName;
    bestCategoryPercent.value = maxCompletedRate > 0 ? maxCompletedRate : 0;
  }

  void _calculateGlobalStreakAndLevel() {
    final completedWithDate = allTasks
        .where((t) => t.completed && t.dueDate != null)
        .map((t) => DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day))
        .toSet()
        .toList();

    completedWithDate
        .sort((a, b) => b.compareTo(a)); // مرتب‌سازی نزولی (جدیدترین اول)

    int streak = 0;
    DateTime checkDate =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    // اگر امروز هنوز تسکی تیک نخورده، بررسی را از دیروز شروع کن تا زنجیره نپرد
    if (!completedWithDate.contains(checkDate)) {
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    while (completedWithDate.contains(checkDate)) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    currentStreak.value = streak;

    // محاسبه سطح کاربر (مثلاً به ازای هر ۱۰ تسک تکمیل‌شده، ۱ سطح بالا می‌رود)
    final totalAllTimeCompleted = allTasks.where((t) => t.completed).length;
    currentLevel.value = (totalAllTimeCompleted ~/ 10) + 1;
  }
}
