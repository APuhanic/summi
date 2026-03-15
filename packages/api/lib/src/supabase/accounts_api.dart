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
