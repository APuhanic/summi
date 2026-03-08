import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'accounts_repository.g.dart';

@Riverpod(keepAlive: true)
AccountsRepository accountsRepository(Ref ref) {
  return AccountsRepository(
    api: ref.watch(accountsApiProvider),
    db: ref.watch(localDatabaseProvider),
    prefs: ref.watch(appPreferencesProvider).requireValue,
  );
}

class AccountsRepository {
  const AccountsRepository({
    required this.api,
    required this.db,
    required this.prefs,
  });

  final AccountsApi api;
  final AppDatabase db;
  final AppPreferences prefs;

  Stream<List<Account>> watchAll() => db.accountsDao.watchAll();

  Future<Result<void>> sync() async {
    try {
      final lastSync = await prefs.getLastSyncTimestamp('accounts');
      final remote = await api.fetchAll(updatedAfter: lastSync);
      await db.accountsDao.upsertAll(remote);
      await prefs.setLastSyncTimestamp(
        'accounts',
        DateTime.now().toIso8601String(),
      );
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Accounts sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Accounts sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Account account) async {
    try {
      await api.insert(account);
      await db.accountsDao.upsertAll([account]);
      return const Success(null);
    } on DioException catch (error, stackTrace) {
      logger.e('Add account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message ?? 'Network error'));
    } catch (error, stackTrace) {
      logger.e('Add account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
