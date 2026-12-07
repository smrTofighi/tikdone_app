import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/errors/network_error_helper.dart';
import 'package:tikdone_app/core/errors/server_exception.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/sync_operation_model.dart';
import 'package:tikdone_app/data/models/task_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/local_cache_service.dart';
import 'package:tikdone_app/data/services/offline_sync_service.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

class TaskRepository {
  late CategoryModel categoryModel;

  final AppwriteProvider _appwrite;
  final InternetConnectionChecker _connectionChecker;
  final StorageService _storageService;
  final LocalCacheService _localCache;
  final OfflineSyncService _syncService;

  TaskRepository({
    AppwriteProvider? appwriteProvider,
    InternetConnectionChecker? connectionChecker,
    StorageService? storageService,
    LocalCacheService? localCacheService,
    OfflineSyncService? syncService,
  })  : _appwrite = appwriteProvider ?? locator<AppwriteProvider>(),
        _connectionChecker =
            connectionChecker ?? locator<InternetConnectionChecker>(),
        _storageService = storageService ?? locator<StorageService>(),
        _localCache = localCacheService ?? locator<LocalCacheService>(),
        _syncService = syncService ?? locator<OfflineSyncService>();

  Document _buildLocalDocument(String id, Map<String, dynamic> data) {
    final nowIso = DateTime.now().toIso8601String();
    return Document.fromMap({
      '\$id': id,
      '\$collectionId': AppwriteConfig.taskCollectionId,
      '\$databaseId': AppwriteConfig.databaseId,
      '\$createdAt': nowIso,
      '\$updatedAt': nowIso,
      'data': data,
    });
  }

