import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/sync_operation_model.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

/// Manages local caching of user, categories, tasks, and offline sync queue in GetStorage.
class LocalCacheService {
  final StorageService _storageService;

  LocalCacheService({StorageService? storageService})
      : _storageService = storageService ?? locator<StorageService>();

  // ==========================================
  // بررسی وجود کش روی دستگاه
  // ==========================================

  bool hasCachedUser() => _storageService.hasKey(StorageKey.cachedUser);

  bool hasCachedCategories() =>
      _storageService.hasKey(StorageKey.cachedCategories);

  bool hasCachedTasks() => _storageService.hasKey(StorageKey.cachedTasks);

  bool hasAnyCachedData() =>
      hasCachedUser() || hasCachedCategories() || hasCachedTasks();

  // ==========================================
  // کش اطلاعات کاربر
  // ==========================================

  Future<void> saveUser(UserModel user) async {
    await _storageService.writeValue(StorageKey.cachedUser, user.toMap());
  }

  UserModel? getCachedUser() {
    final raw = _storageService.getValue(StorageKey.cachedUser);
    if (raw is Map) {
      return UserModel.fromMap(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  // ==========================================
  // کش دسته‌بندی‌ها
  // ==========================================

  Future<void> saveCategories(List<CategoryModel> categories) async {
    final data = categories.map((c) => c.toJson()).toList();
    await _storageService.writeValue(StorageKey.cachedCategories, data);
  }

  /// Saves categories fetched from server while preserving any pending offline mutations.
  Future<void> saveCategoriesFromServer(
      List<CategoryModel> serverCategories) async {
    final ops = getPendingOperations();
    if (ops.isEmpty) {
      await saveCategories(serverCategories);
      return;
    }

    final deletedIds = ops
        .where((e) => e.type == SyncOperationType.deleteCategory)
        .map((e) => e.entityId)
        .toSet();
    final protectedIds = ops
        .where((e) =>
            e.type == SyncOperationType.createCategory ||
            e.type == SyncOperationType.updateCategory ||
            e.type == SyncOperationType.updateCategoryPin)
        .map((e) => e.entityId)
        .toSet();

    final localCategories = getCachedCategories();
    final localById = {for (final c in localCategories) c.id: c};

    final merged = <CategoryModel>[];
    final addedIds = <String>{};

    // دسته‌های ساخته‌شده آفلاین را نگه می‌داریم
    for (final op in ops) {
      if (op.type == SyncOperationType.createCategory) {
        final local = localById[op.entityId];
        if (local != null && !deletedIds.contains(local.id)) {
          merged.add(local);
          addedIds.add(local.id);
        }
      }
    }

    for (final serverCat in serverCategories) {
      if (deletedIds.contains(serverCat.id) || addedIds.contains(serverCat.id)) {
        continue;
      }
      if (protectedIds.contains(serverCat.id) &&
          localById.containsKey(serverCat.id)) {
        merged.add(localById[serverCat.id]!);
      } else {
        merged.add(serverCat);
      }
      addedIds.add(serverCat.id);
    }

    await saveCategories(merged);
  }

  List<CategoryModel> getCachedCategories() {
    final raw = _storageService.getValue(StorageKey.cachedCategories);
    if (raw is! List) return [];

    final categories = raw
        .whereType<Map>()
        .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    // همگام‌سازی شمارنده‌های دسته‌بندی با تسک‌های کش‌شده (در صورت وجود)
    if (hasCachedTasks()) {
      final tasks = getCachedTasks();
      for (final category in categories) {
        final catTasks =
            tasks.where((t) => t.categoryId == category.id).toList();
        category.totalTodos = catTasks.length;
        category.completedTodos = catTasks.where((t) => t.completed).length;
      }
    }

    return categories;
  }

  Future<void> upsertCategory(CategoryModel category) async {
    final categories = getCachedCategories();
    final index = categories.indexWhere((c) => c.id == category.id);
    if (index != -1) {
      final existing = categories[index];
      category.totalTodos = existing.totalTodos;
      category.completedTodos = existing.completedTodos;
      categories[index] = category;
    } else {
      categories.insert(0, category);
    }
    await saveCategories(categories);
  }

  Future<void> updateCategoryPinInCache(
      String categoryId, bool pinToTop) async {
    final categories = getCachedCategories();
    final index = categories.indexWhere((c) => c.id == categoryId);
    if (index != -1) {
      categories[index].pinToTop = pinToTop;
      await saveCategories(categories);
    }
  }

  Future<void> removeCategory(String categoryId) async {
    final categories = getCachedCategories();
    categories.removeWhere((c) => c.id == categoryId);
    await saveCategories(categories);

    if (hasCachedTasks()) {
      final tasks = getCachedTasks();
      tasks.removeWhere((t) => t.categoryId == categoryId);
      await saveAllTasks(tasks);
    }
  }

  // ==========================================
  // کش تسک‌ها
  // ==========================================

  Future<void> saveAllTasks(List<TaskModel> tasks) async {
    final data = tasks.map((t) => t.toJson()).toList();
    await _storageService.writeValue(StorageKey.cachedTasks, data);
  }

  /// Saves tasks fetched from server while preserving any pending offline mutations.
  Future<void> saveTasksFromServer(List<TaskModel> serverTasks) async {
    final ops = getPendingOperations();
    if (ops.isEmpty) {
      await saveAllTasks(serverTasks);
      return;
    }

    final deletedTaskIds = ops
        .where((e) => e.type == SyncOperationType.deleteTask)
        .map((e) => e.entityId)
        .toSet();
    final deletedCatIds = ops
        .where((e) => e.type == SyncOperationType.deleteCategory)
        .map((e) => e.entityId)
        .toSet();
    final protectedTaskIds = getPendingTaskIds();

    final localTasks = getCachedTasks();
    final localById = {for (final t in localTasks) t.id: t};

    final merged = <TaskModel>[];
    final addedIds = <String>{};

    for (final op in ops) {
      if (op.type == SyncOperationType.createTask) {
        final local = localById[op.entityId];
        if (local != null &&
            !deletedTaskIds.contains(local.id) &&
            !deletedCatIds.contains(local.categoryId)) {
          merged.add(local);
          addedIds.add(local.id);
        }
      }
    }

    for (final serverTask in serverTasks) {
      if (deletedTaskIds.contains(serverTask.id) ||
          deletedCatIds.contains(serverTask.categoryId) ||
          addedIds.contains(serverTask.id)) {
        continue;
      }
      if (protectedTaskIds.contains(serverTask.id) &&
          localById.containsKey(serverTask.id)) {
        merged.add(localById[serverTask.id]!);
      } else {
        merged.add(serverTask);
      }
      addedIds.add(serverTask.id);
    }

    await saveAllTasks(merged);
  }

  List<TaskModel> getCachedTasks() {
    final raw = _storageService.getValue(StorageKey.cachedTasks);
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => TaskModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> upsertTask(TaskModel task) async {
    final tasks = getCachedTasks();
    final index = tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      tasks[index] = task;
    } else {
      tasks.insert(0, task);
    }
    await saveAllTasks(tasks);
  }

  Future<void> updateTaskCompletedInCache(
      String taskId, bool completed) async {
    final tasks = getCachedTasks();
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index != -1) {
      tasks[index].completed = completed;
      await saveAllTasks(tasks);
    }
  }

  Future<void> updateTaskFieldsInCache({
    required String id,
    required String title,
    required String description,
    required int priority,
    DateTime? dueDate,
    DateTime? remindAt,
  }) async {
    final tasks = getCachedTasks();
    final index = tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      final current = tasks[index];
      tasks[index] = TaskModel(
        id: current.id,
        categoryId: current.categoryId,
        userId: current.userId,
        title: title,
        description: description,
        completed: current.completed,
        priority: priority,
        dueDate: dueDate,
        remindAt: remindAt,
      );
      await saveAllTasks(tasks);
    }
  }

  Future<void> removeTask(String taskId) async {
    final tasks = getCachedTasks();
    tasks.removeWhere((t) => t.id == taskId);
    await saveAllTasks(tasks);
  }

  Future<void> mergeTodayTasks(
    List<TaskModel> serverTodayTasks, {
    DateTime? now,
    Set<String> protectedTaskIds = const {},
  }) async {
    final currentNow = now ?? DateTime.now();
    bool isToday(DateTime? d) =>
        d != null &&
        d.year == currentNow.year &&
        d.month == currentNow.month &&
        d.day == currentNow.day;

    final existing = getCachedTasks();
    final serverIds = serverTodayTasks.map((t) => t.id).toSet();

    // حفظ تسک‌های روزهای دیگر و تسک‌های در انتظار همگام‌سازی
    final kept = existing.where((t) {
      if (protectedTaskIds.contains(t.id) && !serverIds.contains(t.id)) {
        return true;
      }
      if (isToday(t.dueDate)) {
        return false;
      }
      return !serverIds.contains(t.id);
    }).toList();

    final protectedToday = existing
        .where((t) =>
            protectedTaskIds.contains(t.id) &&
            serverIds.contains(t.id))
        .toList();
    final protectedTodayIds = protectedToday.map((t) => t.id).toSet();

    final merged = <TaskModel>[
      ...protectedToday,
      ...serverTodayTasks.where((t) => !protectedTodayIds.contains(t.id)),
      ...kept,
    ];
    await saveAllTasks(merged);
  }

  Future<void> mergeCategoryTasks(
    String categoryId,
    List<TaskModel> serverCategoryTasks, {
    Set<String> protectedTaskIds = const {},
  }) async {
    final existing = getCachedTasks();
    final serverIds = serverCategoryTasks.map((t) => t.id).toSet();

    final otherCategoryTasks = existing.where((t) {
      if (t.categoryId != categoryId) return true;
      if (protectedTaskIds.contains(t.id) && !serverIds.contains(t.id)) {
        return true;
      }
      return false;
    }).toList();

    final protectedInCategory = existing
        .where((t) =>
            t.categoryId == categoryId &&
            protectedTaskIds.contains(t.id) &&
            serverIds.contains(t.id))
        .toList();
    final protectedIds = protectedInCategory.map((t) => t.id).toSet();

    final merged = <TaskModel>[
      ...protectedInCategory,
      ...serverCategoryTasks.where((t) => !protectedIds.contains(t.id)),
      ...otherCategoryTasks,
    ];
    await saveAllTasks(merged);
  }

  // ==========================================
  // صف عملیات آفلاین (Pending Sync Queue)
  // ==========================================

  List<SyncOperationModel> getPendingOperations() {
    final raw = _storageService.getValue(StorageKey.pendingSyncQueue);
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => SyncOperationModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> savePendingOperations(List<SyncOperationModel> ops) async {
    final data = ops.map((op) => op.toJson()).toList();
    await _storageService.writeValue(StorageKey.pendingSyncQueue, data);
  }

  Future<void> enqueueOperation(SyncOperationModel op) async {
    final ops = getPendingOperations();

    switch (op.type) {
      case SyncOperationType.createCategory:
      case SyncOperationType.createTask:
        ops.add(op);
        break;

      case SyncOperationType.updateCategory:
        final createIdx = ops.indexWhere((e) =>
            e.type == SyncOperationType.createCategory &&
            e.entityId == op.entityId);
        if (createIdx != -1) {
          final mergedPayload = Map<String, dynamic>.from(ops[createIdx].payload)
            ..addAll(op.payload);
          ops[createIdx] = ops[createIdx].copyWith(payload: mergedPayload);
        } else {
          final updateIdx = ops.indexWhere((e) =>
              e.type == SyncOperationType.updateCategory &&
              e.entityId == op.entityId);
          if (updateIdx != -1) {
            ops[updateIdx] = op;
          } else {
            ops.add(op);
          }
        }
        break;

      case SyncOperationType.updateCategoryPin:
        final createIdx = ops.indexWhere((e) =>
            e.type == SyncOperationType.createCategory &&
            e.entityId == op.entityId);
        if (createIdx != -1) {
          final mergedPayload = Map<String, dynamic>.from(ops[createIdx].payload)
            ..['pinToTop'] = op.payload['pinToTop'];
          ops[createIdx] = ops[createIdx].copyWith(payload: mergedPayload);
        } else {
          final updateIdx = ops.indexWhere((e) =>
              e.type == SyncOperationType.updateCategory &&
              e.entityId == op.entityId);
          if (updateIdx != -1) {
            final mergedPayload =
                Map<String, dynamic>.from(ops[updateIdx].payload)
                  ..['pinToTop'] = op.payload['pinToTop'];
            ops[updateIdx] = ops[updateIdx].copyWith(payload: mergedPayload);
          } else {
            ops.removeWhere((e) =>
                e.type == SyncOperationType.updateCategoryPin &&
                e.entityId == op.entityId);
            ops.add(op);
          }
        }
        break;

      case SyncOperationType.deleteCategory:
        final wasCreatedOffline = ops.any((e) =>
            e.type == SyncOperationType.createCategory &&
            e.entityId == op.entityId);
        ops.removeWhere((e) =>
            (e.type == SyncOperationType.createCategory ||
                e.type == SyncOperationType.updateCategory ||
                e.type == SyncOperationType.updateCategoryPin) &&
            e.entityId == op.entityId);
        // حذف عملیات تسک‌های متعلق به این دسته‌بندی که هنوز سینک نشده‌اند
        ops.removeWhere((e) =>
            e.type == SyncOperationType.createTask &&
            e.payload['categoryId'] == op.entityId);
        if (!wasCreatedOffline) {
          ops.removeWhere((e) =>
              e.type == SyncOperationType.deleteCategory &&
              e.entityId == op.entityId);
          ops.add(op);
        }
        break;

      case SyncOperationType.updateTask:
        final createIdx = ops.indexWhere((e) =>
            e.type == SyncOperationType.createTask &&
            e.entityId == op.entityId);
        if (createIdx != -1) {
          final mergedPayload = Map<String, dynamic>.from(ops[createIdx].payload)
            ..addAll(op.payload);
          ops[createIdx] = ops[createIdx].copyWith(payload: mergedPayload);
        } else {
          final updateIdx = ops.indexWhere((e) =>
              e.type == SyncOperationType.updateTask &&
              e.entityId == op.entityId);
          if (updateIdx != -1) {
            ops[updateIdx] = op;
          } else {
            ops.add(op);
          }
        }
        break;

      case SyncOperationType.updateTaskCompleted:
        final createIdx = ops.indexWhere((e) =>
            e.type == SyncOperationType.createTask &&
            e.entityId == op.entityId);
        if (createIdx != -1) {
          final mergedPayload = Map<String, dynamic>.from(ops[createIdx].payload)
            ..['completed'] = op.payload['completed'];
          ops[createIdx] = ops[createIdx].copyWith(payload: mergedPayload);
        } else {
          ops.removeWhere((e) =>
              e.type == SyncOperationType.updateTaskCompleted &&
              e.entityId == op.entityId);
          ops.add(op);
        }
        break;

      case SyncOperationType.deleteTask:
        final wasCreatedOffline = ops.any((e) =>
            e.type == SyncOperationType.createTask &&
            e.entityId == op.entityId);
        ops.removeWhere((e) =>
            (e.type == SyncOperationType.createTask ||
                e.type == SyncOperationType.updateTask ||
                e.type == SyncOperationType.updateTaskCompleted) &&
            e.entityId == op.entityId);
        if (!wasCreatedOffline) {
          ops.removeWhere((e) =>
              e.type == SyncOperationType.deleteTask &&
              e.entityId == op.entityId);
          ops.add(op);
        }
        break;

      case SyncOperationType.updateProfile:
        ops.removeWhere((e) => e.type == SyncOperationType.updateProfile);
        ops.add(op);
        break;
    }

    await savePendingOperations(ops);
  }

  Future<void> removePendingOperationById(String opId) async {
    final ops = getPendingOperations();
    ops.removeWhere((op) => op.opId == opId);
    await savePendingOperations(ops);
  }

  Set<String> getPendingTaskIds() {
    return getPendingOperations()
        .where((e) =>
            e.type == SyncOperationType.createTask ||
            e.type == SyncOperationType.updateTask ||
            e.type == SyncOperationType.updateTaskCompleted ||
            e.type == SyncOperationType.deleteTask)
        .map((e) => e.entityId)
        .toSet();
  }

  Future<void> clearAllCache() async {
    await _storageService.removeValue(StorageKey.cachedUser);
    await _storageService.removeValue(StorageKey.cachedCategories);
    await _storageService.removeValue(StorageKey.cachedTasks);
    await _storageService.removeValue(StorageKey.pendingSyncQueue);
  }
}
