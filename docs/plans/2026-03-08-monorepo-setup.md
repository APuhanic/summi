# FinVault Monorepo Setup Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Restructure a basic Flutter app into a Melos monorepo with packages for common, models, api, repository, local_storage, components, features (transactions, accounts, budgets, analytics, settings), app shell, and backend.

**Architecture:** Offline-first with Drift local DB, Supabase remote, Riverpod 3.0 codegen for state/DI, Freezed models, go_router, adaptive shell. Dependencies flow downward only — features never import features.

**Tech Stack:** Flutter 3.41, Dart 3.11, Melos, Riverpod 3.0 codegen, Drift, Freezed, go_router, Dio, Dart Frog, Supabase, flutter_secure_storage, SharedPreferences

---

## Phase 1: Monorepo Scaffolding

### Task 1: Install global tools

**Step 1:** Install Melos and Dart Frog CLI globally

```bash
dart pub global activate melos
dart pub global activate dart_frog_cli
```

**Step 2:** Verify installation

```bash
melos --version
dart_frog --version
```

**Step 3:** Commit — no code changes yet, skip.

---

### Task 2: Restructure — move Flutter app to `app/`

**Files:**
- Move: `finvault/` → `app/`
- Create: `melos.yaml`
- Create: `.gitignore`

**Step 1:** Move the existing Flutter app directory

```bash
cd D:/Projects/FinVault
mv finvault app
```

**Step 2:** Update `app/pubspec.yaml` name to `finvault_app`

Change `name: finvault` → `name: finvault_app`

**Step 3:** Create `melos.yaml` at project root

```yaml
name: finvault

packages:
  - app
  - packages/common
  - packages/models
  - packages/api
  - packages/repository
  - packages/local_storage
  - packages/components
  - packages/features/**
  - backend

command:
  bootstrap:
    runPubGetInParallel: false

scripts:
  get:
    run: melos exec -- flutter pub get
    description: Run flutter pub get in all packages

  generate:
    run: melos exec -- dart run build_runner build --delete-conflicting-outputs
    description: Run code generation in all packages
    packageFilters:
      dependsOn:
        - riverpod_annotation
        - drift
        - freezed

  generate:watch:
    run: melos exec -- dart run build_runner watch --delete-conflicting-outputs
    description: Watch and regenerate code on changes
    packageFilters:
      dependsOn:
        - riverpod_annotation
        - drift
        - freezed

  test:
    run: melos exec -- flutter test
    description: Run tests in all packages
    packageFilters:
      dirExists: test

  analyze:
    run: melos exec -- flutter analyze
    description: Run flutter analyze in all packages

  format:
    run: melos exec -- dart format .
    description: Format all Dart files

  clean:
    run: melos exec -- flutter clean
    description: Clean all packages

  backend:dev:
    run: dart_frog dev
    description: Start Dart Frog backend in development mode
    packageFilters:
      scope: backend
```

**Step 4:** Create root `.gitignore`

```
config/
.vscode/launch.json
.dart_tool/
.packages
build/
*.g.dart
*.freezed.dart
*.drift.dart
pubspec.lock
```

**Step 5:** Verify the move didn't break anything

```bash
cd D:/Projects/FinVault/app && flutter pub get
```

**Step 6:** Commit

```bash
git add -A && git commit -m "chore: restructure to monorepo, move app to app/"
```

---

### Task 3: Create `packages/common`

**Files:**
- Create: `packages/common/pubspec.yaml`
- Create: `packages/common/lib/common.dart`
- Create: `packages/common/lib/src/result.dart`
- Create: `packages/common/lib/src/app_error.dart`
- Create: `packages/common/lib/src/app_config.dart`
- Create: `packages/common/lib/src/app_logger.dart`
- Create: `packages/common/lib/src/constants.dart`
- Create: `packages/common/lib/src/extensions/date_extensions.dart`
- Create: `packages/common/lib/src/extensions/currency_extensions.dart`
- Create: `packages/common/lib/src/extensions/string_extensions.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: common
description: Pure Dart utilities, extensions, constants, Result, AppError, AppConfig
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  logger: ^2.5.0
```

**Step 2:** Create `lib/src/result.dart`

```dart
import 'app_error.dart';

sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppError error;
}
```

**Step 3:** Create `lib/src/app_error.dart`

```dart
sealed class AppError {
  const AppError();
}

final class NetworkError extends AppError {
  const NetworkError(this.message);
  final String message;
}

final class AuthError extends AppError {
  const AuthError();
}

final class NotFoundError extends AppError {
  const NotFoundError();
}

final class UnknownError extends AppError {
  const UnknownError(this.original);
  final Object original;
}
```

**Step 4:** Create `lib/src/app_config.dart`

```dart
abstract final class AppConfig {
  static const flavor = String.fromEnvironment('FLAVOR');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const dartFrogUrl = String.fromEnvironment('DART_FROG_URL');

  static bool get isDev => flavor == 'dev';
}
```

**Step 5:** Create `lib/src/app_logger.dart`

```dart
import 'package:logger/logger.dart';

import 'app_config.dart';

final logger = Logger(
  printer: PrettyPrinter(),
  level: AppConfig.isDev ? Level.debug : Level.warning,
);
```

**Step 6:** Create `lib/src/constants.dart`

```dart
abstract final class AppConstants {
  static const Duration apiTimeout = Duration(seconds: 30);
  static const String appName = 'FinVault';
  static const int maxTransactionsPerPage = 50;
}
```

**Step 7:** Create extension files

`lib/src/extensions/date_extensions.dart`:
```dart
extension DateExtensions on DateTime {
  String toIso8601DateOnly() => toIso8601String().split('T').first;

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  DateTime get startOfMonth => DateTime(year, month);

  DateTime get endOfMonth => DateTime(year, month + 1, 0, 23, 59, 59);
}
```

