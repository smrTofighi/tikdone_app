import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/themes/light_theme.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/services/notification_service.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/category/view-model/categories_view_model.dart';
import 'package:tikdone_app/features/home/view_model/home_view_model.dart';
import 'package:tikdone_app/features/home/views/home_page.dart';
import 'package:tikdone_app/features/task/repository/task_repository.dart';

class _FakeAuthViewModel extends GetxController implements AuthViewModel {
  @override
  final Rxn<UserModel> currentUser = Rxn<UserModel>(
    UserModel(name: 'محمد کریمی', email: 'm@example.com'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoriesViewModel extends GetxController
    with StateMixin<List<CategoryModel>>
    implements CategoriesViewModel {
  @override
  final RxList<CategoryModel> allCategories = <CategoryModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    allCategories.assignAll([
      CategoryModel(
        id: 'cat_work',
        userId: 'u1',
        title: 'کاری',
        theme: 'solid_#00B4D8',
        icon: Icons.work_outline.codePoint,
        totalTodos: 1,
        completedTodos: 0,
      ),
      CategoryModel(
        id: 'cat_study',
        userId: 'u1',
        title: 'مطالعه',
        theme: 'solid_#8B5CF6',
        icon: Icons.book_outlined.codePoint,
        totalTodos: 0,
        completedTodos: 0,
      ),
    ]);
    change(allCategories, status: RxStatus.success());
  }

  @override
  RxInt get totalActiveTasksCount =>
      allCategories.fold(0, (sum, c) => sum + c.activeTasks).obs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationService implements NotificationService {
  String? scheduledTaskId;
  String? scheduledTitle;
  DateTime? scheduledTime;
  String? cancelledTaskId;

  @override
  Future<void> init() async {}

  @override
  Future<void> scheduleTaskNotification({
    required String taskId,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    scheduledTaskId = taskId;
    scheduledTitle = title;
    this.scheduledTime = scheduledTime;
  }

  @override
  Future<void> cancelTaskNotification(String taskId) async {
    cancelledTaskId = taskId;
  }

  @override
  Future<void> cancelAllNotifications() async {}
}

class _FakeTaskRepository implements TaskRepository {
  String? createdTitle;
  String? createdDescription;
  String? createdCategoryId;
  DateTime? createdDueDate;
  DateTime? createdRemindAt;
  int? createdPriority;

  @override
  Future<Either<Failure, List<TaskModel>>> getTodayTasks() async {
    return right([]);
  }

  @override
  Future<Either<Failure, appwrite_models.Document>> createTask({
    required String title,
    required String description,
    required String categoryId,
    required int priority,
    DateTime? dueDate,
    DateTime? remindAt,
  }) async {
    createdTitle = title;
    createdDescription = description;
    createdCategoryId = categoryId;
    createdPriority = priority;
    createdDueDate = dueDate;
    createdRemindAt = remindAt;

    return right(
      appwrite_models.Document(
        $id: 'task_123',
        $sequence: '1',
        $collectionId: 'tasks',
        $databaseId: 'db',
        $createdAt: DateTime.now().toIso8601String(),
        $updatedAt: DateTime.now().toIso8601String(),
        $permissions: [],
        data: {
          'id': 'task_123',
          'userId': 'u1',
          'categoryId': categoryId,
          'title': title,
          'description': description,
          'completed': false,
          'priority': priority,
          'dueDate': dueDate?.toIso8601String(),
          'remindAt': remindAt?.toIso8601String(),
        },
      ),
    );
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

  testWidgets(
      'HomeEmptyState opens quick-add bottom sheet, creates task for today with alarm, and updates Home & Categories',
      (tester) async {
    final fakeAuth = _FakeAuthViewModel();
    final fakeCategories = _FakeCategoriesViewModel();
    final fakeTaskRepo = _FakeTaskRepository();
    final fakeNotif = _FakeNotificationService();

    Get.put<AuthViewModel>(fakeAuth);
    Get.put<CategoriesViewModel>(fakeCategories);
    final homeVM = Get.put<HomeViewModel>(
      HomeViewModel(
        taskRepository: fakeTaskRepo,
        notificationService: fakeNotif,
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        theme: lightTheme(),
        home: const HomePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Empty state is shown initially
    expect(find.text('هیچ تسکی برای امروز نداری!'), findsOneWidget);
    expect(find.text('ایجاد تسک جدید'), findsOneWidget);

    // Open quick-add bottom sheet without CategoryWorkspaceViewModel
    await tester.ensureVisible(find.text('ایجاد تسک جدید'));
    await tester.tap(find.text('ایجاد تسک جدید'));
    await tester.pumpAndSettle();

    expect(find.text('افزودن تسک جدید برای امروز'), findsOneWidget);
    expect(find.text('کاری'), findsWidgets);
    expect(find.text('مطالعه'), findsWidgets);

    // Enter title & description
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'مرور درس فلاتر');
    await tester.enterText(textFields.at(1), 'فصل مدیریت وضعیت');

    // Select 'مطالعه' category inside the sheet
    await tester.tap(find.text('مطالعه').last);
    await tester.pumpAndSettle();

    // Enable alarm switch
    final alarmSwitch = find.byType(Switch);
    await tester.ensureVisible(alarmSwitch);
    await tester.tap(alarmSwitch);
    await tester.pumpAndSettle();

    // Select 'فوری' priority
    await tester.ensureVisible(find.text('فوری'));
    await tester.tap(find.text('فوری'));
    await tester.pump();

    // Submit task
    await tester.ensureVisible(find.text('ثبت و ذخیره تسک'));
    await tester.tap(find.text('ثبت و ذخیره تسک'));
    await tester.pumpAndSettle();

    // Bottom sheet must close cleanly
    expect(find.text('افزودن تسک جدید برای امروز'), findsNothing);

    // Repository & Notification assertions
    expect(fakeTaskRepo.createdTitle, 'مرور درس فلاتر');
    expect(fakeTaskRepo.createdDescription, 'فصل مدیریت وضعیت');
    expect(fakeTaskRepo.createdCategoryId, 'cat_study');
    expect(fakeTaskRepo.createdPriority, 1);
    expect(fakeTaskRepo.createdDueDate, isNotNull);
    expect(fakeTaskRepo.createdRemindAt, isNotNull);
    expect(fakeNotif.scheduledTaskId, 'task_123');
    expect(fakeNotif.scheduledTitle, 'مرور درس فلاتر');

    // HomeViewModel updated from empty to active task
    expect(homeVM.todayTasks.length, 1);
    expect(homeVM.totalTasksCount, 1);
    expect(find.text('مرور درس فلاتر'), findsOneWidget);
    expect(find.text('هیچ تسکی برای امروز نداری!'), findsNothing);

    // CategoriesViewModel updated for 'مطالعه'
    final studyCat = fakeCategories.allCategories
        .firstWhere((c) => c.id == 'cat_study');
    expect(studyCat.totalTodos, 1);
    expect(studyCat.activeTasks, 1);
    expect(fakeCategories.totalActiveTasksCount.value, 2);
  });

  testWidgets(
      'HomeQuickAddTaskSheet stays free of overflow with keyboard open and closes on submit',
      (tester) async {
    addTearDown(tester.view.resetViewInsets);
    final fakeAuth = _FakeAuthViewModel();
    final fakeCategories = _FakeCategoriesViewModel();
    final fakeTaskRepo = _FakeTaskRepository();
    final fakeNotif = _FakeNotificationService();

    Get.put<AuthViewModel>(fakeAuth);
    Get.put<CategoriesViewModel>(fakeCategories);
    Get.put<HomeViewModel>(
      HomeViewModel(
        taskRepository: fakeTaskRepo,
        notificationService: fakeNotif,
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        theme: lightTheme(),
        home: const HomePage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('ایجاد تسک جدید'));
    await tester.tap(find.text('ایجاد تسک جدید'));
    await tester.pumpAndSettle();

    // Simulate open keyboard (300+ px height)
    tester.view.viewInsets = FakeViewPadding(
      bottom: 320 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();

    expect(find.text('افزودن تسک جدید برای امروز'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'تسک با کیبورد باز');
    await tester.ensureVisible(find.text('ثبت و ذخیره تسک'));
    await tester.tap(find.text('ثبت و ذخیره تسک'));
    await tester.pumpAndSettle();

    expect(find.text('افزودن تسک جدید برای امروز'), findsNothing);
    expect(fakeTaskRepo.createdTitle, 'تسک با کیبورد باز');
  });
}
