import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/services/notification_service.dart';
import 'package:tikdone_app/features/analytics/view_model/analytics_view_model.dart';
import 'package:tikdone_app/features/category/repository/category_repository.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/home/view_model/home_view_model.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/task_model.dart';
// import 'package:tikdone_app/data/models/todo_model.dart'; // مدل تسک‌های شما

class CategoryWorkspaceViewModel extends GetxController
    with StateMixin<List<TaskModel>> {
  late final TaskRepository _taskRepository;
  final NotificationService? _notificationServiceOverride;
  final CategoryModel? _initialCategory;
  TaskRepository get taskRepository => _taskRepository;

  CategoryWorkspaceViewModel({
    TaskRepository? taskRepository,
    NotificationService? notificationService,
    CategoryModel? initialCategory,
  })  : _notificationServiceOverride = notificationService,
        _initialCategory = initialCategory {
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
  // استخراج تسک‌ها بر اساس فیلتر انتخاب شده
  final RxList<TaskModel> allTasks = <TaskModel>[].obs;

  // استخراج تسک‌ها بر اساس فیلتر انتخاب شده همراه با مرتب‌سازی هوشمند
  List<TaskModel> get filteredTasks {
    List<TaskModel> result;

    if (activeFilter.value == 'in_progress') {
      // فقط تسک‌های ناتمام
      result = allTasks.where((task) => !task.completed).toList();
    } else if (activeFilter.value == 'completed') {
      // فقط تسک‌های تمام‌شده
      result = allTasks.where((task) => task.completed).toList();
    } else {
      // حالت 'all' (همه موارد)
      result = allTasks.toList();
    }

    // بخش جادویی: مرتب‌سازی لیست در کسری از ثانیه
    result.sort((a, b) {
      if (!a.completed && b.completed) {
        return -1; // اگر a فعال و b تکمیل شده است، a باید بیاید بالاتر
      }
      if (a.completed && !b.completed) {
        return 1; // اگر a تکمیل و b فعال است، a باید برود پایین‌تر
      }
      return 0; // اگر وضعیت هر دو یکی است، تغییری در ترتیبشان نده
    });

    return result;
  }

  late Rx<CategoryModel> category;

  final taskController = TextEditingController();
  final activeFilter = 'all'.obs;

  @override
  void onInit() {
    super.onInit();
    // دریافت دیتای پاس داده شده از صفحه قبل
    final CategoryModel args = _initialCategory ?? Get.arguments;
    category = args.obs;

    fetchCategoryTasks();
  }

  void fetchCategoryTasks() async {
    change(null, status: RxStatus.loading());

    // درخواست به سرور با آیدی همین دسته‌بندی
    final result = await _taskRepository.getTasksByCategory(category.value.id);
    result.fold(
      (failure) {
        change(null, status: RxStatus.error(failure.message));
      },
      (tasks) {
        // ذخیره در لیست لوکال
        allTasks.assignAll(tasks);

        // مدیریت وضعیت UI بر اساس خالی بودن یا پر بودن لیست
        if (tasks.isEmpty) {
          change(tasks, status: RxStatus.empty());
        } else {
          change(tasks, status: RxStatus.success());
        }
      },
    );
  }

  void quickAddTask() {
    final title = taskController.text.trim();
    if (title.isEmpty) return;

    // TODO: ارسال به Appwrite و سپس آپدیت لوکال لیست
    taskController.clear();
    Get.snackbar('موفق', 'تسک جدید به ${category.value.title} اضافه شد');
  }

  void deleteCategory() {
    Get.defaultDialog(
      title: 'حذف دسته‌بندی',
      titleStyle:
          const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
      middleText:
          'آیا از حذف «${category.value.title}» و تمام تسک‌های آن مطمئن هستید؟',
      textConfirm: 'بله، حذف کن',
      textCancel: 'انصراف',
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      cancelTextColor: Colors.black54,
      onConfirm: () async {
        Get.back(); // بستن دیالوگ
        await _executeDeleteCategory();
      },
    );
  }

  Future<void> _executeDeleteCategory() async {
    final categoryId = category.value.id;
    final tasksSnapshot = List<TaskModel>.from(allTasks);
    final res = await CategoryRepository().deleteCategory(
      categoryId: categoryId,
    );

    res.fold(
      (failure) {
        Get.snackbar(
          'خطا در حذف',
          failure.message,
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (_) {
        for (final t in tasksSnapshot) {
          _notifService?.cancelTaskNotification(t.id);
          _syncHomeTaskDeleted(t.id);
        }

        if (Get.isRegistered<CategoriesViewModel>()) {
          Get.find<CategoriesViewModel>().removeCategoryLocal(categoryId);
        }

        _refreshAnalyticsIfActive();
        Get.back();
        Get.snackbar(
          'موفق',
          'دسته‌بندی با موفقیت حذف شد.',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    );
  }

  @override
  void onClose() {
    taskController.dispose();
    super.onClose();
  }

// تغییر وضعیت تسک (Optimistic Update)
  void toggleTaskStatus(TaskModel task) async {
    // ۱. ذخیره وضعیت قبلی برای حالت خطا (Rollback)
    final bool originalStatus = task.completed;

    // ۲. تغییر خوش‌بینانه در استیتِ لوکال
    task.completed = !originalStatus;

    // ۳. جابجایی تسک بین لیست‌ها و آپدیت عدد پیشرفت
    category.update((val) {
      if (val == null) return;

      // اطمینان از مقداردهی اولیه لیست‌ها
      val.activeTodos ??= [];
      val.unActiveTodos ??= [];

      if (task.completed) {
        // تسک تیک خورده: از لیست فعال حذف، به غیرفعال (تکمیل‌شده) اضافه
        val.activeTodos!.removeWhere((element) => element.id == task.id);
        val.unActiveTodos!.add(task);
        // آپدیت شمارنده
        val.completedTodos += 1;
      } else {
        // تیک تسک برداشته شده: از غیرفعال حذف، به فعال اضافه
        val.unActiveTodos!.removeWhere((element) => element.id == task.id);
        val.activeTodos!.add(task);
        // آپدیت شمارنده
        val.completedTodos =
            (val.completedTodos > 0) ? val.completedTodos - 1 : 0;
      }
    });

    // ۴. اعمال تغییرات در لیست تسک‌ها به صورت آنی
    allTasks.refresh();
    _syncWithMainCategories();
    _syncHomeTaskToggled(task);

    // ۵. ارسال درخواست واقعی به سرور در پس‌زمینه
    final result = await _taskRepository.updateCompleted(
      id: task.id,
      completed: task.completed,
    );

    // ۶. بررسی نتیجه سرور
    result.fold(
      (failure) {
        // اگر سرور خطا داد (اینترنت قطع بود)، تغییرات را برمی‌گردانیم (Rollback)
        task.completed = originalStatus;
        category.update((val) {
          if (val == null) return;
          val.activeTodos ??= [];
          val.unActiveTodos ??= [];

          if (originalStatus) {
            // در واقع تسک تکمیل‌شده بود، پس برش می‌گردونیم
            val.activeTodos!.removeWhere((element) => element.id == task.id);
            val.unActiveTodos!.add(task);
            val.completedTodos += 1;
          } else {
            // در واقع تسک فعال بود
            val.unActiveTodos!.removeWhere((element) => element.id == task.id);
            val.activeTodos!.add(task);
            val.completedTodos =
                (val.completedTodos > 0) ? val.completedTodos - 1 : 0;
          }
        });

        allTasks.refresh();
        _syncWithMainCategories();
        _syncHomeTaskToggled(task);

        // نمایش اخطار به کاربر
        Get.snackbar(
          'خطا در ارتباط',
          'وضعیت تسک در سرور ذخیره نشد. لطفاً اینترنت را بررسی کنید.',
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (success) {
        // مدیریت نوتیفیکیشن هنگام موفقیت تغییر وضعیت چک‌باکس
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

  void addTodoLocal(TaskModel newTodo) {
    // ۱. آپدیت استیتِ دسته‌بندی به صورت زنده
    category.update((val) {
      if (val == null) return;
      val.activeTodos ??= [];
      val.activeTodos!.insert(0, newTodo);
      val.totalTodos += 1;
    });

    // ۲. اضافه کردن تسک به لیست برای رندر شدن در UI
    allTasks.insert(0, newTodo);

    // ۳. رفع باگ اول: اگر صفحه روی حالت "خالی" (Empty) بود،
    // حالا که تسک داریم باید وضعیت صفحه را به "موفقیت" (Success) تغییر دهیم
    if (status.isEmpty) {
      change(allTasks, status: RxStatus.success());
    }

    // ۴. آپدیت آمار در صفحه اصلی دسته‌بندی‌ها، صفحه خانه و آنالیتیکس
    _syncWithMainCategories();
    _syncHomeTaskAdded(newTodo);
    _refreshAnalyticsIfActive();
  }

  // آپدیت زنده تسکِ ویرایش شده در رابط کاربری
  void updateTodoLocal(TaskModel updatedTask) {
    // ۱. آپدیت در لیست اصلی (برای رندر شدن سریع در UI)
    final index = allTasks.indexWhere((t) => t.id == updatedTask.id);
    if (index != -1) {
      allTasks[index] = updatedTask;
      allTasks.refresh();
    }

    // ۲. آپدیت در لیست‌های دسته‌بندی برای حفظ یکپارچگی اطلاعات
    category.update((val) {
      if (val == null) return;
      if (updatedTask.completed) {
        final i =
            val.unActiveTodos?.indexWhere((t) => t.id == updatedTask.id) ?? -1;
        if (i != -1) val.unActiveTodos![i] = updatedTask;
      } else {
        final i =
            val.activeTodos?.indexWhere((t) => t.id == updatedTask.id) ?? -1;
        if (i != -1) val.activeTodos![i] = updatedTask;
      }
    });

    _syncWithMainCategories();
    _syncHomeTaskUpdated(updatedTask);
    _refreshAnalyticsIfActive();
  }

  // ==========================================
  // متدهای حذف تسک (Optimistic Delete)
  // ==========================================
  void deleteTask(TaskModel task) {
    Get.defaultDialog(
      title: 'حذف تسک',
      titleStyle:
          const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
      middleText: 'آیا از حذف "${task.title}" مطمئن هستید؟',
      textConfirm: 'بله، حذف کن',
      textCancel: 'انصراف',
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      cancelTextColor: Colors.black54,
      onConfirm: () {
        Get.back(); // بستن دیالوگ
        _executeDeleteTask(task);
      },
    );
  }

  void _executeDeleteTask(TaskModel task) async {
    // ۱. ذخیره وضعیت قبل برای رول‌بک (بازگشت) احتمالی در صورت قطعی اینترنت
    final bool wasCompleted = task.completed;
    final int previousIndex = allTasks.indexOf(task);

    // ۲. حذف خوش‌بینانه از لیست اصلی UI
    allTasks.removeWhere((t) => t.id == task.id);

    // ۳. آپدیت مقادیر دسته‌بندی به صورت زنده
    category.update((val) {
      if (val == null) return;
      val.totalTodos = (val.totalTodos > 0) ? val.totalTodos - 1 : 0;

      if (wasCompleted) {
        val.completedTodos =
            (val.completedTodos > 0) ? val.completedTodos - 1 : 0;
        val.unActiveTodos?.removeWhere((t) => t.id == task.id);
      } else {
        val.activeTodos?.removeWhere((t) => t.id == task.id);
      }
    });

    // ۴. آپدیت زنده آمار در صفحه اصلی و صفحه خانه
    _syncWithMainCategories();
    _syncHomeTaskDeleted(task.id);

    // ۵. مدیریت حالت Empty (اگر آخرین تسک را پاک کردیم، صفحه باید پیام خالی بودن بدهد)
    if (allTasks.isEmpty) {
      change(allTasks, status: RxStatus.empty());
    }

    // ۶. ارسال درخواست واقعی به سرور در پس‌زمینه
    final result = await _taskRepository.deleteTask(id: task.id);

    result.fold(
      (failure) {
        // ۷. رول‌بک در صورت خطا
        if (previousIndex != -1) {
          allTasks.insert(previousIndex, task);
        } else {
          allTasks.add(task);
        }

        category.update((val) {
          if (val == null) return;
          val.totalTodos += 1;

          if (wasCompleted) {
            val.completedTodos += 1;
            val.unActiveTodos?.add(task);
          } else {
            val.activeTodos?.add(task);
          }
        });

        _syncWithMainCategories();
        _syncHomeTaskAdded(task);

        if (allTasks.isNotEmpty && status.isEmpty) {
          change(allTasks, status: RxStatus.success());
        }

        Get.snackbar(
          'خطا در حذف',
          'ارتباط با سرور برقرار نشد و تسک برگردانده شد.',
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (success) {
        _notifService?.cancelTaskNotification(task.id);
        _refreshAnalyticsIfActive();
      },
    );
  }

  // متدهای کمکی برای یکپارچه‌سازی وضعیت با صفحه دسته‌بندی‌ها، صفحه خانه و آنالیتیکس
  void _syncWithMainCategories() {
    if (Get.isRegistered<CategoriesViewModel>()) {
      final categoriesVM = Get.find<CategoriesViewModel>();
      final index = categoriesVM.allCategories
          .indexWhere((c) => c.id == category.value.id);
      if (index != -1) {
        categoriesVM.allCategories[index] = category.value;
        categoriesVM.allCategories.refresh();
      }
    }
  }

  void _syncHomeTaskAdded(TaskModel task) {
    if (Get.isRegistered<HomeViewModel>() &&
        !Get.isPrepared<HomeViewModel>()) {
      Get.find<HomeViewModel>().syncTaskAdded(task);
    }
  }

  void _syncHomeTaskUpdated(TaskModel task) {
    if (Get.isRegistered<HomeViewModel>() &&
        !Get.isPrepared<HomeViewModel>()) {
      Get.find<HomeViewModel>().syncTaskUpdated(task);
    }
  }

  void _syncHomeTaskToggled(TaskModel task) {
    if (Get.isRegistered<HomeViewModel>() &&
        !Get.isPrepared<HomeViewModel>()) {
      Get.find<HomeViewModel>().syncTaskStatusToggled(task);
    }
  }

  void _syncHomeTaskDeleted(String taskId) {
    if (Get.isRegistered<HomeViewModel>() &&
        !Get.isPrepared<HomeViewModel>()) {
      Get.find<HomeViewModel>().syncTaskDeleted(taskId);
    }
  }

  void _refreshAnalyticsIfActive() {
    if (Get.isRegistered<AnalyticsViewModel>() &&
        !Get.isPrepared<AnalyticsViewModel>()) {
      Get.find<AnalyticsViewModel>().fetchAnalyticsData();
    }
  }
}
