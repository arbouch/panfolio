import '../entities/parsed_ingredient.dart';

class IngredientParser {
  static const _fractions = {
    '½': 0.5,
    '¼': 0.25,
    '¾': 0.75,
    '⅓': 1.0 / 3.0,
    '⅔': 2.0 / 3.0,
    '⅛': 0.125,
    '⅜': 0.375,
    '⅝': 0.625,
    '⅞': 0.875,
  };

  static const _units = [
    'cuillères à soupe',
    'cuillères à café',
    'cuillère à soupe',
    'cuillère à café',
    'c. à soupe',
    'c. à café',
    'ملاعق كبيرة',
    'ملاعق صغيرة',
    'ملعقة كبيرة',
    'ملعقة صغيرة',
    'tablespoons',
    'tablespoon',
    'teaspoons',
    'teaspoon',
    'kilograms',
    'kilogram',
    'kilogrammes',
    'kilogramme',
    'milliliters',
    'milliliter',
    'millilitres',
    'millilitre',
    'centiliters',
    'centiliter',
    'centilitres',
    'centilitre',
    'grams',
    'gram',
    'grammes',
    'gramme',
    'pounds',
    'pound',
    'ounces',
    'ounce',
    'pieces',
    'piece',
    'cloves',
    'clove',
    'slices',
    'slice',
    'tasses',
    'tasse',
    'verres',
    'verre',
    'gousses',
    'gousse',
    'tranches',
    'tranche',
    'morceaux',
    'morceau',
    'pincées',
    'pincée',
    'cuillères',
    'cuillère',
    'millilitres',
    'cups',
    'cup',
    'tbsp',
    'tsp',
    'lbs',
    'lb',
    'oz',
    'kg',
    'ml',
    'cl',
    'l',
    'g',
    'pinch',
    'dash',
    'أكواب',
    'كوب',
    'غرامات',
    'غرام',
    'كيلوغرام',
    'مليلتر',
    'لتر',
    'رشة',
    'فصوص',
    'فص',
    'شرائح',
    'شريحة',
    'قطع',
    'قطعة',
    'كغ',
    'مل',
  ];

  ParsedIngredient parse(String rawLine) {
    String s = _normalizeDigits(rawLine.trim());
    if (s.isEmpty) return ParsedIngredient(rawLine: rawLine, name: '');
    s = s.replaceFirst(RegExp(r'^[-–—•●▪◦*]\s*'), '');

    double? totalQty;
    double? maxQty;

    final number = r'(\d+(?:[.,]\d+)?|\d+\s*/\s*\d+|[½¼¾⅓⅔⅛⅜⅝⅞])';
    final rangeMatch = RegExp(
      '^$number\\s*(?:-|–|—|to|à|إلى|الى)\\s*$number',
      caseSensitive: false,
    ).firstMatch(s);
    if (rangeMatch != null) {
      totalQty = _parseNumber(rangeMatch.group(1)!);
      maxQty = _parseNumber(rangeMatch.group(2)!);
      s = s.substring(rangeMatch.end).trim();
    } else {
      final mixedMatch = RegExp(
        r'^(\d+)\s+(\d+\s*/\s*\d+|[½¼¾⅓⅔⅛⅜⅝⅞])',
      ).firstMatch(s);
      if (mixedMatch != null) {
        final whole = double.parse(mixedMatch.group(1)!);
        final frac = _parseFraction(mixedMatch.group(2)!);
        totalQty = whole + frac;
        s = s.substring(mixedMatch.end).trim();
      } else {
        final numMatch = RegExp('^$number', caseSensitive: false).firstMatch(s);
        if (numMatch != null) {
          totalQty = _parseNumber(numMatch.group(1)!);
          s = s.substring(numMatch.end).trim();
        }
      }
    }

    String? unit;
    for (final u in _units) {
      final re = RegExp(
        '^${RegExp.escape(u)}(?=\$|[\\s,.;:،])',
        caseSensitive: false,
      );
      final m = re.firstMatch(s);
      if (m != null) {
        unit = u.toLowerCase();
        s = s.substring(m.end).trim();
        break;
      }
    }

    s = s.replaceFirst(RegExp(r'^[,;،]+'), '').trim();
    s = s
        .replaceFirst(
          RegExp(r"^(?:de\s+|d['’]\s*|du\s+|des\s+|of\s+|من\s+)"),
          '',
        )
        .trim();

    String? prepNote;
    final parenMatch = RegExp(r'\(([^)]+)\)').firstMatch(s);
    if (parenMatch != null) {
      prepNote = parenMatch.group(1);
      s = s.substring(0, parenMatch.start) + s.substring(parenMatch.end);
      s = s.trim();
    }

    final commaSplit = s.split(RegExp('[,،]'));
    String name = commaSplit[0].trim();
    if (commaSplit.length > 1 && prepNote == null) {
      prepNote = commaSplit.sublist(1).join(',').trim();
    }

    if (name.isEmpty && s.isNotEmpty) name = s.trim();

    return ParsedIngredient(
      quantity: totalQty,
      quantityMax: maxQty,
      unit: unit,
      name: name,
      preparationNote: prepNote,
      rawLine: rawLine,
    );
  }

  double? _parseNumber(String str) {
    str = _normalizeDigits(str).trim().replaceAll(' ', '');
    if (_fractions.containsKey(str)) return _fractions[str];
    if (str.contains('/')) {
      final parts = str.split('/');
      if (parts.length == 2) {
        final num = double.tryParse(parts[0].replaceAll(',', '.'));
        final den = double.tryParse(parts[1].replaceAll(',', '.'));
        if (num != null && den != null && den != 0) return num / den;
      }
      return null;
    }
    return double.tryParse(str.replaceAll(',', '.'));
  }

  double _parseFraction(String str) {
    return _parseNumber(str) ?? 0.0;
  }

  String _normalizeDigits(String text) {
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}
