import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/account_summary_widget.dart';
import '../state/accounts_notifier.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsState = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: switch (accountsState) {
        AsyncData(:final value) => value.isEmpty
            ? const Center(child: Text('No accounts yet'))
            : ListView(
                children: [
                  AccountSummaryWidget(accounts: value),
                  ...value.map((a) => ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.account_balance),
                        ),
                        title: Text(a.name),
                        subtitle: Text(a.type.capitalize()),
                        trailing: Text(a.balance.toCurrency()),
                      )),
                ],
              ),
        AsyncLoading() => const LoadingSpinner(),
        AsyncError(:final error) => switch (error) {
            NetworkError() => const NoConnectionView(),
            AuthError() => const SessionExpiredView(),
            _ => const GenericErrorView(),
          },
      },
    );
  }
}
