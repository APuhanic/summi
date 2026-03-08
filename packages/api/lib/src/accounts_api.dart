import 'package:models/models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'api_client.dart';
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
        '/accounts',
        fromJson: Account.fromJson,
        queryParameters: {
          'updated_after': ?updatedAfter,
        },
      );

  Future<void> insert(Account account) => _client.post('/accounts', data: account.toJson());

  Future<void> update(Account account) => _client.put('/accounts/${account.id}', data: account.toJson());
}
