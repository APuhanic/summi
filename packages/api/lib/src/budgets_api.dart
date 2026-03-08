import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'api_client.dart';
import 'api_endpoints.dart';
import 'dio_provider.dart';

part 'budgets_api.g.dart';

@Riverpod(keepAlive: true)
BudgetsApi budgetsApi(Ref ref) {
  return BudgetsApi(ref.watch(apiClientProvider));
}

class BudgetsApi {
  const BudgetsApi(this._client);
  final ApiClient _client;

  Future<List<Budget>> fetchAll({String? updatedAfter}) => _client.getList(
        ApiEndpoints.budgets,
        fromJson: Budget.fromJson,
        queryParameters: {
          'updated_after': ?updatedAfter,
        },
      );

  Future<void> insert(Budget budget) => _client.post(ApiEndpoints.budgets, data: budget.toJson());

  Future<void> update(Budget budget) => _client.put('${ApiEndpoints.budgets}/${budget.id}', data: budget.toJson());
}
