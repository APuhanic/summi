import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/transaction_list_item.dart';
import '../state/transactions_notifier.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsState = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: switch (transactionsState) {
        AsyncData(:final value) => value.isEmpty
            ? const Center(child: Text('No transactions yet'))
            : ListView.builder(
                itemCount: value.length,
                itemBuilder: (context, index) => TransactionListItem(
                  transaction: value[index],
                ),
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
