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
    } on DioException catch (e, st) {
      logger.e('Budgets sync failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Budgets sync unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> add(Budget b) async {
    try {
      await api.insert(b);
      await db.budgetsDao.upsertAll([b]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Add budget failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Add budget unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }
}
