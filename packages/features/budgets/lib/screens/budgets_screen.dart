import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/budget_progress_card.dart';
import '../state/budgets_notifier.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsState = ref.watch(budgetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: switch (budgetsState) {
        AsyncData(:final value) => value.isEmpty
            ? const Center(child: Text('No budgets yet'))
            : ListView.builder(
                itemCount: value.length,
                itemBuilder: (context, index) =>
                    BudgetProgressCard(budget: value[index]),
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
