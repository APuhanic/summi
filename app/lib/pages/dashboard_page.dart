import 'package:accounts/accounts.dart';
import 'package:analytics/analytics.dart';
import 'package:budgets/budgets.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:transactions/transactions.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsState = ref.watch(accountsProvider);
    final transactionsState = ref.watch(transactionsProvider);
    final budgetsState = ref.watch(budgetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('FinVault')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Account summary
            switch (accountsState) {
              AsyncData(:final value) =>
                AccountSummaryWidget(accounts: value),
              AsyncLoading() => const SizedBox(
                  height: 100, child: LoadingSpinner()),
              _ => const SizedBox.shrink(),
            },

            const AIInsightBanner(),

            // Recent transactions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            switch (transactionsState) {
              AsyncData(:final value) => Column(
                  children: value
                      .take(5)
                      .map((t) => TransactionListItem(transaction: t))
                      .toList(),
                ),
              AsyncLoading() => const SizedBox(
                  height: 200, child: LoadingSpinner()),
              _ => const SizedBox.shrink(),
            },

            // Budget progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Budget Progress',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            switch (budgetsState) {
              AsyncData(:final value) => Column(
                  children: value
                      .map((b) => BudgetProgressCard(budget: b))
                      .toList(),
                ),
              AsyncLoading() => const SizedBox(
                  height: 100, child: LoadingSpinner()),
              _ => const SizedBox.shrink(),
            },
          ],
        ),
      ),
    );
  }
}
