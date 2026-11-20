
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:fpdart/fpdart.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:tikdone_app/core/config/appwrite_config.dart';
import 'package:tikdone_app/core/config/storage_key.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/errors/server_exception.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/models/category_model.dart';
import 'package:tikdone_app/data/models/todo_model.dart';
import 'package:tikdone_app/data/providers/appwrite_provider.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

class TaskRepository {
  late CategoryModel categoryModel;

  final _appwrite = locator<AppwriteProvider>();
  final _connectionChecker = locator<InternetConnectionChecker>();
  final _storageService = locator<StorageService>();

  Future<Either<Failure, Document>> createTask({
    required String title,
    required String description,
    required String categoryId,
    required int priority,
    DateTime? dueDate,
    DateTime? remindAt,
  }) async {
    try {
      if (await _connectionChecker.hasConnection) {
        String documentId = ID.unique();

        Document document = await _appwrite.databases!.createDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.todoCollectionId,
          documentId: documentId,
          data: {
            "userId": _storageService.getValue(StorageKey.userId),
            "categoryId": categoryId,
            "id": documentId,
            "title": title,
            "description": description,
            "completed": false, // تسک جدید همیشه ناتمام است
            "priority": priority, // فیلد جدید
            "dueDate": dueDate?.toIso8601String(),
            "remindAt": remindAt?.toIso8601String(),
          },
        );

        return right(document);
      } else {
        return left(Failure('لطفا اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    }
  }

  // ==========================================
  // متد واکشی تسک‌های فقط امروز (برای صفحه خانه)
  // ==========================================
  Future<Either<Failure, List<TodoModel>>> getTodayTasks() async {
    try {
      if (await _connectionChecker.hasConnection) {
        final now = DateTime.now();
        // تنظیم ساعت برای شروع و پایان امروز
        final startOfDay = DateTime(now.year, now.month, now.day, 0, 0, 0);
        final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

        final response = await _appwrite.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.todoCollectionId,
          queries: [
            Query.equal('userId', _storageService.getValue(StorageKey.userId)),
            // فقط تسک‌هایی که موعد انجامشان در بازه امروز است
            Query.greaterThanEqual('dueDate', startOfDay.toIso8601String()),
            Query.lessThanEqual('dueDate', endOfDay.toIso8601String()),
            // مرتب‌سازی بر اساس زمان سررسید
            Query.orderAsc('dueDate'),
          ],
        );

        final List<TodoModel> tasks = response.documents
            .map((doc) => TodoModel.fromJson(doc.data))
            .toList();

        return right(tasks);
      } else {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, Document>> updateCompleted({
    required String id,
    required bool completed,
  }) async {
    try {
      if (await _connectionChecker.hasConnection) {
        final document = await _appwrite.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.todoCollectionId,
          documentId: id,
          data: {
            'completed': completed,
          },
        );
        return right(document);
      } else {
        return left(Failure('لطفا اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  Future<Either<Failure, List<TodoModel>>> getTasksByCategory(
      String categoryId) async {
    try {
      if (await _connectionChecker.hasConnection) {
        // دریافت داکیومنت‌ها از سرور بر اساس categoryId
        final response = await _appwrite.databases!.listDocuments(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.todoCollectionId,
          queries: [
            Query.equal('categoryId', categoryId),
            Query.equal('userId', _storageService.box.read(StorageKey.userId)),
            // اختیاری: برای اینکه تسک‌های جدیدتر بالاتر نشان داده شوند
            Query.orderDesc('\$createdAt'),
          ],
        );

        // تبدیل دیتای خام (JSON) سرور به لیست مدل‌های دارت
        final List<TodoModel> tasks = response.documents
            .map((doc) => TodoModel.fromJson(doc.data))
            .toList();

        return right(tasks);
      } else {
        return left(Failure('لطفاً اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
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
    try {
      if (await _connectionChecker.hasConnection) {
        final document = await _appwrite.databases!.updateDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.todoCollectionId,
          documentId: id,
          data: {
            "title": title,
            "description": description,
            "priority": priority,
            "dueDate": dueDate?.toIso8601String(),
            "remindAt": remindAt?.toIso8601String(),
          },
        );
        return right(document);
      } else {
        return left(Failure('لطفا اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }

  // ==========================================
  // متد حذف تک تسک (برای دکمه سطل زباله در TaskItem)
  // ==========================================
  Future<Either<Failure, void>> deleteTask({required String id}) async {
    try {
      if (await _connectionChecker.hasConnection) {
        await _appwrite.databases!.deleteDocument(
          databaseId: AppwriteConfig.databaseId,
          collectionId: AppwriteConfig.todoCollectionId,
          documentId: id,
        );
        return right(null);
      } else {
        return left(Failure('لطفا اتصال اینترنت خود را بررسی کنید'));
      }
    } on AppwriteException catch (e) {
      return left(Failure(e.message!));
    } on ServerException catch (e) {
      return left(Failure(e.message));
    } catch (e) {
      return left(Failure('خطای نامشخص: ${e.toString()}'));
    }
  }
}
