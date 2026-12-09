class TimerSuggestion {
  final Duration duration;
  final String label;

  const TimerSuggestion({required this.duration, required this.label});

  @override
  bool operator ==(Object other) =>
      other is TimerSuggestion &&
      other.duration == duration &&
      other.label == label;

  @override
  int get hashCode => Object.hash(duration, label);
}

class TimerDetector {
  static const int _maxSuggestions = 4;
  static const String _letters = r'A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF';

  static const Map<String, int> _numberWords = {
    'twenty five': 25,
    'twenty-five': 25,
    'forty five': 45,
    'forty-five': 45,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'fifteen': 15,
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'un': 1,
    'une': 1,
    'deux': 2,
    'trois': 3,
    'quatre': 4,
    'cinq': 5,
    'sept': 7,
    'huit': 8,
    'neuf': 9,
    'dix': 10,
    'onze': 11,
    'douze': 12,
    'quinze': 15,
    'vingt': 20,
    'vingt-cinq': 25,
    'trente': 30,
    'quarante': 40,
    'cinquante': 50,
    'soixante': 60,
    'واحد': 1,
    'واحدة': 1,
    'اثنان': 2,
    'اثنين': 2,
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
    'خمسة عشر': 15,
    'عشرون': 20,
    'ثلاثون': 30,
    'أربعون': 40,
    'خمسون': 50,
  };
  static final List<MapEntry<String, int>> _numberEntries =
      _numberWords.entries.toList()
        ..sort((a, b) => b.key.length.compareTo(a.key.length));

  static final RegExp _durationPattern = RegExp(
    r'(\d{1,3}(?:[.,]\d+)?)(?:\s*(?:-|–|—|to|à|إلى|الى)\s*'
    r'(\d{1,3}(?:[.,]\d+)?))?\s*'
    r'(hours?|hrs?|heures?|h|minutes?|mins?|minute|secondes?|secs?|'
    r'seconds?|ساعات|ساعة|دقائق|دقيقة|ثواني|ثانية)',
    caseSensitive: false,
  );

  List<TimerSuggestion> detect(String text) {
    final normalized = _normalizeFractions(text);
    final found = <TimerSuggestion>[];
    for (final match in _durationPattern.allMatches(normalized)) {
      final unit = match.group(3)!.toLowerCase();
      final first = _parseNumber(match.group(1));
      final second = _parseNumber(match.group(2));
      if (first == null) continue;
      if (second != null && second > first) {
        final lower = _toDuration(first, unit);
        final upper = _toDuration(second, unit);
        if (lower != null && lower.inSeconds > 0) {
          found.add(TimerSuggestion(duration: lower, label: _label(lower)));
        }
        if (upper != null && upper.inSeconds > 0) {
          found.add(TimerSuggestion(duration: upper, label: _label(upper)));
        }
      } else {
        final duration = _toDuration(first, unit);
        if (duration != null && duration.inSeconds > 0) {
          found.add(
            TimerSuggestion(duration: duration, label: _label(duration)),
          );
        }
      }
      if (found.length >= _maxSuggestions) break;
    }
    final seen = <Duration>{};
    final unique = <TimerSuggestion>[];
    for (final suggestion in found) {
      if (seen.add(suggestion.duration)) unique.add(suggestion);
    }
    return unique;
  }

  TimerSuggestion? first(String text) {
    final suggestions = detect(text);
    return suggestions.isEmpty ? null : suggestions.first;
  }

  String _normalizeFractions(String text) {
    var normalized = _normalizeDigits(text)
        .replaceAll(
          RegExp(r'\bhalf an hour\b', caseSensitive: false),
          '0.5 hours',
        )
        .replaceAll(
          RegExp(r'\bhalf a minute\b', caseSensitive: false),
          '0.5 minutes',
        )
        .replaceAll(
          RegExp(r'\bquarter of an hour\b', caseSensitive: false),
          '0.25 hours',
        )
        .replaceAll(
          RegExp(r"\b(?:une?\s+)?demi[-\s]?heure\b", caseSensitive: false),
          '0.5 heures',
        )
        .replaceAll(
          RegExp(
            r"\b(?:un\s+)?quart(?:\s+d['’])?\s*heure\b",
            caseSensitive: false,
          ),
          '0.25 heures',
        )
        .replaceAll(RegExp(r'\bنصف\s+ساعة\b', caseSensitive: false), '0.5 ساعة')
        .replaceAll(
          RegExp(r'\bربع\s+ساعة\b', caseSensitive: false),
          '0.25 ساعة',
        )
        .replaceAll(RegExp(r'\ban hour\b', caseSensitive: false), '1 hour')
        .replaceAll(RegExp(r'\ba minute\b', caseSensitive: false), '1 minute')
        .replaceAll(RegExp(r'\bune heure\b', caseSensitive: false), '1 heure')
        .replaceAll(RegExp(r'\bune minute\b', caseSensitive: false), '1 minute')
        .replaceAll('½', '0.5')
        .replaceAll('¼', '0.25')
        .replaceAll('¾', '0.75')
        .replaceAll('⅓', '0.33')
        .replaceAll('⅔', '0.66');
    for (final entry in _numberEntries) {
      normalized = normalized.replaceAll(
        RegExp(
          '(?<![$_letters])${RegExp.escape(entry.key)}(?![$_letters])',
          caseSensitive: false,
        ),
        entry.value.toString(),
      );
    }
    return normalized;
  }

  double? _parseNumber(String? value) {
    if (value == null) return null;
    return double.tryParse(value.replaceAll(',', '.'));
  }

  Duration? _toDuration(double value, String unit) {
    final milliseconds = (value * 60 * 1000).round();
    if (unit.startsWith('hour') ||
        unit.startsWith('hr') ||
        unit.startsWith('heure') ||
        unit.contains('ساع')) {
      return Duration(milliseconds: milliseconds * 60);
    }
    if (unit.startsWith('min') ||
        unit.contains('دقيق') ||
        unit.contains('دقائق')) {
      return Duration(milliseconds: milliseconds);
    }
    if (unit.startsWith('sec') ||
        unit.startsWith('seconde') ||
        unit.contains('ثان')) {
      return Duration(seconds: value.round());
    }
    return null;
  }

  String _label(Duration duration) {
    if (duration.inSeconds < 60) {
      return '${duration.inSeconds} sec';
    }
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0 && minutes > 0) return '$hours hr $minutes min';
    if (hours > 0) return '$hours hr';
    return '$minutes min';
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
