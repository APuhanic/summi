import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transactions_repository.g.dart';

@Riverpod(keepAlive: true)
TransactionsRepository transactionsRepository(Ref ref) {
  return TransactionsRepository(
    api: ref.watch(transactionsApiProvider),
    db: ref.watch(localDatabaseProvider),
    prefs: ref.watch(appPreferencesProvider).requireValue,
  );
}

class TransactionsRepository {
  const TransactionsRepository({
    required this.api,
    required this.db,
    required this.prefs,
  });

  final TransactionsApi api;
  final AppDatabase db;
  final AppPreferences prefs;

  Stream<List<Transaction>> watchAll() => db.transactionsDao.watchAll();

  Future<Result<void>> sync() async {
    try {
      final lastSync = await prefs.getLastSyncTimestamp('transactions');
      final remote = await api.fetchAll(updatedAfter: lastSync);
      await db.transactionsDao.upsertAll(remote);
      await prefs.setLastSyncTimestamp(
        'transactions',
        DateTime.now().toIso8601String(),
      );
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Transactions sync failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Transactions sync unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> add(Transaction t) async {
    try {
      await api.insert(t);
      await db.transactionsDao.upsertAll([t]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Add transaction failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Add transaction unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> update(Transaction t) async {
    try {
      await api.update(t);
      await db.transactionsDao.upsertAll([t]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Update transaction failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Update transaction unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      await db.transactionsDao.deleteById(id);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Delete transaction failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Delete transaction unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }
}