`lib/src/extensions/currency_extensions.dart`:
```dart
extension CurrencyExtensions on double {
  String toCurrency({String symbol = '\$'}) =>
      '$symbol${toStringAsFixed(2)}';

  String toSignedCurrency({String symbol = '\$'}) =>
      '${this < 0 ? '-' : '+'}$symbol${abs().toStringAsFixed(2)}';
}
```

`lib/src/extensions/string_extensions.dart`:
```dart
extension StringExtensions on String {
  String capitalize() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  String truncate(int maxLength, {String ellipsis = '...'}) =>
      length <= maxLength ? this : '${substring(0, maxLength)}$ellipsis';
}
```

**Step 8:** Create barrel file `lib/common.dart`

```dart
library common;

export 'src/result.dart';
export 'src/app_error.dart';
export 'src/app_config.dart';
export 'src/app_logger.dart';
export 'src/constants.dart';
export 'src/extensions/date_extensions.dart';
export 'src/extensions/currency_extensions.dart';
export 'src/extensions/string_extensions.dart';
```

**Step 9:** Run `dart pub get` in `packages/common`

**Step 10:** Commit

```bash
git add packages/common && git commit -m "feat: add common package with Result, AppError, AppConfig, extensions"
```

---

### Task 4: Create `packages/models`

**Files:**
- Create: `packages/models/pubspec.yaml`
- Create: `packages/models/lib/models.dart`
- Create: `packages/models/lib/src/transaction.dart`
- Create: `packages/models/lib/src/account.dart`
- Create: `packages/models/lib/src/budget.dart`
- Create: `packages/models/lib/src/category.dart`
- Create: `packages/models/build.yaml`

**Step 1:** Create pubspec.yaml

```yaml
name: models
description: Shared Freezed data classes
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../common
  freezed_annotation: ^3.0.0
  json_annotation: ^4.9.0

dev_dependencies:
  build_runner: ^2.4.0
  freezed: ^3.0.0
  json_serializable: ^6.9.0
```

**Step 2:** Create `lib/src/transaction.dart`

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'transaction.freezed.dart';
part 'transaction.g.dart';

