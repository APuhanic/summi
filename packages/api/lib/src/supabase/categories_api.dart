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
