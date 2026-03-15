# Supabase Cloud Integration — Design Spec

**Goal:** Connect Summi to Supabase Cloud for auth (email/password) and data CRUD (transactions, accounts, budgets, categories), with online-first strategy and Drift as read cache.

---

## Architecture

```
Auth:   Flutter ←→ Supabase Cloud (email/password, sessions)
Data:   Flutter ←→ api pkg (Supabase SDK) ←→ Supabase Cloud (PostgREST + RLS)
Cache:  repository reads from Drift, syncs from Supabase
Smart:  Flutter ←→ api pkg (Dio) ←→ Dart Frog backend (AI, CSV import)
```

**Online-first:** Supabase is source of truth. Drift caches reads for speed. Writes go to Supabase first, then update local cache on success.

---

## Supabase Cloud Setup

### Database Schema

All tables include `user_id uuid references auth.users(id)` for RLS.

**transactions**
| Column | Type | Notes |
|--------|------|-------|
| id | uuid PK | default gen_random_uuid() |
| user_id | uuid FK | auth.users(id), not null |
| amount | float8 | not null |
| category | text | not null |
| date | timestamptz | not null |
| description | text | not null |
| account_id | uuid | nullable, FK to accounts |
| created_at | timestamptz | default now() |
| updated_at | timestamptz | default now() |

**accounts**
| Column | Type | Notes |
|--------|------|-------|
| id | uuid PK | default gen_random_uuid() |
| user_id | uuid FK | not null |
| name | text | not null |
| type | text | not null |
| balance | float8 | not null |
| institution | text | nullable |
| created_at | timestamptz | default now() |
| updated_at | timestamptz | default now() |

**budgets**
| Column | Type | Notes |
|--------|------|-------|
| id | uuid PK | default gen_random_uuid() |
| user_id | uuid FK | not null |
| category | text | not null |
| limit | float8 | not null |
| spent | float8 | not null, default 0 |
| start_date | timestamptz | not null |
| end_date | timestamptz | not null |
| created_at | timestamptz | default now() |
| updated_at | timestamptz | default now() |

**categories**
| Column | Type | Notes |
|--------|------|-------|
| id | uuid PK | default gen_random_uuid() |
| user_id | uuid FK | not null |
| name | text | not null |
| icon | text | nullable |
| color | text | nullable |

### Row Level Security

All tables get the same policy pattern:
```sql
alter table <table> enable row level security;

create policy "Users see own data" on <table>
  for select using (auth.uid() = user_id);

create policy "Users insert own data" on <table>
  for insert with check (auth.uid() = user_id);

create policy "Users update own data" on <table>
  for update using (auth.uid() = user_id);

create policy "Users delete own data" on <table>
  for delete using (auth.uid() = user_id);
```

### Auto-updated `updated_at`

```sql
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;
```
Applied as a trigger on transactions, accounts, budgets.

---

## Package Changes

### Models (`packages/models`)

Add `userId` field to Transaction, Account, Budget:
```dart
@freezed
class Transaction with _$Transaction {
  const factory Transaction({
    required String id,
    required String userId,  // ← new
    required double amount,
    ...
  }) = _Transaction;
}
```

Category gets `userId` too.

### API (`packages/api`)

Restructure `src/` into two subdirs:

```
api/lib/src/
  supabase/
    supabase_provider.dart      ← SupabaseClient Riverpod provider
    transactions_api.dart       ← Supabase CRUD for transactions
    accounts_api.dart           ← Supabase CRUD for accounts
    budgets_api.dart            ← Supabase CRUD for budgets
    categories_api.dart         ← Supabase CRUD for categories
  backend/
    dio_provider.dart           ← existing Dio setup (for Dart Frog)
    api_client.dart             ← existing generic Dio wrapper
    api_endpoints.dart          ← existing endpoint constants
    auth_interceptor.dart       ← existing JWT interceptor
```

Supabase API classes use `SupabaseClient` from `supabase_flutter`:
```dart
class TransactionsSupabaseApi {
  final SupabaseClient _client;

  Future<List<Transaction>> fetchAll({DateTime? updatedAfter}) async {
    var query = _client.from('transactions').select();
    if (updatedAfter != null) {
      query = query.gte('updated_at', updatedAfter.toIso8601String());
    }
    final data = await query;
    return data.map(Transaction.fromJson).toList();
  }

  Future<Transaction> insert(Transaction t) async {
    final data = await _client.from('transactions').insert(t.toJson()).select().single();
    return Transaction.fromJson(data);
  }
  // update, delete similar
}
```

### Repository (`packages/repository`)

Swap old Dio-based API references for new Supabase API classes. Pattern stays the same:
- `watchAll()` → streams from Drift (local)
- `sync()` → fetch from Supabase API, upsert into Drift
- `add/update/delete()` → write to Supabase first, update Drift on success

### Auth (`packages/features/auth`)

- Change `signInWithGoogle()` to `signInWithEmail(email, password)` and `signUp(email, password)`
- Login screen: email + password form with sign-in / sign-up toggle
- Keep: `onAuthStateChange` stream, sealed `AuthState`, GoRouter redirect

### Config

Update `config/dev.json` with real Supabase Cloud values:
```json
{
  "FLAVOR": "dev",
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<real-anon-key>",
  "DART_FROG_URL": "http://localhost:8080"
}
```
This file is in `.gitignore` so credentials stay local.

---

## What Stays the Same

- `main.dart` — Supabase.initialize already wired
- `local_storage` — Drift tables, DAOs, preferences unchanged
- `components` — UI components unchanged
- `backend` — Dart Frog with JWT middleware unchanged
- GoRouter auth redirect pattern
- AuthInterceptor for Dio (backend calls)
- Dependency chain: common → models → api → repository → features → app

---

## Implementation Order

1. Supabase Cloud: create tables, RLS policies, enable email auth
2. Models: add `userId` field, regenerate Freezed
3. API: add supabase/ subdir with data source classes, reorganize existing into backend/
4. Repository: swap to Supabase API classes
5. Auth: email/password sign-in/sign-up
6. Login screen: email/password form
7. Config: real Supabase URL + anon key
8. End-to-end test