@freezed
class Transaction with _$Transaction {
  const factory Transaction({
    required String id,
    required double amount,
    required String category,
    required DateTime date,
    required String description,
    String? accountId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Transaction;

  factory Transaction.fromJson(Map<String, dynamic> json) =>
      _$TransactionFromJson(json);
}
```

**Step 3:** Create `lib/src/account.dart`

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'account.freezed.dart';
part 'account.g.dart';

@freezed
class Account with _$Account {
  const factory Account({
    required String id,
    required String name,
    required String type,
    required double balance,
    String? institution,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Account;

  factory Account.fromJson(Map<String, dynamic> json) =>
      _$AccountFromJson(json);
}
```

**Step 4:** Create `lib/src/budget.dart`

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'budget.freezed.dart';
part 'budget.g.dart';

@freezed
class Budget with _$Budget {
  const factory Budget({
    required String id,
    required String category,
    required double limit,
    required double spent,
    required DateTime startDate,
    required DateTime endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Budget;

  factory Budget.fromJson(Map<String, dynamic> json) =>
      _$BudgetFromJson(json);
}
```

**Step 5:** Create `lib/src/category.dart`

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';
part 'category.g.dart';

@freezed
class Category with _$Category {
  const factory Category({
    required String id,
    required String name,
    String? icon,
    String? color,
  }) = _Category;

  factory Category.fromJson(Map<String, dynamic> json) =>
      _$CategoryFromJson(json);
}
```

**Step 6:** Create barrel file `lib/models.dart`

```dart
library models;

export 'src/transaction.dart';
export 'src/account.dart';
export 'src/budget.dart';
export 'src/category.dart';
```

**Step 7:** Run code generation

```bash
cd packages/models && dart pub get && dart run build_runner build --delete-conflicting-outputs
```

**Step 8:** Commit

```bash
git add packages/models && git commit -m "feat: add models package with Transaction, Account, Budget, Category"
```

---

### Task 5: Create `packages/api`

**Files:**
- Create: `packages/api/pubspec.yaml`
- Create: `packages/api/lib/api.dart`
- Create: `packages/api/lib/src/dio_provider.dart`
- Create: `packages/api/lib/src/transactions_api.dart`
- Create: `packages/api/lib/src/accounts_api.dart`
- Create: `packages/api/lib/src/budgets_api.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: api
description: Raw Supabase + Dio calls — no logic
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../common
  models:
    path: ../models
  dio: ^5.8.0
  riverpod_annotation: ^2.6.1
  flutter_riverpod: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/src/dio_provider.dart`

```dart
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dio_provider.g.dart';

@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  return Dio(BaseOptions(
    baseUrl: AppConfig.dartFrogUrl,
    connectTimeout: AppConstants.apiTimeout,
    receiveTimeout: AppConstants.apiTimeout,
  ))
    ..interceptors.add(LogInterceptor(
      requestBody: AppConfig.isDev,
      responseBody: AppConfig.isDev,
    ));
}
```

**Step 3:** Create `lib/src/transactions_api.dart`

```dart
import 'package:dio/dio.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'dio_provider.dart';

part 'transactions_api.g.dart';

@Riverpod(keepAlive: true)
TransactionsApi transactionsApi(Ref ref) {
  return TransactionsApi(ref.watch(dioClientProvider));
}

class TransactionsApi {
  const TransactionsApi(this._dio);
  final Dio _dio;

  Future<List<Transaction>> fetchAll({String? updatedAfter}) async {
    final response = await _dio.get(
      '/transactions',
      queryParameters: {
        if (updatedAfter != null) 'updated_after': updatedAfter,
      },
    );
    return (response.data as List)
        .map((e) => Transaction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> insert(Transaction t) async {
    await _dio.post('/transactions', data: t.toJson());
  }

  Future<void> update(Transaction t) async {
    await _dio.put('/transactions/${t.id}', data: t.toJson());
  }

  Future<void> delete(String id) async {
    await _dio.delete('/transactions/$id');
  }
}
```

**Step 4:** Create `lib/src/accounts_api.dart`

```dart
import 'package:dio/dio.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'dio_provider.dart';

part 'accounts_api.g.dart';

@Riverpod(keepAlive: true)
AccountsApi accountsApi(Ref ref) {
  return AccountsApi(ref.watch(dioClientProvider));
}

class AccountsApi {
  const AccountsApi(this._dio);
  final Dio _dio;

  Future<List<Account>> fetchAll({String? updatedAfter}) async {
    final response = await _dio.get(
      '/accounts',
      queryParameters: {
        if (updatedAfter != null) 'updated_after': updatedAfter,
      },
    );
    return (response.data as List)
        .map((e) => Account.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> insert(Account a) async {
    await _dio.post('/accounts', data: a.toJson());
  }

  Future<void> update(Account a) async {
    await _dio.put('/accounts/${a.id}', data: a.toJson());
  }
}
```

**Step 5:** Create `lib/src/budgets_api.dart`

```dart
import 'package:dio/dio.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'dio_provider.dart';

part 'budgets_api.g.dart';

@Riverpod(keepAlive: true)
BudgetsApi budgetsApi(Ref ref) {
  return BudgetsApi(ref.watch(dioClientProvider));
}

class BudgetsApi {
  const BudgetsApi(this._dio);
  final Dio _dio;

  Future<List<Budget>> fetchAll({String? updatedAfter}) async {
    final response = await _dio.get(
      '/budgets',
      queryParameters: {
        if (updatedAfter != null) 'updated_after': updatedAfter,
      },
    );
    return (response.data as List)
        .map((e) => Budget.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> insert(Budget b) async {
    await _dio.post('/budgets', data: b.toJson());
  }

  Future<void> update(Budget b) async {
    await _dio.put('/budgets/${b.id}', data: b.toJson());
  }
}
```

**Step 6:** Create barrel file `lib/api.dart`

```dart
library api;

export 'src/dio_provider.dart';
export 'src/transactions_api.dart';
export 'src/accounts_api.dart';
export 'src/budgets_api.dart';
```

**Step 7:** Run code generation

```bash
cd packages/api && flutter pub get && dart run build_runner build --delete-conflicting-outputs
```

**Step 8:** Commit

```bash
git add packages/api && git commit -m "feat: add api package with Dio provider and API classes"
```

---

### Task 6: Create `packages/local_storage`

**Files:**
- Create: `packages/local_storage/pubspec.yaml`
- Create: `packages/local_storage/lib/local_storage.dart`
- Create: `packages/local_storage/lib/src/drift/database.dart`
- Create: `packages/local_storage/lib/src/drift/tables.dart`
- Create: `packages/local_storage/lib/src/drift/daos/transactions_dao.dart`
- Create: `packages/local_storage/lib/src/drift/daos/accounts_dao.dart`
- Create: `packages/local_storage/lib/src/drift/daos/budgets_dao.dart`
- Create: `packages/local_storage/lib/src/preferences/app_preferences.dart`
- Create: `packages/local_storage/lib/src/secure/secure_storage.dart`
- Create: `packages/local_storage/lib/src/providers.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: local_storage
description: Drift, SharedPreferences, flutter_secure_storage
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../common
  models:
    path: ../models
  drift: ^2.25.0
  sqlite3_flutter_libs: ^0.5.28
  path_provider: ^2.1.5
  path: ^1.9.1
  shared_preferences: ^2.5.3
  flutter_secure_storage: ^9.2.4
  supabase_flutter: ^2.9.0
  riverpod_annotation: ^2.6.1
  flutter_riverpod: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  drift_dev: ^2.25.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/src/drift/tables.dart`

```dart
import 'package:drift/drift.dart';

class TransactionEntries extends Table {
  TextColumn get id => text()();
  RealColumn get amount => real()();
  TextColumn get category => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get description => text()();
  TextColumn get accountId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class AccountEntries extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  RealColumn get balance => real()();
  TextColumn get institution => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class BudgetEntries extends Table {
  TextColumn get id => text()();
  TextColumn get category => text()();
  RealColumn get limit => real().named('budget_limit')();
  RealColumn get spent => real()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
```

**Step 3:** Create `lib/src/drift/daos/transactions_dao.dart`

```dart
import 'package:drift/drift.dart';
import 'package:models/models.dart';

import '../database.dart';
import '../tables.dart';

part 'transactions_dao.g.dart';

@DriftAccessor(tables: [TransactionEntries])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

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
```

**Step 4:** Create `lib/src/drift/daos/accounts_dao.dart`

```dart
import 'package:drift/drift.dart';
import 'package:models/models.dart';

import '../database.dart';
import '../tables.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [AccountEntries])
class AccountsDao extends DatabaseAccessor<AppDatabase>
    with _$AccountsDaoMixin {
  AccountsDao(super.db);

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
```

**Step 5:** Create `lib/src/drift/daos/budgets_dao.dart`

```dart
import 'package:drift/drift.dart';
import 'package:models/models.dart';

import '../database.dart';
import '../tables.dart';

part 'budgets_dao.g.dart';

@DriftAccessor(tables: [BudgetEntries])
class BudgetsDao extends DatabaseAccessor<AppDatabase>
    with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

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
      limit: row.limit,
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
      limit: b.limit,
      spent: b.spent,
      startDate: b.startDate,
      endDate: b.endDate,
      createdAt: Value(b.createdAt),
      updatedAt: Value(b.updatedAt),
    );
  }
}
```

**Step 6:** Create `lib/src/drift/database.dart`

```dart
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'finvault.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
```

**Step 7:** Create `lib/src/preferences/app_preferences.dart`

```dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  const AppPreferences(this._prefs);
  final SharedPreferences _prefs;

  static const _themeModeKey = 'theme_mode';
  static const _onboardingCompleteKey = 'onboarding_complete';

  Future<String?> getLastSyncTimestamp(String entity) async {
    return _prefs.getString('last_sync_$entity');
  }

  Future<void> setLastSyncTimestamp(String entity, String ts) async {
    await _prefs.setString('last_sync_$entity', ts);
  }

  ThemeMode getThemeMode() {
    final value = _prefs.getString(_themeModeKey);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }

  bool get isOnboardingComplete =>
      _prefs.getBool(_onboardingCompleteKey) ?? false;

  Future<void> setOnboardingComplete(bool value) async {
    await _prefs.setBool(_onboardingCompleteKey, value);
  }
}
```

**Step 8:** Create `lib/src/secure/secure_storage.dart`

```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureLocalStorage implements LocalStorage {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _accessTokenKey = 'supabase_access_token';
  static const _refreshTokenKey = 'supabase_refresh_token';

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() async {
    return _storage.read(key: _accessTokenKey);
  }

  @override
  Future<bool> hasAccessToken() async {
    final token = await _storage.read(key: _accessTokenKey);
    return token != null;
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    await _storage.write(key: _accessTokenKey, value: persistSessionString);
  }

  @override
  Future<void> removePersistedSession() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }
}
```

**Step 9:** Create `lib/src/providers.dart`

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'drift/database.dart';
import 'preferences/app_preferences.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
AppDatabase localDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
Future<AppPreferences> appPreferences(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  return AppPreferences(prefs);
}
```

**Step 10:** Create barrel file `lib/local_storage.dart`

```dart
library local_storage;

export 'src/drift/database.dart';
export 'src/drift/daos/transactions_dao.dart';
export 'src/drift/daos/accounts_dao.dart';
export 'src/drift/daos/budgets_dao.dart';
export 'src/preferences/app_preferences.dart';
export 'src/secure/secure_storage.dart';
export 'src/providers.dart';
```

**Step 11:** Run code generation

```bash
cd packages/local_storage && flutter pub get && dart run build_runner build --delete-conflicting-outputs
```

**Step 12:** Commit

```bash
git add packages/local_storage && git commit -m "feat: add local_storage package with Drift DB, SharedPreferences, SecureStorage"
```

---

### Task 7: Create `packages/repository`

**Files:**
- Create: `packages/repository/pubspec.yaml`
- Create: `packages/repository/lib/repository.dart`
- Create: `packages/repository/lib/src/transactions_repository.dart`
- Create: `packages/repository/lib/src/accounts_repository.dart`
- Create: `packages/repository/lib/src/budgets_repository.dart`
- Create: `packages/repository/lib/src/sync_service.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: repository
description: Routes between api and local_storage — no business logic
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../common
  models:
    path: ../models
  api:
    path: ../api
  local_storage:
    path: ../local_storage
  dio: ^5.8.0
  riverpod_annotation: ^2.6.1
  flutter_riverpod: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/src/transactions_repository.dart`

```dart
import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transactions_repository.g.dart';

@Riverpod(keepAlive: true)
TransactionsRepository transactionsRepository(Ref ref) {
  return TransactionsRepository(
    api: ref.watch(transactionsApiProvider),
    db: ref.watch(localDatabaseProvider),
    prefs: ref.watch(appPreferencesProvider).requireValue,
  );
}

class TransactionsRepository {
  const TransactionsRepository({
    required this.api,
    required this.db,
    required this.prefs,
  });

  final TransactionsApi api;
  final AppDatabase db;
  final AppPreferences prefs;

  Stream<List<Transaction>> watchAll() => db.transactionsDao.watchAll();

  Future<Result<void>> sync() async {
    try {
      final lastSync = await prefs.getLastSyncTimestamp('transactions');
      final remote = await api.fetchAll(updatedAfter: lastSync);
      await db.transactionsDao.upsertAll(remote);
      await prefs.setLastSyncTimestamp(
        'transactions',
        DateTime.now().toIso8601String(),
      );
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Transactions sync failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Transactions sync unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> add(Transaction t) async {
    try {
      await api.insert(t);
      await db.transactionsDao.upsertAll([t]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Add transaction failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Add transaction unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> update(Transaction t) async {
    try {
      await api.update(t);
      await db.transactionsDao.upsertAll([t]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Update transaction failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Update transaction unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      await db.transactionsDao.deleteById(id);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Delete transaction failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Delete transaction unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }
}
```

**Step 3:** Create `lib/src/accounts_repository.dart`

```dart
import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'accounts_repository.g.dart';

@Riverpod(keepAlive: true)
AccountsRepository accountsRepository(Ref ref) {
  return AccountsRepository(
    api: ref.watch(accountsApiProvider),
    db: ref.watch(localDatabaseProvider),
    prefs: ref.watch(appPreferencesProvider).requireValue,
  );
}

class AccountsRepository {
  const AccountsRepository({
    required this.api,
    required this.db,
    required this.prefs,
  });

  final AccountsApi api;
  final AppDatabase db;
  final AppPreferences prefs;

  Stream<List<Account>> watchAll() => db.accountsDao.watchAll();

  Future<Result<void>> sync() async {
    try {
      final lastSync = await prefs.getLastSyncTimestamp('accounts');
      final remote = await api.fetchAll(updatedAfter: lastSync);
      await db.accountsDao.upsertAll(remote);
      await prefs.setLastSyncTimestamp(
        'accounts',
        DateTime.now().toIso8601String(),
      );
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Accounts sync failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Accounts sync unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> add(Account a) async {
    try {
      await api.insert(a);
      await db.accountsDao.upsertAll([a]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Add account failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Add account unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }
}
```

**Step 4:** Create `lib/src/budgets_repository.dart`

```dart
import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'budgets_repository.g.dart';

@Riverpod(keepAlive: true)
BudgetsRepository budgetsRepository(Ref ref) {
  return BudgetsRepository(
    api: ref.watch(budgetsApiProvider),
    db: ref.watch(localDatabaseProvider),
    prefs: ref.watch(appPreferencesProvider).requireValue,
  );
}

class BudgetsRepository {
  const BudgetsRepository({
    required this.api,
    required this.db,
    required this.prefs,
  });

  final BudgetsApi api;
  final AppDatabase db;
  final AppPreferences prefs;

  Stream<List<Budget>> watchAll() => db.budgetsDao.watchAll();

  Future<Result<void>> sync() async {
    try {
      final lastSync = await prefs.getLastSyncTimestamp('budgets');
      final remote = await api.fetchAll(updatedAfter: lastSync);
      await db.budgetsDao.upsertAll(remote);
      await prefs.setLastSyncTimestamp(
        'budgets',
        DateTime.now().toIso8601String(),
      );
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Budgets sync failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Budgets sync unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }

  Future<Result<void>> add(Budget b) async {
    try {
      await api.insert(b);
      await db.budgetsDao.upsertAll([b]);
      return const Success(null);
    } on DioException catch (e, st) {
      logger.e('Add budget failed', error: e, stackTrace: st);
      return Failure(NetworkError(e.message ?? 'Network error'));
    } catch (e, st) {
      logger.e('Add budget unknown error', error: e, stackTrace: st);
      return Failure(UnknownError(e));
    }
  }
}
```

**Step 5:** Create `lib/src/sync_service.dart`

```dart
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
```

**Step 6:** Create barrel file `lib/repository.dart`

```dart
library repository;

export 'src/transactions_repository.dart';
export 'src/accounts_repository.dart';
export 'src/budgets_repository.dart';
export 'src/sync_service.dart';
```

**Step 7:** Run code generation

```bash
cd packages/repository && flutter pub get && dart run build_runner build --delete-conflicting-outputs
```

**Step 8:** Commit

```bash
git add packages/repository && git commit -m "feat: add repository package with sync service"
```

---

### Task 8: Create `packages/components`

**Files:**
- Create: `packages/components/pubspec.yaml`
- Create: `packages/components/lib/components.dart`
- Create: `packages/components/lib/src/amount_chip.dart`
- Create: `packages/components/lib/src/loading_spinner.dart`
- Create: `packages/components/lib/src/error_views.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: components
description: Generic Flutter widgets — constructor-only, no providers
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../common
  models:
    path: ../models
  flutter:
    sdk: flutter
```

**Step 2:** Create `lib/src/amount_chip.dart`

```dart
import 'package:common/common.dart';
import 'package:flutter/material.dart';

class AmountChip extends StatelessWidget {
  const AmountChip({
    super.key,
    required this.amount,
    required this.isExpense,
  });

  final double amount;
  final bool isExpense;

  @override
  Widget build(BuildContext context) {
    final color = isExpense ? Colors.red : Colors.green;
    return Chip(
      label: Text(
        amount.toSignedCurrency(),
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide.none,
    );
  }
}
```

**Step 3:** Create `lib/src/loading_spinner.dart`

```dart
import 'package:flutter/material.dart';

class LoadingSpinner extends StatelessWidget {
  const LoadingSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator.adaptive());
  }
}
```

**Step 4:** Create `lib/src/error_views.dart`

```dart
import 'package:flutter/material.dart';

class NoConnectionView extends StatelessWidget {
  const NoConnectionView({super.key, this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('No internet connection'),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ],
      ),
    );
  }
}

class SessionExpiredView extends StatelessWidget {
  const SessionExpiredView({super.key, this.onSignIn});
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Session expired. Please sign in again.'),
          if (onSignIn != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onSignIn, child: const Text('Sign In')),
          ],
        ],
      ),
    );
  }
}

class GenericErrorView extends StatelessWidget {
  const GenericErrorView({super.key, this.message, this.onRetry});
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(message ?? 'Something went wrong'),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ],
      ),
    );
  }
}
```

**Step 5:** Create barrel file `lib/components.dart`

```dart
library components;

export 'src/amount_chip.dart';
export 'src/loading_spinner.dart';
export 'src/error_views.dart';
```

**Step 6:** Run `flutter pub get` in `packages/components`

**Step 7:** Commit

```bash
git add packages/components && git commit -m "feat: add components package with generic widgets"
```

---

## Phase 2: Feature Packages

### Task 9: Create `packages/features/transactions`

**Files:**
- Create: `packages/features/transactions/pubspec.yaml`
- Create: `packages/features/transactions/lib/transactions.dart`
- Create: `packages/features/transactions/lib/state/transactions_notifier.dart`
- Create: `packages/features/transactions/lib/components/transaction_list_item.dart`
- Create: `packages/features/transactions/lib/screens/transactions_screen.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: transactions
description: Transactions feature
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../../../packages/common
  models:
    path: ../../../packages/models
  repository:
    path: ../../../packages/repository
  components:
    path: ../../../packages/components
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/state/transactions_notifier.dart`

```dart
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

  Future<void> add(Transaction t) async {
    final result = await ref.read(transactionsRepositoryProvider).add(t);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }

  Future<void> update(Transaction t) async {
    final result = await ref.read(transactionsRepositoryProvider).update(t);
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
```

**Step 3:** Create `lib/components/transaction_list_item.dart`

```dart
import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:models/models.dart';

class TransactionListItem extends StatelessWidget {
  const TransactionListItem({
    super.key,
    required this.transaction,
    this.onTap,
  });

  final Transaction transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.amount < 0;
    return ListTile(
      leading: CircleAvatar(
        child: Text(transaction.category.substring(0, 1).toUpperCase()),
      ),
      title: Text(transaction.description),
      subtitle: Text(transaction.category.capitalize()),
      trailing: AmountChip(
        amount: transaction.amount,
        isExpense: isExpense,
      ),
      onTap: onTap,
    );
  }
}
```

**Step 4:** Create `lib/screens/transactions_screen.dart`

```dart
import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/transaction_list_item.dart';
import '../state/transactions_notifier.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsState = ref.watch(transactionsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: switch (transactionsState) {
        AsyncData(:final value) => value.isEmpty
            ? const Center(child: Text('No transactions yet'))
            : RefreshIndicator(
                onRefresh: () => ref
                    .read(transactionsNotifierProvider.notifier)
                    .add, // placeholder — pull-to-refresh triggers sync
                child: ListView.builder(
                  itemCount: value.length,
                  itemBuilder: (context, index) => TransactionListItem(
                    transaction: value[index],
                  ),
                ),
              ),
        AsyncLoading() => const LoadingSpinner(),
        AsyncError(:final error) => switch (error) {
            NetworkError() => const NoConnectionView(),
            AuthError() => const SessionExpiredView(),
            _ => const GenericErrorView(),
          },
      },
    );
  }
}
```

**Step 5:** Create barrel file `lib/transactions.dart`

```dart
library transactions;

