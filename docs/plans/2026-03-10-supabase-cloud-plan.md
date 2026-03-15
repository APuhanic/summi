# Supabase Cloud Integration — Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Connect Summi to Supabase Cloud for email/password auth and data CRUD, with online-first caching through Drift.

**Architecture:** Flutter talks directly to Supabase Cloud for auth and data. The `api` package wraps both the Supabase SDK (data CRUD) and Dio (Dart Frog backend calls). Repository reads from Drift cache, writes to Supabase first. Online-first — Supabase is source of truth.

**Tech Stack:** supabase_flutter ^2.9.0, Drift ^2.25.0, Freezed, Riverpod 3.x codegen, Dart Frog

**Spec:** `docs/plans/2026-03-10-supabase-cloud-integration.md`

---

## Chunk 1: Supabase Cloud + Models

### Task 1: Supabase Cloud — Create Tables and RLS

> **Context:** Set up the Supabase database schema via the SQL Editor in the Supabase Dashboard. This is a manual step — the user runs these SQL statements.

**Files:**
- Reference: `docs/plans/2026-03-10-supabase-cloud-integration.md` (schema section)

- [ ] **Step 1: Run table creation SQL in Supabase Dashboard → SQL Editor**

Open the Supabase Dashboard for your project, go to SQL Editor, and run:

```sql
-- accounts (create first since transactions references it)
create table public.accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  name text not null,
  type text not null,
  balance float8 not null default 0,
  institution text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- categories
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  name text not null,
  icon text,
  color text
);

-- transactions
create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  amount float8 not null,
  category text not null,
  date timestamptz not null,
  description text not null,
  account_id uuid references public.accounts(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- budgets
create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null,
  category text not null,
  "limit" float8 not null,
  spent float8 not null default 0,
  start_date timestamptz not null,
  end_date timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
```

Expected: 4 tables appear in Table Editor.

- [ ] **Step 2: Run RLS policies SQL**

```sql
-- Enable RLS on all tables
alter table public.accounts enable row level security;
alter table public.categories enable row level security;
alter table public.transactions enable row level security;
alter table public.budgets enable row level security;

-- accounts policies
create policy "Users see own accounts" on public.accounts
  for select using (auth.uid() = user_id);
create policy "Users insert own accounts" on public.accounts
  for insert with check (auth.uid() = user_id);
create policy "Users update own accounts" on public.accounts
  for update using (auth.uid() = user_id);
create policy "Users delete own accounts" on public.accounts
  for delete using (auth.uid() = user_id);

-- categories policies
create policy "Users see own categories" on public.categories
  for select using (auth.uid() = user_id);
create policy "Users insert own categories" on public.categories
  for insert with check (auth.uid() = user_id);
create policy "Users update own categories" on public.categories
  for update using (auth.uid() = user_id);
create policy "Users delete own categories" on public.categories
  for delete using (auth.uid() = user_id);

-- transactions policies
create policy "Users see own transactions" on public.transactions
  for select using (auth.uid() = user_id);
create policy "Users insert own transactions" on public.transactions
  for insert with check (auth.uid() = user_id);
create policy "Users update own transactions" on public.transactions
  for update using (auth.uid() = user_id);
create policy "Users delete own transactions" on public.transactions
  for delete using (auth.uid() = user_id);

-- budgets policies
create policy "Users see own budgets" on public.budgets
  for select using (auth.uid() = user_id);
create policy "Users insert own budgets" on public.budgets
  for insert with check (auth.uid() = user_id);
create policy "Users update own budgets" on public.budgets
  for update using (auth.uid() = user_id);
create policy "Users delete own budgets" on public.budgets
  for delete using (auth.uid() = user_id);
```

Expected: RLS enabled, 4 policies per table visible in Authentication → Policies.

- [ ] **Step 3: Run auto-updated_at trigger SQL**

```sql
create or replace function public.update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_updated_at before update on public.accounts
  for each row execute function public.update_updated_at();

create trigger set_updated_at before update on public.transactions
  for each row execute function public.update_updated_at();

create trigger set_updated_at before update on public.budgets
  for each row execute function public.update_updated_at();
```

