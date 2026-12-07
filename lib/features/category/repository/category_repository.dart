import 'dart:developer';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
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

class CategoryRepository {
  final AppwriteProvider _appwriteProvider;
  final InternetConnectionChecker _connectionChecker;
  final LocalCacheService _localCache;
  final OfflineSyncService _syncService;

  CategoryRepository({
    AppwriteProvider? appwriteProvider,
    InternetConnectionChecker? connectionChecker,
    LocalCacheService? localCacheService,
    OfflineSyncService? syncService,
  })  : _appwriteProvider = appwriteProvider ?? locator<AppwriteProvider>(),
        _connectionChecker =
            connectionChecker ?? locator<InternetConnectionChecker>(),
        _localCache = localCacheService ?? locator<LocalCacheService>(),
        _syncService = syncService ?? locator<OfflineSyncService>();

  List<CategoryModel> categoryList = [];
  String errorMessage = '';

  Document _buildLocalDocument(String id, Map<String, dynamic> data) {
    final nowIso = DateTime.now().toIso8601String();
    return Document.fromMap({
      '\$id': id,
      '\$collectionId': AppwriteConfig.categoryCollectionId,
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

  Future<Either<Failure, void>> deleteCategory({
    required String categoryId,
    int? index,
  }) async {
    final bool wasCached = _localCache.hasCachedCategories();
    final List<CategoryModel> previousCategories =
        _localCache.getCachedCategories();
    final List<TaskModel> previousTasks = _localCache.getCachedTasks();

    // حذف از کش و لیست محلی
    if (index != null && index >= 0 && index < categoryList.length) {
      categoryList.removeAt(index);
    } else {
      categoryList.removeWhere((c) => c.id == categoryId);
    }
    await _localCache.removeCategory(categoryId);

    try {
      if (await _connectionChecker.hasConnection) {
        try {
          await _appwriteProvider.databases!.deleteDocument(
            databaseId: AppwriteConfig.databaseId,
            collectionId: AppwriteConfig.categoryCollectionId,
            documentId: categoryId,
          );
        } on AppwriteException catch (e) {
          if (e.code != 404) rethrow;
        }
        final todosResponse = await _appwriteProvider.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          queries: [
            Query.equal('categoryId', categoryId),
            Query.limit(500),
          ],
        );
        for (var todo in todosResponse.documents) {
          try {
            await _appwriteProvider.databases!.deleteDocument(
              databaseId: AppwriteConfig.databaseId,
              collectionId: AppwriteConfig.taskCollectionId,
              documentId: todo.$id,
            );
          } on AppwriteException catch (e) {
            if (e.code != 404) rethrow;
          }
        }
        return right(null);
      } else {
        await _queueOperation(
          type: SyncOperationType.deleteCategory,
          entityId: categoryId,
          payload: const {},
        );
        return right(null);
      }
    } on AppwriteException catch (err) {
      if (isNetworkException(err)) {
        await _queueOperation(
          type: SyncOperationType.deleteCategory,
          entityId: categoryId,
          payload: const {},
        );
        return right(null);
      }
      if (wasCached) {
        await _localCache.saveCategories(previousCategories);
        await _localCache.saveAllTasks(previousTasks);
      }
      return left(Failure(err.message ?? 'خطا در حذف دسته‌بندی'));
    } on ServerException catch (err) {
      return left(Failure(err.toString()));
    } catch (err) {
      if (isNetworkException(err)) {
        await _queueOperation(
          type: SyncOperationType.deleteCategory,
          entityId: categoryId,
          payload: const {},
        );
        return right(null);
      }
      return left(Failure('خطای نامشخص: ${err.toString()}'));
    }
  }

  Future<Either<Failure, List<CategoryModel>>> getCategory({
    required String userId,
  }) async {
    try {
      if (await _connectionChecker.hasConnection) {
        await _syncService.syncPendingOperations(refreshUI: false);

        // ۱. دریافت همه دسته‌بندی‌های کاربر
        DocumentList categoryDocs =
            await _appwriteProvider.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          queries: [Query.equal("userId", userId), Query.limit(500)],
        );

        List<CategoryModel> categories = categoryDocs.documents
            .map((e) => CategoryModel.fromJson(e.data))
            .toList();

        // ۲. دریافت همه تسک‌های کاربر برای محاسبه دقیق پیشرفت و بروزرسانی کش تسک‌ها
        DocumentList todoDocs =
            await _appwriteProvider.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.taskCollectionId,
          queries: [Query.equal('userId', userId), Query.limit(500)],
        );

        final List<TaskModel> allTasks =
            todoDocs.documents.map((e) => TaskModel.fromJson(e.data)).toList();

        for (var category in categories) {
          final categoryTodos =
              allTasks.where((t) => t.categoryId == category.id).toList();
          category.totalTodos = categoryTodos.length;
          category.completedTodos =
              categoryTodos.where((t) => t.completed).length;
        }

        // ذخیره همزمان در کش گوشی
        await _localCache.saveTasksFromServer(allTasks);
        await _localCache.saveCategoriesFromServer(categories);
        final resolved = _localCache.getCachedCategories();
        categoryList = List<CategoryModel>.from(resolved);

        return right(resolved);
      } else {
        if (_localCache.hasCachedCategories()) {
          final cached = _localCache.getCachedCategories();
          categoryList = List<CategoryModel>.from(cached);
          return right(cached);
        }
        return left(Failure('اتصال اینترنت برقرار نیست و کشی ذخیره نشده است.'));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e) && _localCache.hasCachedCategories()) {
        final cached = _localCache.getCachedCategories();
        categoryList = List<CategoryModel>.from(cached);
        return right(cached);
      }
      return left(Failure(e.message ?? 'خطای سرور Appwrite'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e) && _localCache.hasCachedCategories()) {
        final cached = _localCache.getCachedCategories();
        categoryList = List<CategoryModel>.from(cached);
        return right(cached);
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, Document>> addCategory({
    required String userId,
    required String title,
    required int icon,
    required String theme,
    required bool pinToTop,
  }) async {
    final String documentId = ID.unique();
    final Map<String, dynamic> data = {
      "userId": userId,
      "title": title,
      "icon": icon,
      "theme": theme,
      "id": documentId,
      "pinToTop": pinToTop,
    };

    final newCategory = CategoryModel(
      id: documentId,
      userId: userId,
      title: title,
      theme: theme,
      icon: icon,
      pinToTop: pinToTop,
    );

    await _localCache.upsertCategory(newCategory);
    categoryList.add(newCategory);

    try {
      if (await _connectionChecker.hasConnection) {
        Document document = await _appwriteProvider.databases!.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          documentId: documentId,
          data: data,
        );
        return right(document);
      } else {
        await _queueOperation(
          type: SyncOperationType.createCategory,
          entityId: documentId,
          payload: data,
        );
        return right(_buildLocalDocument(documentId, data));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.createCategory,
          entityId: documentId,
          payload: data,
        );
        return right(_buildLocalDocument(documentId, data));
      }
      await _localCache.removeCategory(documentId);
      categoryList.removeWhere((c) => c.id == documentId);
      log(e.message ?? '');
      return left(Failure(e.message ?? 'خطا در ایجاد دسته‌بندی'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.createCategory,
          entityId: documentId,
          payload: data,
        );
        return right(_buildLocalDocument(documentId, data));
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, Document>> updateCategory({
    required String categoryId,
    required String title,
    required int icon,
    required String theme,
    required bool pinToTop,
  }) async {
    final previousList = _localCache.getCachedCategories();
    final existingIdx = previousList.indexWhere((c) => c.id == categoryId);
    final String userId =
        existingIdx != -1 ? previousList[existingIdx].userId : '';

    final Map<String, dynamic> data = {
      "id": categoryId,
      "userId": userId,
      "title": title,
      "icon": icon,
      "theme": theme,
      "pinToTop": pinToTop,
    };

    final updatedCategory = CategoryModel(
      id: categoryId,
      userId: userId,
      title: title,
      theme: theme,
      icon: icon,
      pinToTop: pinToTop,
    );
    await _localCache.upsertCategory(updatedCategory);

    try {
      if (await _connectionChecker.hasConnection) {
        Document document = await _appwriteProvider.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          documentId: categoryId,
          data: {
            "title": title,
            "icon": icon,
            "theme": theme,
            "pinToTop": pinToTop,
          },
        );
        return right(document);
      } else {
        await _queueOperation(
          type: SyncOperationType.updateCategory,
          entityId: categoryId,
          payload: {
            "title": title,
            "icon": icon,
            "theme": theme,
            "pinToTop": pinToTop,
          },
        );
        return right(_buildLocalDocument(categoryId, data));
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateCategory,
          entityId: categoryId,
          payload: {
            "title": title,
            "icon": icon,
            "theme": theme,
            "pinToTop": pinToTop,
          },
        );
        return right(_buildLocalDocument(categoryId, data));
      }
      await _localCache.saveCategories(previousList);
      return left(Failure(e.message ?? 'خطا در ویرایش دسته‌بندی'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateCategory,
          entityId: categoryId,
          payload: {
            "title": title,
            "icon": icon,
            "theme": theme,
            "pinToTop": pinToTop,
          },
        );
        return right(_buildLocalDocument(categoryId, data));
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, void>> updateCategoryPinStatus({
    required String categoryId,
    required bool pinToTop,
  }) async {
    final previousList = _localCache.getCachedCategories();
    await _localCache.updateCategoryPinInCache(categoryId, pinToTop);

    try {
      if (await _connectionChecker.hasConnection) {
        await _appwriteProvider.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.categoryCollectionId,
          documentId: categoryId,
          data: {"pinToTop": pinToTop},
        );
        return right(null);
      } else {
        await _queueOperation(
          type: SyncOperationType.updateCategoryPin,
          entityId: categoryId,
          payload: {"pinToTop": pinToTop},
        );
        return right(null);
      }
    } on AppwriteException catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateCategoryPin,
          entityId: categoryId,
          payload: {"pinToTop": pinToTop},
        );
        return right(null);
      }
      await _localCache.saveCategories(previousList);
      return left(Failure(e.message ?? 'خطا در بروزرسانی وضعیت پین'));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      if (isNetworkException(e)) {
        await _queueOperation(
          type: SyncOperationType.updateCategoryPin,
          entityId: categoryId,
          payload: {"pinToTop": pinToTop},
        );
        return right(null);
      }
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }
}
