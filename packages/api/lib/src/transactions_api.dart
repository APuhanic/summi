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
    final response = await _dio.get<List<dynamic>>(
      '/transactions',
      queryParameters: {
        'updated_after': ?updatedAfter,
      },
    );
    return (response.data as List)
        .map((json) => Transaction.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> insert(Transaction transaction) async {
    await _dio.post<void>('/transactions', data: transaction.toJson());
  }

  Future<void> update(Transaction transaction) async {
    await _dio.put<void>('/transactions/${transaction.id}', data: transaction.toJson());
  }

  Future<void> delete(String id) async {
    await _dio.delete<void>('/transactions/$id');
  }
}
