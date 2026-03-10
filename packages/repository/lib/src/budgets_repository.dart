import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Budgets sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Budgets sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Budget budget) async {
    try {
      final created = await api.insert(budget);
      await db.budgetsDao.upsertAll([created]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Add budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Add budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> update(Budget budget) async {
    try {
      final updated = await api.update(budget);
      await db.budgetsDao.upsertAll([updated]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Update budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Update budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Delete budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Delete budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
