import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Accounts sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Accounts sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Account account) async {
    try {
      final created = await api.insert(account);
      await db.accountsDao.upsertAll([created]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Add account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Add account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> update(Account account) async {
    try {
      final updated = await api.update(account);
      await db.accountsDao.upsertAll([updated]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Update account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Update account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Delete account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Delete account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
