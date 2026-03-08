import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'api_client.dart';
import 'api_endpoints.dart';
import 'dio_provider.dart';

part 'accounts_api.g.dart';

@Riverpod(keepAlive: true)
AccountsApi accountsApi(Ref ref) {
  return AccountsApi(ref.watch(apiClientProvider));
}

class AccountsApi {
  const AccountsApi(this._client);
  final ApiClient _client;

  Future<List<Account>> fetchAll({String? updatedAfter}) => _client.getList(
        ApiEndpoints.accounts,
        fromJson: Account.fromJson,
        queryParameters: {
          'updated_after': ?updatedAfter,
        },
      );

  Future<void> insert(Account account) => _client.post(ApiEndpoints.accounts, data: account.toJson());

  Future<void> update(Account account) =>
      _client.put('${ApiEndpoints.accounts}/${account.id}', data: account.toJson());
}
