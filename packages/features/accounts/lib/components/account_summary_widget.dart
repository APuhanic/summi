import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:models/models.dart';

class AccountSummaryWidget extends StatelessWidget {
  const AccountSummaryWidget({super.key, required this.accounts});
  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final totalBalance =
        accounts.fold<double>(0, (sum, a) => sum + a.balance);

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Balance',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(
              totalBalance.toCurrency(),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text('${accounts.length} accounts',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
