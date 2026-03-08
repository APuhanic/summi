import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:models/models.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({super.key, required this.budget});
  final Budget budget;

  @override
  Widget build(BuildContext context) {
    final progress = budget.limit > 0 ? (budget.spent / budget.limit) : 0.0;
    final isOverBudget = progress > 1.0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(budget.category.capitalize(),
                    style: Theme.of(context).textTheme.titleSmall),
                Text(
                  '${budget.spent.toCurrency()} / ${budget.limit.toCurrency()}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              color: isOverBudget ? Colors.red : null,
            ),
          ],
        ),
      ),
    );
  }
}
