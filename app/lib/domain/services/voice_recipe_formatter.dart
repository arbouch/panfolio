class VoiceRecipeFormatter {
  static const String _letterClass = r'A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF';

  static const String _ingredientWords =
      r'(?:(?:les\s+)?ingr[ée]dients?(?:\s+list)?|list\s+of\s+ingredients|'
      r'you will need|المكونات|مكونات|المقادير|مقادير)';
  static const String _instructionWords =
      r'(?:cooking\s+instructions?|instructions?|directions?|'
      r'preparation\s+method|method\s+of\s+preparation|preparation|'
      r'pr[ée]paration|(?:les\s+)?[ée]tapes?|m[ée]thode|methods?|steps?|'
      r'طريقة\s+التحضير|التحضير|الخطوات|خطوات|التعليمات)';

  static final RegExp _heading = RegExp(
    '(?<!\\band\\s)(?<!\\bor\\s)(?<!\\bet\\s)(?<!\\bpuis\\s)'
    '(?:^|(?<=[\\s.!?؟,;]))($_ingredientWords|$_instructionWords)'
    '(?![$_letterClass])(?!\\s+(?:and|or|et|puis)\\b)\\s*:?',
    caseSensitive: false,
    multiLine: true,
  );
  static final RegExp _ingredientHeading = RegExp(
    '^$_ingredientWords\$',
    caseSensitive: false,
  );
  static final RegExp _instructionHeading = RegExp(
    '^$_instructionWords\$',
    caseSensitive: false,
  );
  static final RegExp _ingredientSeparator = RegExp(
    r',\s+(?=\d)|\s*;\s*(?=\d)|\s+and\s+(?=\d)|'
    r'\s+et\s+(?=\d)|\s*،\s*(?=\d)|\s+و\s*(?=[0-9٠-٩۰-۹])',
    caseSensitive: false,
  );
  static final RegExp _sentenceBreak = RegExp(r'([.!?؟])\s+');
  static const String _units =
      r'(cups?|tablespoons?|tbsp|teaspoons?|tsp|grams?|g|kilograms?|kg|'
      r'milliliters?|ml|centiliters?|cl|liters?|l|ounces?|oz|pounds?|lbs?|'
      r'cloves?|slices?|pieces?|pinch(?:es)?|dash(?:es)?|'
      r'tasses?|verres?|cuill[èe]res?\s+à\s+soupe|'
      r'cuill[èe]res?\s+à\s+caf[ée]|c\.?\s*à\s*soupe|c\.?\s*à\s*caf[ée]|'
      r'grammes?|kilogrammes?|litres?|centilitres?|millilitres?|'
      r'pinc[ée]es?|gousses?|tranches?|morceaux?|'
      r'أكواب|كوب|ملاعق\s+كبيرة|ملعقة\s+كبيرة|ملاعق\s+صغيرة|'
      r'ملعقة\s+صغيرة|غرام|غرامات|كيلوغرام|كغ|مليلتر|مل|لتر|'
      r'رشة|فصوص|فص|شرائح|شريحة|قطع|قطعة)';
  static final RegExp _quantityUnit = RegExp(
    '(?<![$_letterClass\\d.,/])'
    r'(?:\d+(?:[.,]\d+)?|[٠-٩۰-۹]+(?:[.,][٠-٩۰-۹]+)?)\s*'
    '$_units'
    '(?![$_letterClass])',
    caseSensitive: false,
  );
  static final RegExp _fractionUnit = RegExp(
    r'(?<![A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF])'
    r'(?:(?:an?|une?)\s+)?(half|quarter|demi|quart|نصف|ربع)\s+'
    r"(?:(?:of|de|du|des|d['’])\s*)?"
    r'(?:(?:an?|une?)\s+)?'
    '$_units'
    r'(?![A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF])',
    caseSensitive: false,
  );
  static final RegExp _aUnit = RegExp(
    r'\b(?:an?)\s+'
    '$_units'
    r'\b',
    caseSensitive: false,
  );
  static final RegExp _hundredUnit = RegExp(
    r'\b(one|two|three|four|five|six|seven|eight|nine|deux|trois|quatre|'
    r'cinq|six|sept|huit|neuf)\s+(?:hundred|cents?)\s+'
    '$_units'
    r'\b',
    caseSensitive: false,
  );

  static const Map<String, int> _numbers = {
    'un': 1,
    'une': 1,
    'deux': 2,
    'trois': 3,
    'quatre': 4,
    'cinq': 5,
    'six': 6,
    'sept': 7,
    'huit': 8,
    'neuf': 9,
    'dix': 10,
    'onze': 11,
    'douze': 12,
    'treize': 13,
    'quatorze': 14,
    'quinze': 15,
    'seize': 16,
    'dix sept': 17,
    'dix huit': 18,
    'dix neuf': 19,
    'vingt': 20,
    'vingt cinq': 25,
    'trente': 30,
    'quarante': 40,
    'cinquante': 50,
    'soixante': 60,
    'cent': 100,
    'واحد': 1,
    'واحدة': 1,
    'اثنان': 2,
    'اثنين': 2,
    'اثنتان': 2,
    'اثنتين': 2,
    'ثلاث': 3,
    'ثلاثة': 3,
    'أربع': 4,
    'أربعة': 4,
    'خمس': 5,
    'خمسة': 5,
    'ست': 6,
    'ستة': 6,
    'سبع': 7,
    'سبعة': 7,
    'ثمان': 8,
    'ثمانية': 8,
    'تسع': 9,
    'تسعة': 9,
    'عشر': 10,
    'عشرة': 10,
    'أحد عشر': 11,
    'اثنا عشر': 12,
    'اثني عشر': 12,
    'عشرون': 20,
    'ثلاثون': 30,
    'أربعون': 40,
    'خمسون': 50,
    'مئة': 100,
    'مائة': 100,
    'مئتان': 200,
    'مئتين': 200,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
    'twenty': 20,
    'twenty five': 25,
    'twenty-five': 25,
    'thirty': 30,
    'forty': 40,
    'forty five': 45,
    'forty-five': 45,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
    'hundred': 100,
  };
  static final List<MapEntry<String, int>> _numberEntries =
      _numbers.entries.toList()
        ..sort((a, b) => b.key.length.compareTo(a.key.length));
  static final String _numberWords = _numberEntries
      .map((entry) => RegExp.escape(entry.key))
      .join('|');
  static final RegExp _numberUnit = RegExp(
    '(?<![$_letterClass])($_numberWords)\\s+($_units)'
    '(?![$_letterClass])',
    caseSensitive: false,
  );
  static final RegExp _hundredCount = RegExp(
    r'\b(one|two|three|four|five|six|seven|eight|nine|deux|trois|quatre|'
    r'cinq|sept|huit|neuf)\s+(?:hundred|cents?)\b',
    caseSensitive: false,
  );
  static final RegExp _numberHyphen = RegExp(
    r'\b(vingt|trente|quarante|cinquante|soixante|twenty|thirty|forty|'
    r'fifty|sixty|seventy|eighty|ninety)-(one|two|three|four|five|six|'
    r'seven|eight|nine|un|deux|trois|quatre|cinq|sept|huit|neuf)\b',
    caseSensitive: false,
  );

  String format(String transcript) {
    var text = _normalizeDigits(transcript.trim());
    if (text.isEmpty) return text;
    text = text.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    text = _normalizeQuantities(text);
    text = text.replaceAllMapped(_heading, (match) => '\n${match.group(1)}\n');
    text = text.replaceAllMapped(
      _sentenceBreak,
      (match) => '${match.group(1)}\n',
    );
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
    final output = <String>[];
    var section = _Section.none;
    for (final line in lines) {
      final normalized = line.toLowerCase().replaceAll(':', '').trim();
      if (_ingredientHeading.hasMatch(normalized)) {
        section = _Section.ingredients;
        output.add(line);
      } else if (_instructionHeading.hasMatch(normalized)) {
        section = _Section.instructions;
        output.add(line);
      } else if (section == _Section.ingredients) {
        output.addAll(_splitIngredientLine(_normalizeIngredientNumbers(line)));
      } else {
        output.add(line);
      }
    }
    return output.join('\n');
  }

  String _normalizeIngredientNumbers(String line) {
    var text = line.replaceAllMapped(_hundredCount, (match) {
      final base = _numbers[match.group(1)!.toLowerCase()] ?? 1;
      return '${base * 100}';
    });
    text = text.replaceAllMapped(
      _numberHyphen,
      (match) => '${match.group(1)} ${match.group(2)}',
    );
    for (final entry in _numberEntries) {
      text = _replaceWord(text, entry.key, entry.value.toString());
    }
    return text.replaceFirstMapped(
      RegExp(
        r'^(?:an?|un|une)\s+'
        r'(?!(?:little|few|bit|couple|handful|peu|quelques|morceau)\b)',
        caseSensitive: false,
      ),
      (_) => '1 ',
    );
  }

  List<String> _splitIngredientLine(String line) {
    final result = <String>[];
    for (final item in line.split(_ingredientSeparator)) {
      final trimmed = item.trim();
      if (trimmed.isEmpty) continue;
      final matches = _quantityUnit.allMatches(trimmed).toList();
      if (matches.length < 2) {
        result.add(trimmed);
        continue;
      }
      var start = 0;
      for (final match in matches.skip(1)) {
        final part = trimmed.substring(start, match.start).trim();
        if (part.isNotEmpty) result.add(part);
        start = match.start;
      }
      final tail = trimmed.substring(start).trim();
      if (tail.isNotEmpty) result.add(tail);
    }
    return result;
  }

  String _normalizeQuantities(String text) {
    var normalized = text
        .replaceAllMapped(_fractionUnit, (match) {
          final word = match.group(1)!.toLowerCase();
          final amount = (word == 'half' || word == 'demi' || word == 'نصف')
              ? 0.5
              : 0.25;
          return '$amount ${match.group(2)}';
        })
        .replaceAllMapped(_aUnit, (match) => '1 ${match.group(1)}');
    normalized = normalized.replaceAllMapped(_hundredUnit, (match) {
      final base = _numbers[match.group(1)!.toLowerCase()] ?? 1;
      return '${base * 100} ${match.group(2)}';
    });
    normalized = normalized.replaceAllMapped(_numberUnit, (match) {
      final words = match.group(1)!.toLowerCase();
      final amount = _numbers[words] ?? 1;
      return '$amount ${match.group(2)}';
    });
    return normalized;
  }

  String _replaceWord(String text, String word, String value) {
    final pattern = RegExp(
      '(?<![$_letterClass])${RegExp.escape(word)}(?![$_letterClass])',
      caseSensitive: false,
    );
    return text.replaceAll(pattern, value);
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

enum _Section { none, ingredients, instructions }
