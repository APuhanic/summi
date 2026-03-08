extension CurrencyExtensions on double {
  String toCurrency({String symbol = '\$'}) =>
      '$symbol${toStringAsFixed(2)}';

  String toSignedCurrency({String symbol = '\$'}) =>
      '${this < 0 ? '-' : '+'}$symbol${abs().toStringAsFixed(2)}';
}
