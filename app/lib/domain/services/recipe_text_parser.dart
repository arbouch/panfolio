import 'recipe_parser.dart';

class RecipeTextParser {
  static const String _ingredientWords =
      r'(?:(?:les\s+)?ingr[ée]dients?(?:\s+list)?|list\s+of\s+ingredients|'
      r'you will need|المكونات|مكونات|المقادير|مقادير)';
  static const String _instructionWords =
      r'(?:cooking\s+instructions?|instructions?|directions?|'
      r'preparation\s+method|method\s+of\s+preparation|preparation|'
      r'pr[ée]paration|(?:les\s+)?[ée]tapes?|m[ée]thode|methods?|steps?|'
      r'طريقة\s+التحضير|التحضير|الخطوات|خطوات|التعليمات|طريقة\s+العمل)';

  static final RegExp _ingredientsHeader = RegExp(
    '^$_ingredientWords[:]?\$',
    caseSensitive: false,
  );
  static final RegExp _instructionsHeader = RegExp(
    '^$_instructionWords[:]?\$',
    caseSensitive: false,
  );
  static final RegExp _ingredientsInline = RegExp(
    '^$_ingredientWords\\s*[:：]\\s*(.+)\$',
    caseSensitive: false,
  );
  static final RegExp _instructionsInline = RegExp(
    '^$_instructionWords\\s*[:：]\\s*(.+)\$',
    caseSensitive: false,
  );
  static final RegExp _inlineHeader = RegExp(
    '(?:^|(?<=[\\s.!?؟,;]))($_ingredientWords|$_instructionWords)\\s*[:：]',
    caseSensitive: false,
    multiLine: true,
  );
  static final RegExp _bullet = RegExp(r'^[-–—•●▪◦*/]\s*');
  static final RegExp _stepNumber = RegExp(
    r'^(?:(?:step|étape|خطوة)\s*)?[0-9٠-٩۰-۹]+\s*[.):\-–/]\s*',
    caseSensitive: false,
  );
  static final RegExp _inlineStepNumber = RegExp(
    r'(?<![\d.,/])(\d{1,2})\s*/\s*(?=[A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF])',
  );
  static final RegExp _quantityStart = RegExp(
    r'^(\d+(?:[.,]\d+)?|\d+\s*/\s*\d+|[½¼¾⅓⅔⅛⅜⅝⅞]|[٠-٩۰-۹]+(?:[.,][٠-٩۰-۹]+)?)',
  );
  static final RegExp _leadingDecoration = RegExp(
    r'^[^A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF0-9]+',
  );
  static final RegExp _embeddedPayload = RegExp(
    r'__DEFAULT_SCOPE__|webapp\.|universal-data|for-rehydration',
    caseSensitive: false,
  );
  static final RegExp _jsonField = RegExp(r'"[A-Za-z0-9_ -]+"\s*:');

  ParsedRecipe parse(String text, {String sourceUrl = ''}) {
    final lines = _splitInlineHeaders(text)
        .split(RegExp(r'\r?\n'))
        .map(_cleanLine)
        .where((e) => e.isNotEmpty && !_isJunk(e))
        .toList();

    String? title;
    final ingredients = <String>[];
    final instructions = <String>[];
    var section = _Section.unknown;

    void addIngredient(String line) {
      final cleaned = line.replaceFirst(_bullet, '').trim();
      if (cleaned.isNotEmpty) ingredients.add(cleaned);
    }

    void addInstruction(String line) {
      final cleaned = line.replaceFirst(_stepNumber, '').trim();
      if (cleaned.isNotEmpty) instructions.add(cleaned);
    }

    void addInstructions(String line) {
      for (final step in _splitSteps(line)) {
        addInstruction(step);
      }
    }

    for (final line in lines) {
      final normalized = _normalizeHeading(line);
      if (_ingredientsHeader.hasMatch(normalized)) {
        section = _Section.ingredients;
        continue;
      }
      if (_instructionsHeader.hasMatch(normalized)) {
        section = _Section.instructions;
        continue;
      }
      final inlineIngredients = _ingredientsInline.firstMatch(line);
      if (inlineIngredients != null) {
        section = _Section.ingredients;
        addIngredient(inlineIngredients.group(1)!);
        continue;
      }
      final inlineInstructions = _instructionsInline.firstMatch(line);
      if (inlineInstructions != null) {
        section = _Section.instructions;
        addInstructions(inlineInstructions.group(1)!);
        continue;
      }
      if (title == null && section == _Section.unknown) {
        title = line;
        continue;
      }
      if (section == _Section.unknown) {
        if (_quantityStart.hasMatch(line) || _bullet.hasMatch(line)) {
          section = _Section.ingredients;
          addIngredient(line);
        }
        continue;
      }
      if (section == _Section.ingredients) {
        if (_looksLikeMethodParagraph(line)) {
          section = _Section.instructions;
          addInstructions(line);
        } else {
          addIngredient(line);
        }
      } else if (section == _Section.instructions) {
        addInstructions(line);
      }
    }

    if (ingredients.isEmpty && instructions.isEmpty) {
      final contentLines = title == null ? lines : lines.skip(1).toList();
      for (final line in contentLines) {
        if (_stepNumber.hasMatch(line) || line.length > 80) {
          addInstruction(line);
        } else if (_quantityStart.hasMatch(line) || _bullet.hasMatch(line)) {
          addIngredient(line);
        }
      }
      if (title == null && lines.isNotEmpty) title = lines.first;
    }

    if (title != null && ingredients.any((e) => e == title)) {
      ingredients.removeWhere((e) => e == title);
    }

    return ParsedRecipe(
      title: title,
      sourceUrl: sourceUrl,
      ingredients: ingredients,
      instructions: instructions,
    );
  }

  String _splitInlineHeaders(String text) {
    return text.replaceAllMapped(
      _inlineHeader,
      (match) => '\n${match.group(1)}\n',
    );
  }

  List<String> _splitSteps(String line) {
    final marked = line.replaceAllMapped(
      _inlineStepNumber,
      (match) => '\n${match.group(1)}/ ',
    );
    return marked
        .split('\n')
        .map((step) => step.trim())
        .where((step) => step.isNotEmpty)
        .toList();
  }

  bool _looksLikeMethodParagraph(String line) {
    if (line.length <= 60) return false;
    if (_quantityStart.hasMatch(line) || _bullet.hasMatch(line)) return false;
    return RegExp(r'[.!?؟](?:\s|$)').hasMatch(line);
  }

  bool _isJunk(String line) {
    if (_embeddedPayload.hasMatch(line) && line.length > 120) return true;
    if (line.length > 400 && _jsonField.hasMatch(line)) return true;
    return false;
  }

  String _cleanLine(String line) {
    var cleaned = line.trim();
    cleaned = cleaned.replaceAll(RegExp(r'^\*\*|\*\*$'), '').trim();
    cleaned = cleaned.replaceFirst(_leadingDecoration, '');
    return cleaned.replaceAll(RegExp(r'\*\*'), '').trim();
  }

  String _normalizeHeading(String line) {
    return line.toLowerCase().replaceAll(':', '').replaceAll('：', '').trim();
  }
}

enum _Section { unknown, ingredients, instructions }
