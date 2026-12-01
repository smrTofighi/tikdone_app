import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class HomeViewModel extends GetxController with StateMixin<List<TaskModel>> {
  late TaskRepository _taskRepository;

  HomeViewModel() {
    _taskRepository = TaskRepository();
  }

  // مدیریت باز و بسته شدن تسک‌های تکمیل شده
  final RxBool isCompletedExpanded = true.obs;
  void toggleCompleted() =>
      isCompletedExpanded.value = !isCompletedExpanded.value;

  // لیست زنده تسک‌های امروز
  final RxList<TaskModel> todayTasks = <TaskModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchTodayTasks();
  }

  String get userName {
    if (Get.isRegistered<AuthViewModel>()) {
      final fullName = Get.find<AuthViewModel>().model.userModel.name;
      return fullName.split(' ').first; // فقط نام کوچک را برمی‌گرداند
    }
    return "کاربر";
  }

  String get todayDate {
    final jalali = Jalali.now();
    final f = jalali.formatter;
    return "امروز، ${f.d} ${f.mN}"; 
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

  void toggleTaskStatus(TaskModel task) async {
    final bool originalStatus = task.completed;
    final int previousIndex = todayTasks.indexOf(task);


    todayTasks.remove(task); 
    task.completed = !originalStatus;
    todayTasks.insert(previousIndex != -1 ? previousIndex : 0,
        task); 

    todayTasks.refresh();

    if (Get.isRegistered<CategoriesViewModel>()) {
      // ... (منطق آپدیت متقاطع، فعلا ساده‌سازی میکنیم)
    }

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

        Get.snackbar(
          'خطا در ارتباط',
          'وضعیت تسک ذخیره نشد. لطفاً اینترنت را بررسی کنید.',
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (success) {
      },
    );
  }
}