Expected: Triggers visible in Database → Triggers.

- [ ] **Step 4: Enable email auth**

Go to Authentication → Providers → Email and ensure it is enabled (it is by default). Disable "Confirm email" for local dev convenience — you can re-enable it later.

- [ ] **Step 5: Note your project credentials**

Go to Settings → API. Copy:
- **Project URL** (e.g. `https://abcdefgh.supabase.co`)
- **anon public key** (starts with `eyJ...`)
- **JWT Secret** (under "JWT Settings" — needed for Dart Frog backend later)

---

### Task 2: Models — Add userId and Configure Snake Case JSON

> **Context:** Supabase uses snake_case column names (`user_id`, `account_id`, `start_date`). Dart models use camelCase. We need `@JsonKey` annotations for fields where names differ, and add `userId` to all models.

**Files:**
- Modify: `packages/models/lib/src/transaction.dart`
- Modify: `packages/models/lib/src/account.dart`
- Modify: `packages/models/lib/src/budget.dart`
- Modify: `packages/models/lib/src/category.dart`

- [ ] **Step 1: Update `packages/models/lib/src/transaction.dart`**

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'transaction.freezed.dart';
part 'transaction.g.dart';

@JsonSerializable(includeIfNull: false)
@freezed
abstract class Transaction with _$Transaction {
  const factory Transaction({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required double amount,
    required String category,
    required DateTime date,
    required String description,
    @JsonKey(name: 'account_id') String? accountId,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    @JsonKey(name: 'updated_at') DateTime? updatedAt,
  }) = _Transaction;

  factory Transaction.fromJson(Map<String, dynamic> json) =>
      _$TransactionFromJson(json);
}
```

- [ ] **Step 2: Update `packages/models/lib/src/account.dart`**

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'account.freezed.dart';
part 'account.g.dart';

@JsonSerializable(includeIfNull: false)
@freezed
abstract class Account with _$Account {
  const factory Account({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String name,
    required String type,
    required double balance,
    String? institution,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    @JsonKey(name: 'updated_at') DateTime? updatedAt,
  }) = _Account;

  factory Account.fromJson(Map<String, dynamic> json) =>
      _$AccountFromJson(json);
}
```

- [ ] **Step 3: Update `packages/models/lib/src/budget.dart`**

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'budget.freezed.dart';
part 'budget.g.dart';

@JsonSerializable(includeIfNull: false)
@freezed
abstract class Budget with _$Budget {
  const factory Budget({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String category,
    required double limit,
    required double spent,
    @JsonKey(name: 'start_date') required DateTime startDate,
    @JsonKey(name: 'end_date') required DateTime endDate,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    @JsonKey(name: 'updated_at') DateTime? updatedAt,
  }) = _Budget;

  factory Budget.fromJson(Map<String, dynamic> json) =>
      _$BudgetFromJson(json);
}
```

- [ ] **Step 4: Update `packages/models/lib/src/category.dart`**

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';
part 'category.g.dart';

@JsonSerializable(includeIfNull: false)
@freezed
abstract class Category with _$Category {
  const factory Category({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String name,
    String? icon,
    String? color,
  }) = _Category;

  factory Category.fromJson(Map<String, dynamic> json) =>
      _$CategoryFromJson(json);
}
```

- [ ] **Step 5: Run codegen for models**

```bash
cd packages/models && dart run build_runner build --delete-conflicting-outputs
```

Expected: `*.freezed.dart` and `*.g.dart` files regenerated with `userId` field and `@JsonKey` mappings.

- [ ] **Step 6: Commit**

```bash
git add packages/models/
git commit -m "feat(models): add userId field and snake_case JSON keys for Supabase"
```

---

### Task 3: Local Storage — Add userId to Drift Tables

> **Context:** Drift tables need a `userId` column to match the models. Schema version bumps from 1 to 2 with a migration that adds the column. DAOs need updated `_toModel` and `_toCompanion` methods.

