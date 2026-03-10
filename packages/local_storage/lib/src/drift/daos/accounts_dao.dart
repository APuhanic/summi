import 'package:drift/drift.dart';
import 'package:models/models.dart';

import '../database.dart';
import '../tables.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [AccountEntries])
class AccountsDao extends DatabaseAccessor<AppDatabase>
    with _$AccountsDaoMixin {
  AccountsDao(super.attachedDatabase);

  Stream<List<Account>> watchAll() {
    return (select(accountEntries)
          ..orderBy([(table) => OrderingTerm.asc(table.name)]))
        .watch()
        .map((rows) => rows.map(_toModel).toList());
  }

  Future<void> upsertAll(List<Account> accounts) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        accountEntries,
        accounts.map(_toCompanion).toList(),
      );
    });
  }

  Account _toModel(AccountEntry row) {
    return Account(
      id: row.id,
      userId: row.userId,
      name: row.name,
      type: row.type,
      balance: row.balance,
      institution: row.institution,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  AccountEntriesCompanion _toCompanion(Account account) {
    return AccountEntriesCompanion.insert(
      id: account.id,
      userId: account.userId,
      name: account.name,
      type: account.type,
      balance: account.balance,
      institution: Value(account.institution),
      createdAt: Value(account.createdAt),
      updatedAt: Value(account.updatedAt),
    );
  }
}
