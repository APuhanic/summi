import 'package:drift/drift.dart';
import 'package:models/models.dart';

import '../database.dart';
import '../tables.dart';

part 'transactions_dao.g.dart';

@DriftAccessor(tables: [TransactionEntries])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.attachedDatabase);

  Stream<List<Transaction>> watchAll() {
    return (select(transactionEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .watch()
        .map((rows) => rows.map(_toModel).toList());
  }

  Future<List<Transaction>> getAll() async {
    final rows = await (select(transactionEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
    return rows.map(_toModel).toList();
  }

  Future<void> upsertAll(List<Transaction> transactions) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(
        transactionEntries,
        transactions.map(_toCompanion).toList(),
      );
    });
  }

  Future<void> deleteById(String id) async {
    await (delete(transactionEntries)..where((t) => t.id.equals(id))).go();
  }

  Transaction _toModel(TransactionEntry row) {
    return Transaction(
      id: row.id,
      amount: row.amount,
      category: row.category,
      date: row.date,
      description: row.description,
      accountId: row.accountId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  TransactionEntriesCompanion _toCompanion(Transaction t) {
    return TransactionEntriesCompanion.insert(
      id: t.id,
      amount: t.amount,
      category: t.category,
      date: t.date,
      description: t.description,
      accountId: Value(t.accountId),
      createdAt: Value(t.createdAt),
      updatedAt: Value(t.updatedAt),
    );
  }
}