**Files:**
- Modify: `packages/local_storage/lib/src/drift/tables.dart`
- Modify: `packages/local_storage/lib/src/drift/database.dart`
- Modify: `packages/local_storage/lib/src/drift/daos/transactions_dao.dart`
- Modify: `packages/local_storage/lib/src/drift/daos/accounts_dao.dart`
- Modify: `packages/local_storage/lib/src/drift/daos/budgets_dao.dart`

- [ ] **Step 1: Add userId column to all Drift tables**

In `packages/local_storage/lib/src/drift/tables.dart`, add `userId` to each table:

```dart
import 'package:drift/drift.dart';

class TransactionEntries extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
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
  TextColumn get userId => text()();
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
  TextColumn get userId => text()();
  TextColumn get category => text()();
  RealColumn get budgetLimit => real()();
  RealColumn get spent => real()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
```

- [ ] **Step 2: Add migration in database.dart**

Update `packages/local_storage/lib/src/drift/database.dart`:

```dart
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
```

- [ ] **Step 3: Update TransactionsDao**

In `packages/local_storage/lib/src/drift/daos/transactions_dao.dart`, add `userId` to `_toModel` and `_toCompanion`:

```dart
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
```

- [ ] **Step 4: Update AccountsDao**

In `packages/local_storage/lib/src/drift/daos/accounts_dao.dart`:

```dart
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
```

- [ ] **Step 5: Update BudgetsDao**

In `packages/local_storage/lib/src/drift/daos/budgets_dao.dart`:

```dart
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
```

- [ ] **Step 6: Run codegen for local_storage**

```bash
cd packages/local_storage && dart run build_runner build --delete-conflicting-outputs
```

Expected: `database.g.dart`, DAO `.g.dart` files regenerated.

- [ ] **Step 7: Commit**

```bash
git add packages/local_storage/
git commit -m "feat(local_storage): add userId to Drift tables with migration v2"
```

---

## Chunk 2: API Restructure

### Task 4: API — Restructure Into supabase/ and backend/ Subdirs

> **Context:** The `api` package currently has all files flat in `src/`. We split into `supabase/` (data CRUD via Supabase SDK) and `backend/` (Dart Frog calls via Dio). The existing Dio-based API files move to `backend/`. New Supabase API classes go in `supabase/`.

**Files:**
- Move: `packages/api/lib/src/api_client.dart` → `packages/api/lib/src/backend/api_client.dart`
- Move: `packages/api/lib/src/api_endpoints.dart` → `packages/api/lib/src/backend/api_endpoints.dart`
- Move: `packages/api/lib/src/dio_provider.dart` → `packages/api/lib/src/backend/dio_provider.dart`
- Move: `packages/api/lib/src/auth_interceptor.dart` → `packages/api/lib/src/backend/auth_interceptor.dart`
- Delete: `packages/api/lib/src/transactions_api.dart` (replaced by Supabase version)
- Delete: `packages/api/lib/src/accounts_api.dart` (replaced by Supabase version)
- Delete: `packages/api/lib/src/budgets_api.dart` (replaced by Supabase version)
- Create: `packages/api/lib/src/supabase/supabase_provider.dart`
- Create: `packages/api/lib/src/supabase/transactions_api.dart`
- Create: `packages/api/lib/src/supabase/accounts_api.dart`
- Create: `packages/api/lib/src/supabase/budgets_api.dart`
- Create: `packages/api/lib/src/supabase/categories_api.dart`
- Modify: `packages/api/lib/api.dart` (barrel file)

- [ ] **Step 1: Create backend/ subdir and move existing Dio files**

```bash
mkdir -p packages/api/lib/src/backend
git mv packages/api/lib/src/api_client.dart packages/api/lib/src/backend/api_client.dart
git mv packages/api/lib/src/api_endpoints.dart packages/api/lib/src/backend/api_endpoints.dart
git mv packages/api/lib/src/dio_provider.dart packages/api/lib/src/backend/dio_provider.dart
git mv packages/api/lib/src/auth_interceptor.dart packages/api/lib/src/backend/auth_interceptor.dart
```

- [ ] **Step 2: Fix imports in moved backend files**

