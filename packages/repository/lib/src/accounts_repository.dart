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
    } on DioException catch (e, st) {
      logger.e('Accounts sync failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Accounts sync unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> add(Account a) async {
    try {
      await api.insert(a);
      await db.accountsDao.upsertAll([a]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Add account failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Add account unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }
}
