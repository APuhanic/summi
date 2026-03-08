import 'package:common/common.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:models/models.dart';

class TransactionListItem extends StatelessWidget {
  const TransactionListItem({
    super.key,
    required this.transaction,
    this.onTap,
  });

  final Transaction transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.amount < 0;
    return ListTile(
      leading: CircleAvatar(
        child: Text(transaction.category.substring(0, 1).toUpperCase()),
      ),
      title: Text(transaction.description),
      subtitle: Text(transaction.category.capitalize()),
      trailing: AmountChip(
        amount: transaction.amount,
        isExpense: isExpense,
      ),
      onTap: onTap,
    );
  }
}