export 'state/transactions_notifier.dart';
export 'components/transaction_list_item.dart';
export 'screens/transactions_screen.dart';
```

**Step 6:** Run code generation

```bash
cd packages/features/transactions && flutter pub get && dart run build_runner build --delete-conflicting-outputs
```

**Step 7:** Commit

```bash
git add packages/features/transactions && git commit -m "feat: add transactions feature package"
```

---

### Task 10: Create `packages/features/accounts`

**Files:**
- Create: `packages/features/accounts/pubspec.yaml`
- Create: `packages/features/accounts/lib/accounts.dart`
- Create: `packages/features/accounts/lib/state/accounts_notifier.dart`
- Create: `packages/features/accounts/lib/components/account_summary_widget.dart`
- Create: `packages/features/accounts/lib/screens/accounts_screen.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: accounts
description: Accounts feature
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../../../packages/common
  models:
    path: ../../../packages/models
  repository:
    path: ../../../packages/repository
  components:
    path: ../../../packages/components
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/state/accounts_notifier.dart`

```dart
import 'package:common/common.dart';
import 'package:models/models.dart';
import 'package:repository/repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'accounts_notifier.g.dart';

@riverpod
class AccountsNotifier extends _$AccountsNotifier {
  @override
  Stream<List<Account>> build() {
    _triggerSync();
    return ref.watch(accountsRepositoryProvider).watchAll();
  }

