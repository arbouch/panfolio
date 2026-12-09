String formatQuantity(double? quantity, {double factor = 1}) {
  if (quantity == null) return '';
  final value = quantity * factor;
  if (value <= 0) return '0';

  final whole = value.floor();
  final fraction = value - whole;
  final fractions = <double, String>{
    0.125: '⅛',
    0.25: '¼',
    0.333: '⅓',
    0.375: '⅜',
    0.5: '½',
    0.625: '⅝',
    0.667: '⅔',
    0.75: '¾',
    0.875: '⅞',
  };

  String fractionLabel = '';
  for (final entry in fractions.entries) {
    if ((fraction - entry.key).abs() < 0.02) {
      fractionLabel = entry.value;
      break;
    }
  }

  if (fractionLabel.isEmpty && fraction > 0.02) {
    final rounded = value.toStringAsFixed(1);
    return rounded.endsWith('.0')
        ? rounded.substring(0, rounded.length - 2)
        : rounded;
  }

  final wholeLabel = whole > 0 ? whole.toString() : '';
  if (wholeLabel.isEmpty && fractionLabel.isEmpty) return '0';
  if (wholeLabel.isEmpty) return fractionLabel;
  if (fractionLabel.isEmpty) return wholeLabel;
  return '$wholeLabel $fractionLabel';
}

String formatQuantityWithUnit(
  double? quantity,
  String? unit, {
  double factor = 1,
}) {
  final qty = formatQuantity(quantity, factor: factor);
  final parts = [qty, unit]
      .where((e) => e != null && e.trim().isNotEmpty)
      .map((e) => e!.trim())
      .toList();
  return parts.join(' ');
}

String formatMinutes(int? minutes) {
  if (minutes == null || minutes <= 0) return '';
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (rest == 0) return '$hours h';
  return '$hours h $rest min';
}
