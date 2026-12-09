// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Panfolio';

  @override
  String get recipes => 'Recettes';

  @override
  String get cookbooks => 'Livres de recettes';

  @override
  String get groceryList => 'Liste de courses';

  @override
  String get mealPlanner => 'Planificateur de repas';

  @override
  String get settings => 'Paramètres';
}
