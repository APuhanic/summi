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
    await batch((b) {
      b.insertAllOnConflictUpdate(
        budgetEntries,
        budgets.map(_toCompanion).toList(),
      );
    });
  }

  Budget _toModel(BudgetEntry row) {
    return Budget(
      id: row.id,
      category: row.category,
      limit: row.budgetLimit,
      spent: row.spent,
      startDate: row.startDate,
      endDate: row.endDate,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  BudgetEntriesCompanion _toCompanion(Budget b) {
    return BudgetEntriesCompanion.insert(
      id: b.id,
      category: b.category,
      budgetLimit: b.limit,
      spent: b.spent,
      startDate: b.startDate,
      endDate: b.endDate,
      createdAt: Value(b.createdAt),
      updatedAt: Value(b.updatedAt),
    );
  }
}