  void _triggerSync() {
    ref.read(syncServiceProvider).syncAll();
  }

  Future<void> add(Account a) async {
    final result = await ref.read(accountsRepositoryProvider).add(a);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }
}
```

**Step 3:** Create `lib/components/account_summary_widget.dart`

```dart
import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:models/models.dart';

class AccountSummaryWidget extends StatelessWidget {
  const AccountSummaryWidget({super.key, required this.accounts});
  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final totalBalance =
        accounts.fold<double>(0, (sum, a) => sum + a.balance);

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Balance',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(
              totalBalance.toCurrency(),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text('${accounts.length} accounts',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
```

**Step 4:** Create `lib/screens/accounts_screen.dart`

```dart
import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/account_summary_widget.dart';
import '../state/accounts_notifier.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsState = ref.watch(accountsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: switch (accountsState) {
        AsyncData(:final value) => value.isEmpty
            ? const Center(child: Text('No accounts yet'))
            : ListView(
                children: [
                  AccountSummaryWidget(accounts: value),
                  ...value.map((a) => ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.account_balance),
                        ),
                        title: Text(a.name),
                        subtitle: Text(a.type.capitalize()),
                        trailing: Text(a.balance.toCurrency()),
                      )),
                ],
              ),
        AsyncLoading() => const LoadingSpinner(),
        AsyncError(:final error) => switch (error) {
            NetworkError() => const NoConnectionView(),
            AuthError() => const SessionExpiredView(),
            _ => const GenericErrorView(),
          },
      },
    );
  }
}
```

**Step 5:** Create barrel file `lib/accounts.dart`

```dart
library accounts;

