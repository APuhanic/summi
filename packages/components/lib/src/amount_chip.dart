import 'package:common/common.dart';
import 'package:flutter/material.dart';

class AmountChip extends StatelessWidget {
  const AmountChip({
    super.key,
    required this.amount,
    required this.isExpense,
  });

  final double amount;
  final bool isExpense;

  @override
  Widget build(BuildContext context) {
    final color = isExpense ? Colors.red : Colors.green;
    return Chip(
      label: Text(
        amount.toSignedCurrency(),
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide.none,
    );
  }
}
