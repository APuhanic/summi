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
    final response = await _dio.get<List<dynamic>>(
      '/accounts',
      queryParameters: {
        'updated_after': ?updatedAfter,
      },
    );
    return (response.data as List)
        .map((json) => Account.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> insert(Account account) async {
    await _dio.post<void>('/accounts', data: account.toJson());
  }

  Future<void> update(Account account) async {
    await _dio.put<void>('/accounts/${account.id}', data: account.toJson());
  }
}
