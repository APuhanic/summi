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
