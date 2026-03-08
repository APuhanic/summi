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
          ..orderBy([(a) => OrderingTerm.asc(a.name)]))
        .watch()
        .map((rows) => rows.map(_toModel).toList());
  }

  Future<void> upsertAll(List<Account> accounts) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(
        accountEntries,
        accounts.map(_toCompanion).toList(),
      );
    });
  }

  Account _toModel(AccountEntry row) {
    return Account(
      id: row.id,
      name: row.name,
      type: row.type,
      balance: row.balance,
      institution: row.institution,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  AccountEntriesCompanion _toCompanion(Account a) {
    return AccountEntriesCompanion.insert(
      id: a.id,
      name: a.name,
      type: a.type,
      balance: a.balance,
      institution: Value(a.institution),
      createdAt: Value(a.createdAt),
      updatedAt: Value(a.updatedAt),
    );
  }
}