In `packages/api/lib/src/backend/dio_provider.dart`, update imports:
```dart
import 'package:common/common.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'api_client.dart';
import 'auth_interceptor.dart';

part 'dio_provider.g.dart';
// ... rest unchanged
```

No other import changes needed — `api_client.dart`, `api_endpoints.dart`, and `auth_interceptor.dart` don't import sibling files from the old flat structure.

- [ ] **Step 3: Delete old Dio-based API classes**

```bash
git rm packages/api/lib/src/transactions_api.dart
git rm packages/api/lib/src/accounts_api.dart
git rm packages/api/lib/src/budgets_api.dart
```

These are replaced by Supabase versions in the next steps.

- [ ] **Step 4: Create `packages/api/lib/src/supabase/supabase_provider.dart`**

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'supabase_provider.g.dart';

@Riverpod(keepAlive: true)
SupabaseClient supabaseClient(Ref ref) {
  return Supabase.instance.client;
}
```

- [ ] **Step 5: Create `packages/api/lib/src/supabase/transactions_api.dart`**

```dart
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_provider.dart';

part 'transactions_api.g.dart';

@Riverpod(keepAlive: true)
TransactionsApi transactionsApi(Ref ref) {
  return TransactionsApi(ref.watch(supabaseClientProvider));
}

class TransactionsApi {
  const TransactionsApi(this._client);
  final SupabaseClient _client;

  static const _table = 'transactions';

  Future<List<Transaction>> fetchAll({String? updatedAfter}) async {
    var query = _client.from(_table).select();
    if (updatedAfter != null) {
      query = query.gte('updated_at', updatedAfter);
    }
    final data = await query.order('date', ascending: false);
    return data.map((json) => Transaction.fromJson(json)).toList();
  }

  Future<Transaction> insert(Transaction transaction) async {
    final data = await _client
        .from(_table)
        .insert(transaction.toJson()..remove('id'))
        .select()
        .single();
    return Transaction.fromJson(data);
  }

