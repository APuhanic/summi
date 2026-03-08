import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'accounts_repository.dart';
import 'budgets_repository.dart';
import 'transactions_repository.dart';

part 'sync_service.g.dart';

@Riverpod(keepAlive: true)
SyncService syncService(Ref ref) {
  return SyncService(
    transactions: ref.watch(transactionsRepositoryProvider),
    accounts: ref.watch(accountsRepositoryProvider),
    budgets: ref.watch(budgetsRepositoryProvider),
  );
}

class SyncService {
  const SyncService({
    required this.transactions,
    required this.accounts,
    required this.budgets,
  });

  final TransactionsRepository transactions;
  final AccountsRepository accounts;
  final BudgetsRepository budgets;

  Future<void> syncAll() async {
    await Future.wait([
      transactions.sync(),
      accounts.sync(),
      budgets.sync(),
    ]);
  }
}
