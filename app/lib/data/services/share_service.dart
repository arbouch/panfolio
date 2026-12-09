import 'dart:ui' show Locale;

import 'package:share_plus/share_plus.dart';

import '../../core/utils/aisle_catalog.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/grocery.dart';
import '../../domain/entities/recipe.dart';
import '../../l10n/app_strings.dart';

class ShareService {
  String buildRecipeText(Recipe recipe, {Locale locale = const Locale('en')}) {
    final buffer = StringBuffer()
      ..writeln(recipe.title)
      ..writeln();

    if (recipe.description != null && recipe.description!.isNotEmpty) {
      buffer
        ..writeln(recipe.description)
        ..writeln();
    }

    if (recipe.ingredients.isNotEmpty) {
      buffer.writeln(AppStrings.tr(locale, 'Ingredients'));
      for (final ingredient in recipe.ingredients) {
        final quantity = formatQuantityWithUnit(
          ingredient.quantity,
          ingredient.unit,
        );
        final name = ingredient.name;
        final note = ingredient.note;
        final line = [
          if (quantity.isNotEmpty) quantity,
          name,
          if (note != null && note.isNotEmpty) '($note)',
        ].join(' ');
        buffer.writeln('• $line');
      }
      buffer.writeln();
    }

    if (recipe.instructions.isNotEmpty) {
      buffer.writeln(AppStrings.tr(locale, 'Instructions'));
      for (var i = 0; i < recipe.instructions.length; i++) {
        buffer.writeln('${i + 1}. ${recipe.instructions[i]}');
      }
      buffer.writeln();
    }

    if (recipe.sourceUrl != null && recipe.sourceUrl!.isNotEmpty) {
      buffer
        ..writeln(
          AppStrings.tr(
            locale,
            'Source: {url}',
            args: {'url': recipe.sourceUrl},
          ),
        )
        ..writeln();
    }

    buffer.writeln(AppStrings.tr(locale, 'Shared from Panfolio'));
    return buffer.toString().trim();
  }

  String buildGroceryText(
    GroceryList list, {
    Locale locale = const Locale('en'),
  }) {
    final items = list.items.where((item) => !item.checked).toList();
    final groups = <String, List<GroceryItem>>{};
    for (final item in items) {
      final aisle = (item.aisle == null || item.aisle!.isEmpty)
          ? AisleCatalog.classify(item.name)
          : item.aisle!;
      groups.putIfAbsent(aisle, () => []).add(item);
    }
    final aisles = groups.keys.toList()..sort(AisleCatalog.compareAisles);

    final buffer = StringBuffer()
      ..writeln(list.name)
      ..writeln(AppStrings.count(locale, 'item', items.length))
      ..writeln();

    for (final aisle in aisles) {
      final displayAisle = AppStrings.aisle(locale, aisle);
      buffer
        ..writeln(displayAisle)
        ..writeln('—' * displayAisle.length);
      for (final item in groups[aisle]!) {
        final quantity = formatQuantityWithUnit(item.quantity, item.unit);
        buffer.writeln(
          '• ${[if (quantity.isNotEmpty) quantity, item.name].join(' ')}',
        );
      }
      buffer.writeln();
    }

    buffer.writeln(AppStrings.tr(locale, 'Shared from Panfolio'));
    return buffer.toString().trim();
  }

  Future<ShareResult> shareRecipe(
    Recipe recipe, {
    Locale locale = const Locale('en'),
  }) {
    return SharePlus.instance.share(
      ShareParams(
        text: buildRecipeText(recipe, locale: locale),
        subject: recipe.title,
      ),
    );
  }

  Future<ShareResult> shareGroceryList(
    GroceryList list, {
    Locale locale = const Locale('en'),
  }) {
    return SharePlus.instance.share(
      ShareParams(
        text: buildGroceryText(list, locale: locale),
        subject: list.name,
      ),
    );
  }

  Future<ShareResult> shareText(String text, {String? subject}) {
    return SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}