export 'state/accounts_notifier.dart';
export 'components/account_summary_widget.dart';
export 'screens/accounts_screen.dart';
```

**Step 6:** Run code generation and commit

---

### Task 11: Create `packages/features/budgets`

**Files:**
- Create: `packages/features/budgets/pubspec.yaml`
- Create: `packages/features/budgets/lib/budgets.dart`
- Create: `packages/features/budgets/lib/state/budgets_notifier.dart`
- Create: `packages/features/budgets/lib/components/budget_progress_card.dart`
- Create: `packages/features/budgets/lib/screens/budgets_screen.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: budgets
description: Budgets feature
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../../../packages/common
  models:
    path: ../../../packages/models
  repository:
    path: ../../../packages/repository
  components:
    path: ../../../packages/components
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/state/budgets_notifier.dart`

```dart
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

  Future<void> add(Budget b) async {
    final result = await ref.read(budgetsRepositoryProvider).add(b);
    switch (result) {
      case Success():
        break;
      case Failure(:final error):
        state = AsyncError(error, StackTrace.current);
    }
  }
}
```

**Step 3:** Create `lib/components/budget_progress_card.dart`

```dart
import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:models/models.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({super.key, required this.budget});
  final Budget budget;

  @override
  Widget build(BuildContext context) {
    final progress = budget.limit > 0 ? (budget.spent / budget.limit) : 0.0;
    final isOverBudget = progress > 1.0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(budget.category.capitalize(),
                    style: Theme.of(context).textTheme.titleSmall),
                Text(
                  '${budget.spent.toCurrency()} / ${budget.limit.toCurrency()}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              color: isOverBudget ? Colors.red : null,
            ),
          ],
        ),
      ),
    );
  }
}
```

**Step 4:** Create `lib/screens/budgets_screen.dart`

```dart
import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/budget_progress_card.dart';
import '../state/budgets_notifier.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsState = ref.watch(budgetsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: switch (budgetsState) {
        AsyncData(:final value) => value.isEmpty
            ? const Center(child: Text('No budgets yet'))
            : ListView.builder(
                itemCount: value.length,
                itemBuilder: (context, index) =>
                    BudgetProgressCard(budget: value[index]),
              ),
        AsyncLoading() => const LoadingSpinner(),
        AsyncError(:final error) => switch (error) {
            NetworkError() => const NoConnectionView(),
            AuthError() => const SessionExpiredView(),
            _ => const GenericErrorView(),
          },
      },
    );
  }
}
```

**Step 5:** Create barrel file `lib/budgets.dart`

```dart
library budgets;

