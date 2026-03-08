import 'package:common/common.dart';
import 'package:models/models.dart';
import 'package:repository/repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'accounts_notifier.g.dart';

@riverpod
class AccountsNotifier extends _$AccountsNotifier {
  @override
  Stream<List<Account>> build() {
    _triggerSync();
    return ref.watch(accountsRepositoryProvider).watchAll();
  }

  void _triggerSync() {
    ref.read(syncServiceProvider).syncAll();
  }

  Future<void> add(Account account) async {
    final result = await ref.read(accountsRepositoryProvider).add(account);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }
}
