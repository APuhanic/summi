import 'package:drift/drift.dart';

import 'connection/connection.dart';
import 'daos/accounts_dao.dart';
import 'daos/budgets_dao.dart';
import 'daos/transactions_dao.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [TransactionEntries, AccountEntries, BudgetEntries],
  daos: [TransactionsDao, AccountsDao, BudgetsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            // Drift is a cache — Supabase is source of truth.
            // Easiest migration: drop and recreate all tables.
            await migrator.deleteTable('transaction_entries');
            await migrator.deleteTable('account_entries');
            await migrator.deleteTable('budget_entries');
            await migrator.createAll();
          }
        },
      );
}