export 'state/budgets_notifier.dart';
export 'components/budget_progress_card.dart';
export 'screens/budgets_screen.dart';
```

**Step 6:** Run code generation and commit

---

### Task 12: Create `packages/features/analytics`

**Files:**
- Create: `packages/features/analytics/pubspec.yaml`
- Create: `packages/features/analytics/lib/analytics.dart`
- Create: `packages/features/analytics/lib/components/ai_insight_banner.dart`
- Create: `packages/features/analytics/lib/screens/analytics_screen.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: analytics
description: Analytics feature with AI insights
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../../../packages/common
  models:
    path: ../../../packages/models
  components:
    path: ../../../packages/components
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/components/ai_insight_banner.dart`

```dart
import 'package:flutter/material.dart';

class AIInsightBanner extends StatelessWidget {
  const AIInsightBanner({super.key, this.insight});
  final String? insight;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.auto_awesome,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                insight ?? 'AI insights will appear here after you add transactions.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

**Step 3:** Create `lib/screens/analytics_screen.dart`

```dart
import 'package:flutter/material.dart';

import '../components/ai_insight_banner.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: const SingleChildScrollView(
        child: Column(
          children: [
            AIInsightBanner(),
            // Charts and analytics widgets will be added here
          ],
        ),
      ),
    );
  }
}
```

**Step 4:** Create barrel file `lib/analytics.dart`

```dart
library analytics;

export 'components/ai_insight_banner.dart';
export 'screens/analytics_screen.dart';
```

**Step 5:** Run pub get and commit

---

### Task 13: Create `packages/features/settings`

**Files:**
- Create: `packages/features/settings/pubspec.yaml`
- Create: `packages/features/settings/lib/settings.dart`
- Create: `packages/features/settings/lib/screens/settings_screen.dart`

**Step 1:** Create pubspec.yaml

```yaml
name: settings
description: Settings feature
publish_to: none

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../../../packages/common
  local_storage:
    path: ../../../packages/local_storage
  components:
    path: ../../../packages/components
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  flutter:
    sdk: flutter

dev_dependencies:
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `lib/screens/settings_screen.dart`

```dart
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.palette),
            title: const Text('Theme'),
            subtitle: const Text('System default'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('About'),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}
```

**Step 3:** Create barrel file `lib/settings.dart`

```dart
library settings;

export 'screens/settings_screen.dart';
```

**Step 4:** Run pub get and commit

---

## Phase 3: App Shell + Routing

### Task 14: Wire up `app/` with all features

**Files:**
- Modify: `app/pubspec.yaml`
- Create: `app/lib/routing/router.dart`
- Create: `app/lib/shell/mobile_shell.dart`
- Create: `app/lib/shell/desktop_shell.dart`
- Create: `app/lib/shell/adaptive_shell.dart`
- Create: `app/lib/pages/dashboard_page.dart`
- Create: `app/lib/theme/app_theme.dart`
- Modify: `app/lib/main.dart`

**Step 1:** Update `app/pubspec.yaml`

```yaml
name: finvault_app
description: FinVault — personal finance tracking app
publish_to: none
version: 0.1.0+1

environment:
  sdk: ^3.11.1

dependencies:
  flutter:
    sdk: flutter
  common:
    path: ../packages/common
  models:
    path: ../packages/models
  api:
    path: ../packages/api
  repository:
    path: ../packages/repository
  local_storage:
    path: ../packages/local_storage
  components:
    path: ../packages/components
  transactions:
    path: ../packages/features/transactions
  accounts:
    path: ../packages/features/accounts
  budgets:
    path: ../packages/features/budgets
  analytics:
    path: ../packages/features/analytics
  settings:
    path: ../packages/features/settings
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  go_router: ^15.1.2
  supabase_flutter: ^2.9.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  build_runner: ^2.4.0
  riverpod_generator: ^2.6.3
  custom_lint:
  riverpod_lint:
```

**Step 2:** Create `app/lib/theme/app_theme.dart`

```dart
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static ThemeData light() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );
  }

  static ThemeData dark() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    );
  }
}
```

**Step 3:** Create `app/lib/shell/adaptive_shell.dart`

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'desktop_shell.dart';
import 'mobile_shell.dart';

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDesktopOrWeb = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;

    return isDesktopOrWeb
        ? DesktopShell(child: child)
        : MobileShell(child: child);
  }
}
```

