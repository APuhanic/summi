import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'budgets_repository.g.dart';

@Riverpod(keepAlive: true)
BudgetsRepository budgetsRepository(Ref ref) {
  return BudgetsRepository(
    api: ref.watch(budgetsApiProvider),
    db: ref.watch(localDatabaseProvider),
    prefs: ref.watch(appPreferencesProvider).requireValue,
  );
}

class BudgetsRepository {
  const BudgetsRepository({
    required this.api,
    required this.db,
    required this.prefs,
  });

  final BudgetsApi api;
  final AppDatabase db;
  final AppPreferences prefs;

  Stream<List<Budget>> watchAll() => db.budgetsDao.watchAll();

  Future<Result<void>> sync() async {
    try {
      final lastSync = await prefs.getLastSyncTimestamp('budgets');
      final remote = await api.fetchAll(updatedAfter: lastSync);
      await db.budgetsDao.upsertAll(remote);
      await prefs.setLastSyncTimestamp(
        'budgets',
        DateTime.now().toIso8601String(),
      );
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Budgets sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Budgets sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Budget budget) async {
    try {
      await api.insert(budget);
      await db.budgetsDao.upsertAll([budget]);
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Add budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Add budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
