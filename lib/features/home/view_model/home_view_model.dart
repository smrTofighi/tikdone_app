import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import 'package:tikdone_app/data/models/todo_model.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class HomeViewModel extends GetxController with StateMixin<List<TodoModel>> {
  late TaskRepository _taskRepository;

  HomeViewModel() {
    _taskRepository = TaskRepository();
  }

  // مدیریت باز و بسته شدن تسک‌های تکمیل شده
  final RxBool isCompletedExpanded = true.obs;
  void toggleCompleted() =>
      isCompletedExpanded.value = !isCompletedExpanded.value;

  // لیست زنده تسک‌های امروز
  final RxList<TodoModel> todayTasks = <TodoModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchTodayTasks();
  }

  // ==========================================
  // فیلترها و اطلاعات محاسبه‌شونده (بدون نیاز به سرور)
  // ==========================================

  // ۱. خواندن نام کاربر مستقیماً از حافظه (کش لاگین)
  String get userName {
    if (Get.isRegistered<AuthViewModel>()) {
      final fullName = Get.find<AuthViewModel>().model.userModel.name;
      return fullName.split(' ').first; // فقط نام کوچک را برمی‌گرداند
    }
    return "کاربر";
  }

  // ۲. تاریخ امروز (موقتاً میلادی، بعداً با shamsi_date تبدیل می‌کنیم)
  String get todayDate {
    final jalali = Jalali.now();
    final f = jalali.formatter;
    return "امروز، ${f.d} ${f.mN}"; // خروجی: امروز، ۱۸ اردیبهشت
  }

  // ۳. خواندن دسته‌بندی‌ها مستقیماً از رم (بدون ریکوئست جدید)
  List<CategoryModel> get topCategories {
    if (Get.isRegistered<CategoriesViewModel>()) {
      final cats = Get.find<CategoriesViewModel>().allCategories.toList();
      // مرتب‌سازی: دسته‌هایی که تسک فعال بیشتری دارند اول باشند
      cats.sort((a, b) => b.activeTasks.compareTo(a.activeTasks));
      return cats.take(4).toList(); // نمایش حداکثر ۴ دسته برتر
    }
    return [];
  }

  // ۴. فیلتر کردن تسک‌های ناتمام امروز و مرتب‌سازی بر اساس اولویت
  List<TodoModel> get pendingTasks {
    final pending = todayTasks.where((t) => !t.completed).toList();
    pending.sort((a, b) => b.priority.compareTo(a.priority));
    return pending;
  }

  // ۵. فیلتر تسک‌های تکمیل‌شده امروز
  List<TodoModel> get completedTasks =>
      todayTasks.where((t) => t.completed).toList();

  int get completedTasksCount => completedTasks.length;
  int get totalTasksCount => todayTasks.length;

  double get progressPercent =>
      totalTasksCount == 0 ? 0 : completedTasksCount / totalTasksCount;
  int get progressPercentInt => (progressPercent * 100).toInt();

  // ==========================================
  // متد واکشی اطلاعات از سرور
  // ==========================================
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
  // ==========================================
  // متد تغییر وضعیت تسک در صفحه خانه
  // ==========================================
  void toggleTaskStatus(TodoModel task) async {
    final bool originalStatus = task.completed;
    final int previousIndex = todayTasks.indexOf(task);

    // ۱. آپدیت خوش‌بینانه در حافظه لوکال
    todayTasks.remove(task); // حذف موقت
    task.completed = !originalStatus; // تغییر وضعیت
    todayTasks.insert(previousIndex != -1 ? previousIndex : 0,
        task); // برگرداندن به لیست با وضعیت جدید

    // رفرش کردن لیست برای اعمال تغییرات در UI
    todayTasks.refresh();

    // اگر صفحه اصلی دسته‌بندی‌ها باز باشه، اونجا هم باید آپدیت بشه
    if (Get.isRegistered<CategoriesViewModel>()) {
      // ... (منطق آپدیت متقاطع، فعلا ساده‌سازی میکنیم)
    }

    // ۲. ارسال درخواست به سرور
    final result = await _taskRepository.updateCompleted(
      id: task.id,
      completed: task.completed,
    );

    result.fold(
      (failure) {
        // ۳. در صورت خطا (مثلا قطعی اینترنت)، تغییرات رو برمی‌گردونیم
        todayTasks.remove(task);
        task.completed = originalStatus;
        todayTasks.insert(previousIndex != -1 ? previousIndex : 0, task);
        todayTasks.refresh();

        Get.snackbar(
          'خطا در ارتباط',
          'وضعیت تسک ذخیره نشد. لطفاً اینترنت را بررسی کنید.',
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (success) {
        // موفقیت‌آمیز
      },
    );
  }
}