**Step 4:** Create `app/lib/shell/mobile_shell.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MobileShell extends StatelessWidget {
  const MobileShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex(context),
        onDestinationSelected: (index) => _onTap(context, index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Transactions'),
          NavigationDestination(icon: Icon(Icons.account_balance), label: 'Accounts'),
          NavigationDestination(icon: Icon(Icons.pie_chart), label: 'Budgets'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/transactions')) return 1;
    if (location.startsWith('/accounts')) return 2;
    if (location.startsWith('/budgets')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/transactions');
      case 2:
        context.go('/accounts');
      case 3:
        context.go('/budgets');
      case 4:
        context.go('/settings');
    }
  }
}
```

**Step 5:** Create `app/lib/shell/desktop_shell.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DesktopShell extends StatelessWidget {
  const DesktopShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _currentIndex(context),
            onDestinationSelected: (index) => _onTap(context, index),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.receipt_long),
                label: Text('Transactions'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.account_balance),
                label: Text('Accounts'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.pie_chart),
                label: Text('Budgets'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings),
                label: Text('Settings'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: child),
        ],
      ),
    );
  }

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/transactions')) return 1;
    if (location.startsWith('/accounts')) return 2;
    if (location.startsWith('/budgets')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/transactions');
      case 2:
        context.go('/accounts');
      case 3:
        context.go('/budgets');
      case 4:
        context.go('/settings');
    }
  }
}
```

**Step 6:** Create `app/lib/routing/router.dart`

```dart
import 'package:accounts/accounts.dart';
import 'package:budgets/budgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:settings/settings.dart';
import 'package:transactions/transactions.dart';

import '../pages/dashboard_page.dart';
import '../shell/adaptive_shell.dart';

part 'router.g.dart';

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => AdaptiveShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/transactions',
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: '/accounts',
            builder: (context, state) => const AccountsScreen(),
          ),
          GoRoute(
            path: '/budgets',
            builder: (context, state) => const BudgetsScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
}
```

**Step 7:** Create `app/lib/pages/dashboard_page.dart`

```dart
import 'package:accounts/accounts.dart';
import 'package:analytics/analytics.dart';
import 'package:budgets/budgets.dart';
import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:transactions/transactions.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsState = ref.watch(accountsNotifierProvider);
    final transactionsState = ref.watch(transactionsNotifierProvider);
    final budgetsState = ref.watch(budgetsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('FinVault')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Account summary
            switch (accountsState) {
              AsyncData(:final value) =>
                AccountSummaryWidget(accounts: value),
              AsyncLoading() => const SizedBox(
                  height: 100, child: LoadingSpinner()),
              _ => const SizedBox.shrink(),
            },

            const AIInsightBanner(),

            // Recent transactions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            switch (transactionsState) {
              AsyncData(:final value) => Column(
                  children: value
                      .take(5)
                      .map((t) => TransactionListItem(transaction: t))
                      .toList(),
                ),
              AsyncLoading() => const SizedBox(
                  height: 200, child: LoadingSpinner()),
              _ => const SizedBox.shrink(),
            },

            // Budget progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Budget Progress',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            switch (budgetsState) {
              AsyncData(:final value) => Column(
                  children: value
                      .map((b) => BudgetProgressCard(budget: b))
                      .toList(),
                ),
              AsyncLoading() => const SizedBox(
                  height: 100, child: LoadingSpinner()),
              _ => const SizedBox.shrink(),
            },
          ],
        ),
      ),
    );
  }
}
```

**Step 8:** Update `app/lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/router.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: FinVaultApp()));
}

class FinVaultApp extends ConsumerWidget {
  const FinVaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'FinVault',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: router,
    );
  }
}
```

**Step 9:** Run code generation and pub get

```bash
cd app && flutter pub get && dart run build_runner build --delete-conflicting-outputs
```

**Step 10:** Commit

```bash
git add app && git commit -m "feat: wire up app shell with routing, adaptive layout, dashboard"
```

---

## Phase 4: Backend + Config

### Task 15: Create `backend/` (Dart Frog)

**Step 1:** Initialize Dart Frog project

```bash
cd D:/Projects/FinVault && dart_frog create backend
```

**Step 2:** Add routes `routes/analyze/index.dart` and `routes/import/index.dart`

(Placeholder handlers returning 200 OK — AI service integration comes later)

**Step 3:** Update `backend/pubspec.yaml` to depend on `common` and `models`

**Step 4:** Commit

---

### Task 16: Create config files

**Files:**
- Create: `config/dev.json`
- Create: `config/prod.json`

**Step 1:** Create `config/dev.json`

```json
{
  "FLAVOR": "dev",
  "SUPABASE_URL": "http://localhost:8000",
  "SUPABASE_ANON_KEY": "your-local-anon-key",
  "DART_FROG_URL": "http://localhost:8080"
}
```

**Step 2:** Create `config/prod.json`

```json
{
  "FLAVOR": "prod",
  "SUPABASE_URL": "https://your-supabase-url.com",
  "SUPABASE_ANON_KEY": "your-prod-anon-key",
  "DART_FROG_URL": "https://your-dart-frog-url.com"
}
```

**Step 3:** Ensure both are gitignored (already in root `.gitignore`)

---

### Task 17: Bootstrap with Melos

**Step 1:** Run `melos bootstrap` from project root

```bash
cd D:/Projects/FinVault && melos bootstrap
```

**Step 2:** Run code generation across all packages

```bash
melos run generate
```

**Step 3:** Verify analyze passes

```bash
melos run analyze
```

**Step 4:** Final commit

```bash
git add -A && git commit -m "chore: bootstrap monorepo with melos, run initial codegen"
```

---

## Summary

| Phase | Tasks | What it builds |
|-------|-------|----------------|
| 1 | 1-8 | Monorepo scaffold, common, models, api, local_storage, repository, components |
| 2 | 9-13 | Feature packages: transactions, accounts, budgets, analytics, settings |
| 3 | 14 | App shell with routing, adaptive layout, dashboard composition |
| 4 | 15-17 | Backend, config, melos bootstrap + codegen |
