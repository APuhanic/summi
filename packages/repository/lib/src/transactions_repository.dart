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
    } on DioException catch (error, stackTrace) {
      logger.e('Transactions sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Transactions sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Transaction transaction) async {
    try {
      await api.insert(transaction);
      await db.transactionsDao.upsertAll([transaction]);
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Add transaction failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Add transaction unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> update(Transaction transaction) async {
    try {
      await api.update(transaction);
      await db.transactionsDao.upsertAll([transaction]);
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Update transaction failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Update transaction unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      await db.transactionsDao.deleteById(id);
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Delete transaction failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Delete transaction unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