  Future<Transaction> update(Transaction transaction) async {
    final data = await _client
        .from(_table)
        .update(transaction.toJson()..remove('id')..remove('user_id'))
        .eq('id', transaction.id)
        .select()
        .single();
    return Transaction.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
```

Note: On `insert`, we remove `id` so Supabase generates a UUID. On `update`, we also remove `user_id` since RLS handles ownership and it shouldn't be changed. The `insert` and `update` methods return the server-generated row so the caller gets the real `id`, `created_at`, `updated_at`.

**Important — userId population:** The caller (feature notifier) must set `userId` on the model before calling repository `add()`. Get it from `Supabase.instance.client.auth.currentUser!.id` or from the `Authenticated` auth state. The RLS `insert` policy will reject the row if `user_id` doesn't match `auth.uid()`.

- [ ] **Step 6: Create `packages/api/lib/src/supabase/accounts_api.dart`**

```dart
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_provider.dart';

part 'accounts_api.g.dart';

@Riverpod(keepAlive: true)
AccountsApi accountsApi(Ref ref) {
  return AccountsApi(ref.watch(supabaseClientProvider));
}

class AccountsApi {
  const AccountsApi(this._client);
  final SupabaseClient _client;

  static const _table = 'accounts';

  Future<List<Account>> fetchAll({String? updatedAfter}) async {
    var query = _client.from(_table).select();
    if (updatedAfter != null) {
      query = query.gte('updated_at', updatedAfter);
    }
    final data = await query.order('name');
    return data.map((json) => Account.fromJson(json)).toList();
  }

  Future<Account> insert(Account account) async {
    final data = await _client
        .from(_table)
        .insert(account.toJson()..remove('id'))
        .select()
        .single();
    return Account.fromJson(data);
  }

  Future<Account> update(Account account) async {
    final data = await _client
        .from(_table)
        .update(account.toJson()..remove('id')..remove('user_id'))
        .eq('id', account.id)
        .select()
        .single();
    return Account.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
```

- [ ] **Step 7: Create `packages/api/lib/src/supabase/budgets_api.dart`**

```dart
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_provider.dart';

part 'budgets_api.g.dart';

@Riverpod(keepAlive: true)
BudgetsApi budgetsApi(Ref ref) {
  return BudgetsApi(ref.watch(supabaseClientProvider));
}

class BudgetsApi {
  const BudgetsApi(this._client);
  final SupabaseClient _client;

  static const _table = 'budgets';

  Future<List<Budget>> fetchAll({String? updatedAfter}) async {
    var query = _client.from(_table).select();
    if (updatedAfter != null) {
      query = query.gte('updated_at', updatedAfter);
    }
    final data = await query;
    return data.map((json) => Budget.fromJson(json)).toList();
  }

  Future<Budget> insert(Budget budget) async {
    final data = await _client
        .from(_table)
        .insert(budget.toJson()..remove('id'))
        .select()
        .single();
    return Budget.fromJson(data);
  }

  Future<Budget> update(Budget budget) async {
    final data = await _client
        .from(_table)
        .update(budget.toJson()..remove('id')..remove('user_id'))
        .eq('id', budget.id)
        .select()
        .single();
    return Budget.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
```

- [ ] **Step 8: Create `packages/api/lib/src/supabase/categories_api.dart`**

```dart
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_provider.dart';

part 'categories_api.g.dart';

@Riverpod(keepAlive: true)
CategoriesApi categoriesApi(Ref ref) {
  return CategoriesApi(ref.watch(supabaseClientProvider));
}

class CategoriesApi {
  const CategoriesApi(this._client);
  final SupabaseClient _client;

  static const _table = 'categories';

  Future<List<Category>> fetchAll() async {
    final data = await _client.from(_table).select().order('name');
    return data.map((json) => Category.fromJson(json)).toList();
  }

  Future<Category> insert(Category category) async {
    final data = await _client
        .from(_table)
        .insert(category.toJson()..remove('id'))
        .select()
        .single();
    return Category.fromJson(data);
  }

  Future<Category> update(Category category) async {
    final data = await _client
        .from(_table)
        .update(category.toJson()..remove('id')..remove('user_id'))
        .eq('id', category.id)
        .select()
        .single();
    return Category.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
```

Note: Categories are lightweight and fetched live from Supabase — no Drift table, DAO, or repository needed for now. If offline caching becomes necessary later, add them following the same pattern as transactions/accounts/budgets.

- [ ] **Step 9: Update barrel file `packages/api/lib/api.dart`**

```dart
// Supabase data sources
export 'src/supabase/supabase_provider.dart';
export 'src/supabase/transactions_api.dart';
export 'src/supabase/accounts_api.dart';
export 'src/supabase/budgets_api.dart';
export 'src/supabase/categories_api.dart';

// Dart Frog backend
export 'src/backend/api_client.dart';
export 'src/backend/api_endpoints.dart';
export 'src/backend/auth_interceptor.dart';
export 'src/backend/dio_provider.dart';
```

- [ ] **Step 10: Run codegen for api**

```bash
cd packages/api && dart run build_runner build --delete-conflicting-outputs
```

Expected: `.g.dart` files generated for all new providers. Old `.g.dart` files in `src/` (from deleted files) should be manually removed if they linger:

```bash
rm -f packages/api/lib/src/transactions_api.g.dart
rm -f packages/api/lib/src/accounts_api.g.dart
rm -f packages/api/lib/src/budgets_api.g.dart
rm -f packages/api/lib/src/dio_provider.g.dart
```

- [ ] **Step 11: Commit**

```bash
git add packages/api/
git commit -m "feat(api): restructure into supabase/ and backend/ subdirs"
```

---

## Chunk 3: Repository + Auth + Config

### Task 5: Repository — Switch to Supabase API Classes

> **Context:** Repository classes currently catch `DioException`. With Supabase SDK, errors are `PostgrestException`. The API method signatures also changed — `insert`/`update` now return the model (with server-generated fields).

**Files:**
- Modify: `packages/repository/lib/src/transactions_repository.dart`
- Modify: `packages/repository/lib/src/accounts_repository.dart`
- Modify: `packages/repository/lib/src/budgets_repository.dart`
- Modify: `packages/repository/pubspec.yaml`

- [ ] **Step 1: Add supabase_flutter dependency to repository pubspec**

In `packages/repository/pubspec.yaml`, replace `dio` with `supabase_flutter`:

```yaml
dependencies:
  api:
    path: ../api
  common:
    path: ../common
  flutter:
    sdk: flutter
  flutter_riverpod: ^3.0.0
  local_storage:
    path: ../local_storage
  models:
    path: ../models
  riverpod_annotation: ^3.0.0
  supabase_flutter: ^2.9.0
```

- [ ] **Step 2: Update `packages/repository/lib/src/transactions_repository.dart`**

```dart
import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Transactions sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Transactions sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Transaction transaction) async {
    try {
      final created = await api.insert(transaction);
      await db.transactionsDao.upsertAll([created]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Add transaction failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Add transaction unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> update(Transaction transaction) async {
    try {
      final updated = await api.update(transaction);
      await db.transactionsDao.upsertAll([updated]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Update transaction failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Update transaction unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      await db.transactionsDao.deleteById(id);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Delete transaction failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Delete transaction unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
```

- [ ] **Step 3: Update `packages/repository/lib/src/accounts_repository.dart`**

```dart
import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Accounts sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Accounts sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Account account) async {
    try {
      final created = await api.insert(account);
      await db.accountsDao.upsertAll([created]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Add account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Add account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> update(Account account) async {
    try {
      final updated = await api.update(account);
      await db.accountsDao.upsertAll([updated]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Update account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Update account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      // Note: AccountsDao currently lacks deleteById — add if needed
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Delete account failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Delete account unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
```

- [ ] **Step 4: Update `packages/repository/lib/src/budgets_repository.dart`**

```dart
import 'package:api/api.dart';
import 'package:common/common.dart';
import 'package:local_storage/local_storage.dart';
import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Budgets sync failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Budgets sync unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> add(Budget budget) async {
    try {
      final created = await api.insert(budget);
      await db.budgetsDao.upsertAll([created]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Add budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Add budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> update(Budget budget) async {
    try {
      final updated = await api.update(budget);
      await db.budgetsDao.upsertAll([updated]);
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Update budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Update budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }

  Future<Result<void>> delete(String id) async {
    try {
      await api.delete(id);
      // Note: BudgetsDao currently lacks deleteById — add if needed
      return const Success(null);
    } on PostgrestException catch (error, stackTrace) {
      logger.e('Delete budget failed', error: error, stackTrace: stackTrace);
      return Failure(NetworkError(error.message));
    } catch (error, stackTrace) {
      logger.e('Delete budget unknown error', error: error, stackTrace: stackTrace);
      return Failure(UnknownError(error));
    }
  }
}
```

- [ ] **Step 5: Run codegen for repository**

```bash
cd packages/repository && dart run build_runner build --delete-conflicting-outputs
```

- [ ] **Step 6: Commit**

```bash
git add packages/repository/
git commit -m "feat(repository): switch from Dio to Supabase API classes"
```

---

### Task 6: Auth — Email/Password Sign-In

> **Context:** Replace Google OAuth with email/password. Keep the `onAuthStateChange` stream, sealed `AuthState`, and GoRouter redirect pattern. Add `signUp` method alongside `signIn`.

**Files:**
- Modify: `packages/features/auth/lib/state/auth_provider.dart`
- Modify: `packages/features/auth/lib/screens/login_screen.dart`
- Modify: `packages/features/auth/pubspec.yaml` (update description)

- [ ] **Step 1: Update `packages/features/auth/lib/state/auth_provider.dart`**

Replace `signInWithGoogle` with email/password methods:

```dart
import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'auth_provider.g.dart';

sealed class AuthState {
  const AuthState();
}

final class Authenticated extends AuthState {
  const Authenticated(this.session);
  final Session session;

  String get userId => session.user.id;
  String get accessToken => session.accessToken;
}

final class Unauthenticated extends AuthState {
  const Unauthenticated();
}

@Riverpod(keepAlive: true)
class AuthNotifier extends _$AuthNotifier {
  StreamSubscription<AuthState>? _subscription;

  @override
  AuthState build() {
    final supabase = Supabase.instance.client;
    final currentSession = supabase.auth.currentSession;

    _subscription = supabase.auth.onAuthStateChange.map((data) {
      final session = data.session;
      if (session != null) {
        return Authenticated(session) as AuthState;
      }
      return const Unauthenticated();
    }).listen(
      (authState) {
        state = authState;
      },
      onError: (Object error, StackTrace stack) {
        state = const Unauthenticated();
      },
    );

    ref.onDispose(() => _subscription?.cancel());

    if (currentSession != null) {
      return Authenticated(currentSession);
    }
    return const Unauthenticated();
  }

  Future<void> signIn({required String email, required String password}) async {
    await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signUp({required String email, required String password}) async {
    await Supabase.instance.client.auth.signUp(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
  }
}
```

- [ ] **Step 2: Update `packages/features/auth/lib/screens/login_screen.dart`**

Replace Google sign-in button with email/password form:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final notifier = ref.read(authProvider.notifier);
      if (_isSignUp) {
        await notifier.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await notifier.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Something went wrong: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_balance_wallet,
                  size: 80,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  'Summi',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Personal finance tracking',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 48),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }
                    if (!value.contains('@')) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outlined),
                  ),
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() => _isSignUp = !_isSignUp),
                  child: Text(
                    _isSignUp
                        ? 'Already have an account? Sign In'
                        : 'New here? Create Account',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Run codegen for auth**

```bash
cd packages/features/auth && dart run build_runner build --delete-conflicting-outputs
```

- [ ] **Step 4: Commit**

```bash
git add packages/features/auth/
git commit -m "feat(auth): switch from Google OAuth to email/password sign-in"
```

---

### Task 7: Config — Update dev.json With Real Supabase Credentials

> **Context:** Update the dev config file with the real Supabase Cloud project URL and anon key from Task 1 Step 5. This file is in `.gitignore` so credentials stay local.

**Files:**
- Modify: `config/dev.json`

- [ ] **Step 1: Update `config/dev.json`**

Replace with your actual values from the Supabase Dashboard (Settings → API):

```json
{
  "FLAVOR": "dev",
  "SUPABASE_URL": "https://<your-project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<your-anon-key>",
  "DART_FROG_URL": "http://localhost:8080"
}
```

- [ ] **Step 2: Verify the config is gitignored**

```bash
git status config/dev.json
```

Expected: File should NOT appear in git status (it's in `.gitignore` under `config/`).

---

### Task 8: Build and Verify

> **Context:** Run codegen across all packages in dependency order, then verify the app builds.

**Files:** None (build verification only)

- [ ] **Step 1: Run codegen across all packages**

```bash
dart pub global run melos run generate --no-select
```

If that fails on specific packages, run them individually in order:
```bash
cd packages/models && dart run build_runner build --delete-conflicting-outputs
cd packages/local_storage && dart run build_runner build --delete-conflicting-outputs
cd packages/api && dart run build_runner build --delete-conflicting-outputs
cd packages/repository && dart run build_runner build --delete-conflicting-outputs
cd packages/features/auth && dart run build_runner build --delete-conflicting-outputs
```

- [ ] **Step 2: Verify Flutter analyze passes**

```bash
dart pub global run melos run analyze --no-select
```

Or if no melos script:
```bash
cd app && flutter analyze
```

Fix any analysis errors before proceeding.

- [ ] **Step 3: Run the app**

```bash
cd app && flutter run --dart-define-from-file=../config/dev.json
```

Expected:
- App launches to login screen with email/password form
- Can create account (sign up) with email + password
- After sign-up, redirects to dashboard
- Can sign out from settings

- [ ] **Step 4: Verify data round-trip**

After signing in:
1. Check Supabase Dashboard → Authentication → Users — your user should appear
2. Try adding a transaction/account through the app UI (if screens support adding)
3. Check Supabase Dashboard → Table Editor → transactions/accounts — rows should appear with your `user_id`

- [ ] **Step 5: Commit all remaining changes**

```bash
git add -A
git commit -m "feat: complete Supabase Cloud integration with email auth"
```
