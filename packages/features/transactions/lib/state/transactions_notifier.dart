import 'package:common/common.dart';
import 'package:models/models.dart';
import 'package:repository/repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transactions_notifier.g.dart';

@riverpod
class TransactionsNotifier extends _$TransactionsNotifier {
  @override
  Stream<List<Transaction>> build() {
    _triggerSync();
    return ref.watch(transactionsRepositoryProvider).watchAll();
  }

  void _triggerSync() {
    ref.read(syncServiceProvider).syncAll();
  }

  Future<void> add(Transaction transaction) async {
    final result = await ref.read(transactionsRepositoryProvider).add(transaction);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final result = await ref.read(transactionsRepositoryProvider).update(transaction);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }

  Future<void> delete(String id) async {
    final result = await ref.read(transactionsRepositoryProvider).delete(id);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }
}
