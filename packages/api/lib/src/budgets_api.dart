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
    final response = await _dio.get<List<dynamic>>(
      '/budgets',
      queryParameters: {
        'updated_after': ?updatedAfter,
      },
    );
    return (response.data as List)
        .map((json) => Budget.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> insert(Budget budget) async {
    await _dio.post<void>('/budgets', data: budget.toJson());
  }

  Future<void> update(Budget budget) async {
    await _dio.put<void>('/budgets/${budget.id}', data: budget.toJson());
  }
}
