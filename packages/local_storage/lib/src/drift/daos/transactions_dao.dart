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
          ..orderBy([(table) => OrderingTerm.desc(table.date)]))
        .watch()
        .map((rows) => rows.map(_toModel).toList());
  }

  Future<List<Transaction>> getAll() async {
    final rows = await (select(transactionEntries)
          ..orderBy([(table) => OrderingTerm.desc(table.date)]))
        .get();
    return rows.map(_toModel).toList();
  }

  Future<void> upsertAll(List<Transaction> transactions) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        transactionEntries,
        transactions.map(_toCompanion).toList(),
      );
    });
  }

  Future<void> deleteById(String id) async {
    await (delete(transactionEntries)..where((table) => table.id.equals(id))).go();
  }

  Transaction _toModel(TransactionEntry row) {
    return Transaction(
      id: row.id,
      userId: row.userId,
      amount: row.amount,
      category: row.category,
      date: row.date,
      description: row.description,
      accountId: row.accountId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  TransactionEntriesCompanion _toCompanion(Transaction transaction) {
    return TransactionEntriesCompanion.insert(
      id: transaction.id,
      userId: transaction.userId,
      amount: transaction.amount,
      category: transaction.category,
      date: transaction.date,
      description: transaction.description,
      accountId: Value(transaction.accountId),
      createdAt: Value(transaction.createdAt),
      updatedAt: Value(transaction.updatedAt),
    );
  }
}
