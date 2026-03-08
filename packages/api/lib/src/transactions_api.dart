import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'api_client.dart';
import 'api_endpoints.dart';
import 'dio_provider.dart';

part 'transactions_api.g.dart';

@Riverpod(keepAlive: true)
TransactionsApi transactionsApi(Ref ref) {
  return TransactionsApi(ref.watch(apiClientProvider));
}

class TransactionsApi {
  const TransactionsApi(this._client);
  final ApiClient _client;

  Future<List<Transaction>> fetchAll({String? updatedAfter}) => _client.getList(
        ApiEndpoints.transactions,
        fromJson: Transaction.fromJson,
        queryParameters: {
          'updated_after': ?updatedAfter,
        },
      );

  Future<void> insert(Transaction transaction) =>
      _client.post(ApiEndpoints.transactions, data: transaction.toJson());

  Future<void> update(Transaction transaction) =>
      _client.put('${ApiEndpoints.transactions}/${transaction.id}', data: transaction.toJson());

  Future<void> delete(String id) => _client.delete('${ApiEndpoints.transactions}/$id');
}
