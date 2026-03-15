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
