import 'package:drift/drift.dart';
import 'package:models/models.dart';

import '../database.dart';
import '../tables.dart';

part 'budgets_dao.g.dart';

@DriftAccessor(tables: [BudgetEntries])
class BudgetsDao extends DatabaseAccessor<AppDatabase>
    with _$BudgetsDaoMixin {
  BudgetsDao(super.attachedDatabase);

  Stream<List<Budget>> watchAll() {
    return select(budgetEntries)
        .watch()
        .map((rows) => rows.map(_toModel).toList());
  }

  Future<void> upsertAll(List<Budget> budgets) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        budgetEntries,
        budgets.map(_toCompanion).toList(),
      );
    });
  }

  Budget _toModel(BudgetEntry row) {
    return Budget(
      id: row.id,
      userId: row.userId,
      category: row.category,
      limit: row.budgetLimit,
      spent: row.spent,
      startDate: row.startDate,
      endDate: row.endDate,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  BudgetEntriesCompanion _toCompanion(Budget budget) {
    return BudgetEntriesCompanion.insert(
      id: budget.id,
      userId: budget.userId,
      category: budget.category,
      budgetLimit: budget.limit,
      spent: budget.spent,
      startDate: budget.startDate,
      endDate: budget.endDate,
      createdAt: Value(budget.createdAt),
      updatedAt: Value(budget.updatedAt),
    );
  }
}
