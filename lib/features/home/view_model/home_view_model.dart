import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/utils/custom_snackbar.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/services/notification_service.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class HomeViewModel extends GetxController with StateMixin<List<TaskModel>> {
  late final TaskRepository _taskRepository;
  final NotificationService? _notificationServiceOverride;

  HomeViewModel({
    TaskRepository? taskRepository,
    NotificationService? notificationService,
  }) : _notificationServiceOverride = notificationService {
    _taskRepository = taskRepository ?? TaskRepository();
  }

  NotificationService? get _notifService {
    if (_notificationServiceOverride != null) {
      return _notificationServiceOverride;
    }
    if (locator.isRegistered<NotificationService>()) {
      return locator<NotificationService>();
    }
    return null;
  }

  // مدیریت باز و بسته شدن تسک‌های تکمیل شده
  final RxBool isCompletedExpanded = true.obs;
  void toggleCompleted() =>
      isCompletedExpanded.value = !isCompletedExpanded.value;

  final RxBool isCreatingQuickTask = false.obs;

  // لیست زنده تسک‌های امروز
  final RxList<TaskModel> todayTasks = <TaskModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchTodayTasks();
  }

  String get userName {
    if (Get.isRegistered<AuthViewModel>()) {
      final authVM = Get.find<AuthViewModel>();
      final fullName =
          authVM.currentUser.value?.name ?? authVM.model.userModel.name;
      return fullName.split(' ').first; // فقط نام کوچک را برمی‌گرداند
    }
    return 'کاربر';
  }

  String get todayDate {
    final jalali = Jalali.now();
    final f = jalali.formatter;
    return 'امروز، ${f.d} ${f.mN}';
  }

  List<CategoryModel> get availableCategories {
    if (Get.isRegistered<CategoriesViewModel>()) {
      return Get.find<CategoriesViewModel>().allCategories.toList();
    }
    return [];
  }

  CategoryModel? findCategoryById(String categoryId) {
    if (categoryId.isEmpty || !Get.isRegistered<CategoriesViewModel>()) {
      return null;
    }
    final cats = Get.find<CategoriesViewModel>().allCategories;
    for (final cat in cats) {
      if (cat.id == categoryId) return cat;
    }
    return null;
  }

  List<CategoryModel> get topCategories {
    if (Get.isRegistered<CategoriesViewModel>()) {
      final cats = Get.find<CategoriesViewModel>().allCategories.toList();
      cats.sort((a, b) => b.activeTasks.compareTo(a.activeTasks));
      return cats.take(3).toList();
    }
    return [];
  }

  List<TaskModel> get pendingTasks {
    final pending = todayTasks.where((t) => !t.completed).toList();
    pending.sort((a, b) => b.priority.compareTo(a.priority));
    return pending;
  }

  List<TaskModel> get completedTasks =>
      todayTasks.where((t) => t.completed).toList();

  int get completedTasksCount => completedTasks.length;
  int get totalTasksCount => todayTasks.length;

  double get progressPercent =>
      totalTasksCount == 0 ? 0 : completedTasksCount / totalTasksCount;
  int get progressPercentInt => (progressPercent * 100).toInt();

  void fetchTodayTasks() async {
    change(null, status: RxStatus.loading());

    final result = await _taskRepository.getTodayTasks();

    result.fold(
      (failure) => change(null, status: RxStatus.error(failure.message)),
      (tasks) {
        todayTasks.assignAll(tasks);
        if (tasks.isEmpty) {
          change(tasks, status: RxStatus.empty());
        } else {
          change(tasks, status: RxStatus.success());
        }
      },
    );
  }

  Future<bool> createTodayTask(
    BuildContext context, {
    required String title,
    String description = '',
    required String categoryId,
    int priority = 0,
    TimeOfDay? dueTime,
    bool enableAlarm = false,
    String reminderPreset = 'on_time',
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      _showSafeError(context, 'لطفاً عنوان تسک را وارد کنید.');
      return false;
    }
    if (categoryId.isEmpty) {
      _showSafeError(context, 'لطفاً یک دسته‌بندی انتخاب کنید.');
      return false;
    }

    final now = DateTime.now();
    final DateTime finalDueDate = dueTime != null
        ? DateTime(now.year, now.month, now.day, dueTime.hour, dueTime.minute)
        : DateTime(now.year, now.month, now.day, 23, 59);

    DateTime? finalRemindAt;
    if (enableAlarm) {
      if (reminderPreset == '10m') {
        finalRemindAt = finalDueDate.subtract(const Duration(minutes: 10));
      } else if (reminderPreset == '30m') {
        finalRemindAt = finalDueDate.subtract(const Duration(minutes: 30));
      } else {
        finalRemindAt = finalDueDate;
      }

      if (!finalRemindAt.isAfter(now)) {
        _showSafeError(
          context,
          'زمان یادآور باید از ساعت فعلی بیشتر باشد.',
        );
        return false;
      }
    }

    isCreatingQuickTask.value = true;

    try {
      final result = await _taskRepository.createTask(
        title: trimmedTitle,
        description: description.trim(),
        categoryId: categoryId,
        priority: priority,
        dueDate: finalDueDate,
        remindAt: finalRemindAt,
      );

      return await result.fold<Future<bool>>(
        (failure) async {
          _showSafeError(context, failure.message);
          return false;
        },
        (document) async {
          final newTask = TaskModel.fromJson(document.data);

          if (finalRemindAt != null) {
            try {
              await _notifService?.scheduleTaskNotification(
                taskId: newTask.id,
                title: newTask.title,
                body: newTask.description ?? '',
                scheduledTime: finalRemindAt,
              );
            } catch (e) {
              debugPrint('Schedule notification error: $e');
            }
          }

          todayTasks.insert(0, newTask);
          if (status.isEmpty) {
            change(todayTasks, status: RxStatus.success());
          }

          _syncCategoryTaskAdded(categoryId, newTask);
          _refreshAnalyticsIfActive();

          return true;
        },
      );
    } finally {
      isCreatingQuickTask.value = false;
    }
  }

  void toggleTaskStatus(TaskModel task) async {
    final bool originalStatus = task.completed;
    final int previousIndex = todayTasks.indexOf(task);

    todayTasks.remove(task);
    task.completed = !originalStatus;
    todayTasks.insert(previousIndex != -1 ? previousIndex : 0, task);
    todayTasks.refresh();

    _syncCategoryTaskToggled(task);

    final result = await _taskRepository.updateCompleted(
      id: task.id,
      completed: task.completed,
    );

    result.fold(
      (failure) {
        todayTasks.remove(task);
        task.completed = originalStatus;
        todayTasks.insert(previousIndex != -1 ? previousIndex : 0, task);
        todayTasks.refresh();

        _syncCategoryTaskToggled(task);

        Get.snackbar(
          'خطا در ارتباط',
          'وضعیت تسک ذخیره نشد. لطفاً اینترنت را بررسی کنید.',
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (success) {
        final notifService = _notifService;
        if (notifService != null) {
          if (task.completed) {
            notifService.cancelTaskNotification(task.id);
          } else if (task.remindAt != null) {
            notifService.scheduleTaskNotification(
              taskId: task.id,
              title: task.title,
              body: task.description ?? '',
              scheduledTime: task.remindAt!,
            );
          }
        }
        _refreshAnalyticsIfActive();
      },
    );
  }

  bool _isDueToday(DateTime? dueDate) {
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate.year == now.year &&
        dueDate.month == now.month &&
        dueDate.day == now.day;
  }

  void syncTaskAdded(TaskModel task) {
    if (!_isDueToday(task.dueDate)) return;

    final existingIndex = todayTasks.indexWhere((t) => t.id == task.id);
    if (existingIndex != -1) {
      todayTasks[existingIndex] = task;
      todayTasks.refresh();
    } else {
      todayTasks.insert(0, task);
    }

    if (status.isEmpty) {
      change(todayTasks, status: RxStatus.success());
    }
  }

  void syncTaskUpdated(TaskModel updatedTask) {
    final index = todayTasks.indexWhere((t) => t.id == updatedTask.id);
    final bool dueToday = _isDueToday(updatedTask.dueDate);

    if (index != -1 && dueToday) {
      todayTasks[index] = updatedTask;
      todayTasks.refresh();
    } else if (index != -1 && !dueToday) {
      todayTasks.removeAt(index);
      if (todayTasks.isEmpty) {
        change(todayTasks, status: RxStatus.empty());
      }
    } else if (index == -1 && dueToday) {
      todayTasks.insert(0, updatedTask);
      if (status.isEmpty) {
        change(todayTasks, status: RxStatus.success());
      }
    }
  }

  void syncTaskStatusToggled(TaskModel task) {
    final index = todayTasks.indexWhere((t) => t.id == task.id);
    if (index == -1) return;

    todayTasks[index].completed = task.completed;
    todayTasks.refresh();
  }

  void syncTaskDeleted(String taskId) {
    final removedCount = todayTasks.length;
    todayTasks.removeWhere((t) => t.id == taskId);
    if (todayTasks.length != removedCount && todayTasks.isEmpty) {
      change(todayTasks, status: RxStatus.empty());
    }
  }

  void _syncCategoryTaskAdded(String categoryId, TaskModel newTask) {
    if (!Get.isRegistered<CategoriesViewModel>()) return;
    final categoriesVM = Get.find<CategoriesViewModel>();
    final index =
        categoriesVM.allCategories.indexWhere((c) => c.id == categoryId);
    if (index == -1) return;

    final category = categoriesVM.allCategories[index];
    category.totalTodos += 1;
    category.activeTodos ??= [];
    category.activeTodos!.insert(0, newTask);
    categoriesVM.allCategories[index] = category;
    categoriesVM.allCategories.refresh();
  }

  void _syncCategoryTaskToggled(TaskModel task) {
    if (!Get.isRegistered<CategoriesViewModel>()) return;
    final categoriesVM = Get.find<CategoriesViewModel>();
    final index =
        categoriesVM.allCategories.indexWhere((c) => c.id == task.categoryId);
    if (index == -1) return;

    final category = categoriesVM.allCategories[index];
    category.activeTodos ??= [];
    category.unActiveTodos ??= [];

    if (task.completed) {
      category.completedTodos += 1;
      category.activeTodos!.removeWhere((t) => t is TaskModel && t.id == task.id);
      category.unActiveTodos!.add(task);
    } else {
      category.completedTodos =
          category.completedTodos > 0 ? category.completedTodos - 1 : 0;
      category.unActiveTodos!.removeWhere((t) => t is TaskModel && t.id == task.id);
      category.activeTodos!.add(task);
    }

    categoriesVM.allCategories[index] = category;
    categoriesVM.allCategories.refresh();
  }

  void _refreshAnalyticsIfActive() {
    if (Get.isRegistered<AnalyticsViewModel>() &&
        !Get.isPrepared<AnalyticsViewModel>()) {
      Get.find<AnalyticsViewModel>().fetchAnalyticsData();
    }
  }

  void _showSafeError(BuildContext context, String message) {
    if (context.mounted && Overlay.maybeOf(context) != null) {
      CustomSnackbar.showError(context, message);
    }
  }
}
