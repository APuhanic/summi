import 'package:common/common.dart';
import 'package:models/models.dart';
import 'package:repository/repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'budgets_notifier.g.dart';

@riverpod
class BudgetsNotifier extends _$BudgetsNotifier {
  @override
  Stream<List<Budget>> build() {
    _triggerSync();
    return ref.watch(budgetsRepositoryProvider).watchAll();
  }

  void _triggerSync() {
    ref.read(syncServiceProvider).syncAll();
  }

  Future<void> add(Budget budget) async {
    final result = await ref.read(budgetsRepositoryProvider).add(budget);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }
}