  Future<void> _queueOperation({
    required SyncOperationType type,
    required String entityId,
    required Map<String, dynamic> payload,
  }) async {
    await _syncService.enqueue(
      SyncOperationModel(
        opId: ID.unique(),
        type: type,
        entityId: entityId,
        payload: payload,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  List<TaskModel> _filterTodayTasksFromCache() {
    final now = DateTime.now();
    final todayTasks = _localCache.getCachedTasks().where((task) {
      final d = task.dueDate;
      return d != null &&
          d.year == now.year &&
          d.month == now.month &&
          d.day == now.day;
    }).toList();
    todayTasks.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    return todayTasks;
  }

  List<TaskModel> _filterCategoryTasksFromCache(String categoryId) {
    return _localCache
        .getCachedTasks()
        .where((task) => task.categoryId == categoryId)
        .toList();
  }

  Future<Either<Failure, Document>> createTask({
    required String title,
    required String description,
    required String categoryId,
    required int priority,
    DateTime? dueDate,
    DateTime? remindAt,
  }) async {
    final String documentId = ID.unique();
    final String userId =
        (_storageService.getValue(StorageKey.userId) as String?) ?? '';

    final Map<String, dynamic> data = {
      "userId": userId,
      "categoryId": categoryId,
      "id": documentId,
      "title": title,
      "description": description,
      "completed": false,
      "priority": priority,
      "dueDate": dueDate?.toIso8601String(),
      "remindAt": remindAt?.toIso8601String(),
    };

    final newTask = TaskModel.fromJson(data);
    await _localCache.upsertTask(newTask);

    try {
      if (await _connectionChecker.hasConnection) {
        Document document = await _appwrite.databases!.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: documentId,
          data: data,
        );
        return right(document);
      } else {
        await _queueOperation(
          type: SyncOperationType.createTask,
          entityId: documentId,
          payload: data,
        );
        return right(_buildLocalDocument(documentId, data));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.createTask,
          entityId: documentId,
          payload: data,
        );
        return right(_buildLocalDocument(documentId, data));
      }
      await _localCache.removeTask(documentId);
      return left(Failure(e.message ?? 'خطا در ایجاد تسک'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.createTask,
          entityId: documentId,
          payload: data,
        );
        return right(_buildLocalDocument(documentId, data));
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  // ==========================================
  // متد واکشی تسک‌های فقط امروز (برای صفحه خانه)
  // ==========================================
  Future<Either<Failure, List<TaskModel>>> getTodayTasks() async {
    try {
      if (await _connectionChecker.hasConnection) {
        await _syncService.syncPendingOperations(refreshUI: false);

        final now = DateTime.now();
        final startOfDay = DateTime(now.year, now.month, now.day, 0, 0, 0);
        final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
        final userId = _storageService.getValue(StorageKey.userId);

        final response = await _appwrite.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          queries: [
            Query.equal('userId', userId),
            Query.greaterThanEqual('dueDate', startOfDay.toIso8601String()),
            Query.lessThanEqual('dueDate', endOfDay.toIso8601String()),
            Query.orderAsc('dueDate'),
          ],
        );

        final List<TaskModel> tasks = response.documents
            .map((doc) => TaskModel.fromJson(doc.data))
            .toList();

        await _localCache.mergeTodayTasks(
          tasks,
          now: now,
          protectedTaskIds: _localCache.getPendingTaskIds(),
        );

        return right(_filterTodayTasksFromCache());
      } else {
        if (_localCache.hasAnyCachedData()) {
          return right(_filterTodayTasksFromCache());
        }
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e) && _localCache.hasAnyCachedData()) {
        return right(_filterTodayTasksFromCache());
      }
      return left(Failure(e.message ?? 'خطای سرور'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e) && _localCache.hasAnyCachedData()) {
        return right(_filterTodayTasksFromCache());
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, Document>> updateCompleted({
    required String id,
    required bool completed,
  }) async {
    final previousTasks = _localCache.getCachedTasks();
    await _localCache.updateTaskCompletedInCache(id, completed);

    final cachedTasks = _localCache.getCachedTasks();
    final updatedMatches = cachedTasks.where((t) => t.id == id).toList();
    final TaskModel? updatedTask =
        updatedMatches.isNotEmpty ? updatedMatches.first : null;
    final Map<String, dynamic> docData = updatedTask != null
        ? updatedTask.toJson()
        : {'id': id, 'completed': completed};

    try {
      if (await _connectionChecker.hasConnection) {
        final document = await _appwrite.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: id,
          data: {'completed': completed},
        );
        return right(document);
      } else {
        await _queueOperation(
          type: SyncOperationType.updateTaskCompleted,
          entityId: id,
          payload: {'completed': completed},
        );
        return right(_buildLocalDocument(id, docData));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateTaskCompleted,
          entityId: id,
          payload: {'completed': completed},
        );
        return right(_buildLocalDocument(id, docData));
      }
      await _localCache.saveAllTasks(previousTasks);
      return left(Failure(e.message ?? 'خطا در تغییر وضعیت تسک'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateTaskCompleted,
          entityId: id,
          payload: {'completed': completed},
        );
        return right(_buildLocalDocument(id, docData));
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, List<TaskModel>>> getTasksByCategory(
      String categoryId) async {
    try {
      if (await _connectionChecker.hasConnection) {
        await _syncService.syncPendingOperations(refreshUI: false);

        final response = await _appwrite.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          queries: [
            Query.equal('categoryId', categoryId),
            Query.equal('userId', _storageService.getValue(StorageKey.userId)),
            Query.limit(500),
            Query.orderDesc('\$createdAt'),
          ],
        );

        final List<TaskModel> tasks = response.documents
            .map((doc) => TaskModel.fromJson(doc.data))
            .toList();

        await _localCache.mergeCategoryTasks(
          categoryId,
          tasks,
          protectedTaskIds: _localCache.getPendingTaskIds(),
        );

        return right(_filterCategoryTasksFromCache(categoryId));
      } else {
        if (_localCache.hasAnyCachedData()) {
          return right(_filterCategoryTasksFromCache(categoryId));
        }
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e) && _localCache.hasAnyCachedData()) {
        return right(_filterCategoryTasksFromCache(categoryId));
      }
      return left(Failure(e.message ?? 'خطای سرور'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e) && _localCache.hasAnyCachedData()) {
        return right(_filterCategoryTasksFromCache(categoryId));
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  // ==========================================
  // متد ویرایش تسک (بدون تغییر وضعیت completed)
  // ==========================================
  Future<Either<Failure, Document>> updateTask({
    required String id,
    required String title,
    required String description,
    required int priority,
    DateTime? dueDate,
    DateTime? remindAt,
  }) async {
    final previousTasks = _localCache.getCachedTasks();
    await _localCache.updateTaskFieldsInCache(
      id: id,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
      remindAt: remindAt,
    );

    final cachedTasks = _localCache.getCachedTasks();
    final updatedMatches = cachedTasks.where((t) => t.id == id).toList();
    final TaskModel? updatedTask =
        updatedMatches.isNotEmpty ? updatedMatches.first : null;
    final Map<String, dynamic> payload = {
      "title": title,
      "description": description,
      "priority": priority,
      "dueDate": dueDate?.toIso8601String(),
      "remindAt": remindAt?.toIso8601String(),
    };
    final Map<String, dynamic> docData =
        updatedTask != null ? updatedTask.toJson() : {"id": id, ...payload};

    try {
      if (await _connectionChecker.hasConnection) {
        final document = await _appwrite.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: id,
          data: payload,
        );
        return right(document);
      } else {
        await _queueOperation(
          type: SyncOperationType.updateTask,
          entityId: id,
          payload: payload,
        );
        return right(_buildLocalDocument(id, docData));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateTask,
          entityId: id,
          payload: payload,
        );
        return right(_buildLocalDocument(id, docData));
      }
      await _localCache.saveAllTasks(previousTasks);
      return left(Failure(e.message ?? 'خطا در ویرایش تسک'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateTask,
          entityId: id,
          payload: payload,
        );
        return right(_buildLocalDocument(id, docData));
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  // ==========================================
  // متد حذف تک تسک (برای دکمه سطل زباله در TaskItem)
  // ==========================================
  Future<Either<Failure, void>> deleteTask({required String id}) async {
    final previousTasks = _localCache.getCachedTasks();
    await _localCache.removeTask(id);

    try {
      if (await _connectionChecker.hasConnection) {
        await _appwrite.databases!.deleteDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          documentId: id,
        );
        return right(null);
      } else {
        await _queueOperation(
          type: SyncOperationType.deleteTask,
          entityId: id,
          payload: const {},
        );
        return right(null);
      }
    } on AppwriteException catch (e) {
      if (e.code == 404) {
        return right(null);
      }
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.deleteTask,
          entityId: id,
          payload: const {},
        );
        return right(null);
      }
      await _localCache.saveAllTasks(previousTasks);
      return left(Failure(e.message ?? 'خطا در حذف تسک'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.deleteTask,
          entityId: id,
          payload: const {},
        );
        return right(null);
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, List<TaskModel>>> getAllUserTasks() async {
    try {
      if (await _connectionChecker.hasConnection) {
        await _syncService.syncPendingOperations(refreshUI: false);

        final response = await _appwrite.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          queries: [
            Query.equal(
                'userId',
                _storageService.box.read(StorageKey.userId) ??
                    _storageService.getValue(StorageKey.userId)),
            Query.limit(500),
            Query.orderDesc('\$createdAt')
          ],
        );

        final List<TaskModel> tasks = response.documents
            .map((doc) => TaskModel.fromJson(doc.data))
            .toList();

        await _localCache.saveTasksFromServer(tasks);
        return right(_localCache.getCachedTasks());
      } else {
        if (_localCache.hasAnyCachedData()) {
          return right(_localCache.getCachedTasks());
        }
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e) && _localCache.hasAnyCachedData()) {
        return right(_localCache.getCachedTasks());
      }
      return left(Failure(e.message ?? 'خطای سرور'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e) && _localCache.hasAnyCachedData()) {
        return right(_localCache.getCachedTasks());
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }
}
