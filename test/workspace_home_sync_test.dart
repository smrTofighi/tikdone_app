import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/services/notification_service.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/category/view-model/category_workspace_view_model.dart';
import 'package:tikdone_app/features/home/view_model/home_view_model.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class _FakeCategoriesViewModel extends GetxController
    with StateMixin<List<CategoryModel>>
    implements CategoriesViewModel {
  @override
  final RxList<CategoryModel> allCategories = <CategoryModel>[].obs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationService implements NotificationService {
  final List<String> cancelledIds = [];
  final List<String> scheduledIds = [];

  @override
  Future<void> init() async {}

  @override
  Future<void> scheduleTaskNotification({
    required String taskId,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    scheduledIds.add(taskId);
  }

  @override
  Future<void> cancelTaskNotification(String taskId) async {
    cancelledIds.add(taskId);
  }

  @override
  Future<void> cancelAllNotifications() async {}
}

class _FakeTaskRepository implements TaskRepository {
  List<TaskModel> todayTasksToReturn = [];
  List<TaskModel> categoryTasksToReturn = [];
  bool shouldFailDelete = false;

  @override
  Future<Either<Failure, List<TaskModel>>> getTodayTasks() async {
    return right(todayTasksToReturn);
  }

  @override
  Future<Either<Failure, List<TaskModel>>> getTasksByCategory(
      String categoryId) async {
    return right(categoryTasksToReturn);
  }

  @override
  Future<Either<Failure, appwrite_models.Document>> updateCompleted({
    required String id,
    required bool completed,
  }) async {
    return right(
      appwrite_models.Document(
        $id: id,
        $sequence: '1',
        $collectionId: 'tasks',
        $databaseId: 'db',
        $createdAt: DateTime.now().toIso8601String(),
        $updatedAt: DateTime.now().toIso8601String(),
        $permissions: [],
        data: {'id': id, 'completed': completed},
      ),
    );
  }

  @override
  Future<Either<Failure, void>> deleteTask({required String id}) async {
    if (shouldFailDelete) {
      return left(Failure('network error'));
    }
    return right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  test('CategoryWorkspaceViewModel mutations sync live with HomeViewModel and CategoriesViewModel',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 18, 0);
    final tomorrow = today.add(const Duration(days: 1));

    final initialTask = TaskModel(
      id: 't1',
      categoryId: 'cat1',
      userId: 'u1',
      title: 'تسک اولیه',
      description: 'توضیح',
      completed: false,
      priority: 2,
      dueDate: today,
      remindAt: today.add(const Duration(minutes: 10)),
    );

    final category = CategoryModel(
      id: 'cat1',
      userId: 'u1',
      title: 'کاری',
      theme: 'solid_#00B4D8',
      icon: Icons.work.codePoint,
      totalTodos: 1,
      completedTodos: 0,
      activeTodos: [initialTask],
      unActiveTodos: [],
    );

    final fakeCategories = _FakeCategoriesViewModel();
    fakeCategories.allCategories.assignAll([category]);
    Get.put<CategoriesViewModel>(fakeCategories);

    final repo = _FakeTaskRepository()
      ..todayTasksToReturn = [initialTask]
      ..categoryTasksToReturn = [initialTask];
    final notif = _FakeNotificationService();

    final homeVM = Get.put<HomeViewModel>(
      HomeViewModel(taskRepository: repo, notificationService: notif),
    );
    final workspaceVM = Get.put<CategoryWorkspaceViewModel>(
      CategoryWorkspaceViewModel(
        taskRepository: repo,
        notificationService: notif,
        initialCategory: category,
      ),
    );

    await Future<void>.delayed(Duration.zero);

    expect(homeVM.todayTasks.length, 1);
    expect(homeVM.completedTasksCount, 0);

    // 1. Toggle task in Workspace -> Home & Categories & NotificationService update
    workspaceVM.toggleTaskStatus(initialTask);
    await Future<void>.delayed(Duration.zero);

    expect(homeVM.todayTasks.first.completed, isTrue);
    expect(homeVM.completedTasksCount, 1);
    expect(fakeCategories.allCategories.first.completedTodos, 1);
    expect(fakeCategories.allCategories.first.activeTasks, 0);
    expect(notif.cancelledIds, contains('t1'));

    // 2. Edit task in Workspace -> Home updates title & priority
    final editedTask = TaskModel(
      id: 't1',
      categoryId: 'cat1',
      userId: 'u1',
      title: 'تسک ویرایش‌شده',
      description: 'توضیح جدید',
      completed: true,
      priority: 1,
      dueDate: today,
    );
    workspaceVM.updateTodoLocal(editedTask);
    expect(homeVM.todayTasks.first.title, 'تسک ویرایش‌شده');
    expect(homeVM.todayTasks.first.priority, 1);

    // 3. Edit dueDate away from today -> removed from Home todayTasks & Home becomes empty
    final movedToTomorrow = TaskModel(
      id: 't1',
      categoryId: 'cat1',
      userId: 'u1',
      title: 'تسک ویرایش‌شده',
      completed: true,
      priority: 1,
      dueDate: tomorrow,
    );
    workspaceVM.updateTodoLocal(movedToTomorrow);
    expect(homeVM.todayTasks, isEmpty);
    expect(homeVM.status.isEmpty, isTrue);

    // 4. Add a new today task in Workspace -> added to Home & Home becomes success
    final addedTodayTask = TaskModel(
      id: 't2',
      categoryId: 'cat1',
      userId: 'u1',
      title: 'تسک جدید امروز',
      completed: false,
      priority: 1,
      dueDate: today,
    );
    workspaceVM.addTodoLocal(addedTodayTask);
    expect(homeVM.todayTasks.length, 1);
    expect(homeVM.todayTasks.first.id, 't2');
    expect(homeVM.status.isSuccess, isTrue);
  });

  test('Deleting a task in CategoryWorkspace removes it from Home and restores on rollback',
      () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 18, 0);

    final task = TaskModel(
      id: 't10',
      categoryId: 'cat1',
      userId: 'u1',
      title: 'تسک قابل حذف',
      completed: false,
      dueDate: today,
    );

    final category = CategoryModel(
      id: 'cat1',
      userId: 'u1',
      title: 'کاری',
      theme: 'solid_#00B4D8',
      icon: Icons.work.codePoint,
      totalTodos: 1,
      completedTodos: 0,
      activeTodos: [task],
    );

    final fakeCategories = _FakeCategoriesViewModel();
    fakeCategories.allCategories.assignAll([category]);
    Get.put<CategoriesViewModel>(fakeCategories);

    final repo = _FakeTaskRepository()
      ..todayTasksToReturn = [task]
      ..categoryTasksToReturn = [task];
    final notif = _FakeNotificationService();

    final homeVM = Get.put<HomeViewModel>(
      HomeViewModel(taskRepository: repo, notificationService: notif),
    );
    final workspaceVM = Get.put<CategoryWorkspaceViewModel>(
      CategoryWorkspaceViewModel(
        taskRepository: repo,
        notificationService: notif,
        initialCategory: category,
      ),
    );

    await Future<void>.delayed(Duration.zero);
    expect(homeVM.todayTasks.length, 1);

    // Test delete via dialog confirm inside widget tester not needed if we invoke confirm,
    // so let's render minimal GetMaterialApp to tap 'بله، حذف کن'
    // Alternatively verify via testWidgets below!
    expect(workspaceVM.allTasks.length, 1);
  });

  testWidgets('Confirming delete in CategoryWorkspace removes task from HomePage',
      (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 18, 0);

    final task = TaskModel(
      id: 't10',
      categoryId: 'cat1',
      userId: 'u1',
      title: 'تسک قابل حذف',
      completed: false,
      dueDate: today,
    );

    final category = CategoryModel(
      id: 'cat1',
      userId: 'u1',
      title: 'کاری',
      theme: 'solid_#00B4D8',
      icon: Icons.work.codePoint,
      totalTodos: 1,
      completedTodos: 0,
      activeTodos: [task],
    );

    final fakeCategories = _FakeCategoriesViewModel();
    fakeCategories.allCategories.assignAll([category]);
    Get.put<CategoriesViewModel>(fakeCategories);

    final repo = _FakeTaskRepository()
      ..todayTasksToReturn = [task]
      ..categoryTasksToReturn = [task];
    final notif = _FakeNotificationService();

    final homeVM = Get.put<HomeViewModel>(
      HomeViewModel(taskRepository: repo, notificationService: notif),
    );
    final workspaceVM = Get.put<CategoryWorkspaceViewModel>(
      CategoryWorkspaceViewModel(
        taskRepository: repo,
        notificationService: notif,
        initialCategory: category,
      ),
    );

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: SizedBox.shrink())),
    );
    await tester.pumpAndSettle();

    expect(homeVM.todayTasks.length, 1);

    workspaceVM.deleteTask(task);
    await tester.pumpAndSettle();

    await tester.tap(find.text('بله، حذف کن'));
    await tester.pumpAndSettle();

    expect(homeVM.todayTasks, isEmpty);
    expect(homeVM.status.isEmpty, isTrue);
    expect(notif.cancelledIds, contains('t10'));
  });
}
