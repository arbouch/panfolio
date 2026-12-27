import 'package:flutter/widgets.dart';

class AppStrings {
  static final RegExp _placeholder = RegExp(r'\{(\w+)\}');

  static String tr(
    Locale locale,
    String key, {
    Map<String, Object?> args = const {},
  }) {
    final value = _translations(locale)?[key] ?? key;
    return _fill(value, args);
  }

  static String count(
    Locale locale,
    String noun,
    int count, {
    Map<String, Object?> args = const {},
  }) {
    final category = _pluralCategory(locale.languageCode, count);
    final translations = _translations(locale);
    final value =
        translations?['count.$noun.$category'] ??
        translations?['count.$noun.other'] ??
        _en['count.$noun.$category'] ??
        _en['count.$noun.other'] ??
        '$count';
    return _fill(value, {'count': count, ...args});
  }

  static String minutes(Locale locale, int? minutes) {
    if (minutes == null || minutes <= 0) return '';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    switch (locale.languageCode) {
      case 'fr':
        if (hours > 0 && rest > 0) return '$hours h $rest min';
        if (hours > 0) return '$hours h';
        return '$minutes min';
      case 'ar':
        if (hours == 1) {
          return rest > 0 ? 'ساعة و$rest دقيقة' : 'ساعة';
        }
        if (hours == 2) {
          return rest > 0 ? 'ساعتان و$rest دقيقة' : 'ساعتان';
        }
        if (hours > 2) {
          return rest > 0 ? '$hours ساعات و$rest دقيقة' : '$hours ساعات';
        }
        return '$minutes دقيقة';
      default:
        if (hours > 0 && rest > 0) return '$hours h $rest min';
        if (hours > 0) return '$hours h';
        return '$minutes min';
    }
  }

  static String duration(Locale locale, Duration duration) {
    if (duration.inSeconds < 60) {
      final seconds = duration.inSeconds;
      switch (locale.languageCode) {
        case 'fr':
          return '$seconds s';
        case 'ar':
          return '$seconds ثانية';
        default:
          return '$seconds sec';
      }
    }
    return minutes(locale, duration.inMinutes);
  }

  static String aisle(Locale locale, String aisle) => tr(locale, aisle);

  static String serviceMessage(Locale locale, String message) {
    final trimmed = message.trim();
    final translated = tr(locale, trimmed);
    if (translated != trimmed) return translated;

    final scraperStatus = RegExp(
      r'^Scraper service returned (.+)\.$',
    ).firstMatch(trimmed);
    if (scraperStatus != null) {
      return tr(
        locale,
        'Scraper service returned {status}.',
        args: {'status': scraperStatus.group(1)},
      );
    }

    final socialLink = RegExp(
      r'^No recipe could be read from this (.+) link\. Open the post, copy '
      r'its caption or description, and paste it into the caption box below\.$',
    ).firstMatch(trimmed);
    if (socialLink != null) {
      return tr(
        locale,
        'No recipe could be read from this {platform} link. Open the post, '
        'copy its caption or description, and paste it into the caption box '
        'below.',
        args: {'platform': socialLink.group(1)},
      );
    }

    return trimmed;
  }

  static String _fill(String value, Map<String, Object?> args) {
    if (args.isEmpty) return value;
    return value.replaceAllMapped(_placeholder, (match) {
      final key = match.group(1)!;
      return args.containsKey(key) ? '${args[key]}' : match.group(0)!;
    });
  }

  static Map<String, String>? _translations(Locale locale) {
    switch (locale.languageCode) {
      case 'fr':
        return _fr;
      case 'ar':
        return _ar;
      default:
        return null;
    }
  }

  static String _pluralCategory(String languageCode, int count) {
    if (languageCode == 'ar') {
      if (count == 0) return 'zero';
      if (count == 1) return 'one';
      if (count == 2) return 'two';
      final mod100 = count % 100;
      if (mod100 >= 3 && mod100 <= 10) return 'few';
      if (mod100 >= 11 && mod100 <= 99) return 'many';
      return 'other';
    }
    if (count == 1 || (languageCode == 'fr' && count == 0)) return 'one';
    return 'other';
  }

  static const Map<String, String> _en = {
    'count.recipe.one': '{count} recipe',
    'count.recipe.other': '{count} recipes',
    'count.ingredient.one': '{count} ingredient',
    'count.ingredient.other': '{count} ingredients',
    'count.step.one': '{count} step',
    'count.step.other': '{count} steps',
    'count.serving.one': '{count} serving',
    'count.serving.other': '{count} servings',
    'count.item.one': '{count} item',
    'count.item.other': '{count} items',
    'count.aisle.one': '{count} aisle',
    'count.aisle.other': '{count} aisles',
    'count.cookbook.one': '{count} cookbook',
    'count.cookbook.other': '{count} cookbooks',
    'count.mealPlanEntry.one': '{count} meal-plan entry',
    'count.mealPlanEntry.other': '{count} meal-plan entries',
    'count.weightEntry.one': '{count} weight entry',
    'count.weightEntry.other': '{count} weight entries',
    'count.waterLog.one': '{count} water log',
    'count.waterLog.other': '{count} water logs',
    'count.groceryList.one': '{count} grocery list',
    'count.groceryList.other': '{count} grocery lists',
    'count.timeCooked.one': 'Cooked {count} time',
    'count.timeCooked.other': 'Cooked {count} times',
  };

  static const Map<String, String> _fr = {
    'System': 'Système',
    'English': 'Anglais',
    'Français': 'Français',
    'العربية': 'العربية',
    'Language': 'Langue',
    'Theme': 'Thème',
    'Appearance': 'Apparence',
    'Measurement units': 'Unités de mesure',
    'Metric': 'Métrique',
    'Imperial': 'Impérial',
    'Settings': 'Paramètres',
    'Library': 'Bibliothèque',
    'Recipes': 'Recettes',
    'Health': 'Santé',
    'Sync': 'Synchronisation',
    'Data': 'Données',
    'About': 'À propos',
    'Privacy': 'Confidentialité',
    'Cancel': 'Annuler',
    'Save': 'Enregistrer',
    'Delete': 'Supprimer',
    'Edit': 'Modifier',
    'Add': 'Ajouter',
    'Done': 'Terminé',
    'Create': 'Créer',
    'Rename': 'Renommer',
    'Next': 'Suivant',
    'Previous': 'Précédent',
    'Finish': 'Terminer',
    'Start': 'Démarrer',
    'Pause': 'Pause',
    'Reset': 'Réinitialiser',
    'Clear': 'Effacer',
    'Skip': 'Ignorer',
    'Get started': 'Commencer',
    'Today': 'Aujourd’hui',
    'Not now': 'Plus tard',
    'Working...': 'En cours...',
    'View': 'Voir',
    'Groceries': 'Courses',
    'Restore': 'Restaurer',
    'Export': 'Exporter',
    'Ingredients': 'Ingrédients',
    'Instructions': 'Instructions',
    'Notes': 'Notes',
    'Calories': 'Calories',
    'Protein': 'Protéines',
    'Carbs': 'Glucides',
    'Fat': 'Lipides',
    '{nutrient} {value} g': '{nutrient} {value} g',
    '{value} / {target} {unit}': '{value} / {target} {unit}',
    '{value} {unit}': '{value} {unit}',
    'g': 'g',
    'kcal': 'kcal',
    'kg': 'kg',
    'lb': 'lb',
    'cm': 'cm',
    'in': 'po',
    'Custom': 'Personnalisé',
    'Estimated': 'Estimé',
    'Favorite': 'Favori',
    'Favorites': 'Favoris',
    'All': 'Toutes',
    'Sort': 'Trier',
    'Share': 'Partager',
    'Plan': 'Planifier',
    'Undo': 'Annuler',
    'List': 'Liste',
    'Meal': 'Repas',
    'Item': 'Article',
    'Quantity': 'Quantité',
    'Unit': 'Unité',
    'Name': 'Nom',
    'Description': 'Description',
    'Author': 'Auteur',
    'Servings': 'Portions',
    'Tags': 'Étiquettes',
    'Categories': 'Catégories',
    'Age': 'Âge',
    'Sex': 'Sexe',
    'Maintain': 'Maintenir',
    'Lose weight': 'Perdre du poids',
    'Gain weight': 'Prendre du poids',
    'Female': 'Femme',
    'Male': 'Homme',
    'Prefer not to say': 'Je préfère ne pas répondre',
    'Sedentary': 'Sédentaire',
    'Lightly active': 'Légèrement actif',
    'Moderately active': 'Modérément actif',
    'Very active': 'Très actif',
    'Athlete': 'Athlète',
    'Desk job, little exercise': 'Travail de bureau, peu d’exercice',
    'Light exercise 1–3 days a week': 'Exercice léger 1 à 3 jours par semaine',
    'Exercise 3–5 days a week': 'Exercice 3 à 5 jours par semaine',
    'Hard exercise 6–7 days a week': 'Exercice intense 6 à 7 jours par semaine',
    'Training twice a day or physical job':
        'Deux entraînements par jour ou métier physique',
    'Breakfast': 'Petit-déjeuner',
    'Lunch': 'Déjeuner',
    'Dinner': 'Dîner',
    'Snack': 'Collation',
    'Light': 'Clair',
    'Dark': 'Sombre',
    'Produce': 'Fruits et légumes',
    'Bakery': 'Boulangerie',
    'Meat & Seafood': 'Viande et fruits de mer',
    'Dairy & Eggs': 'Produits laitiers et œufs',
    'Frozen': 'Surgelés',
    'Pantry': 'Épicerie',
    'Spices & Baking': 'Épices et pâtisserie',
    'Beverages': 'Boissons',
    'Household': 'Maison',
    'Other': 'Autre',
    'Added manually': 'Ajouté manuellement',
    'Deleted recipe': 'Recette supprimée',
    'Health & goals': 'Santé et objectifs',
    'Calorie target, macros, weight progress and water intake':
        'Objectif calorique, macronutriments, suivi du poids et hydratation',
    'Backup & restore': 'Sauvegarde et restauration',
    'Export or import all your Panfolio data':
        'Exportez ou importez toutes vos données Panfolio',
    'Clear all data': 'Effacer toutes les données',
    'Remove recipes, cookbooks, grocery lists, meal plans and health data':
        'Supprime les recettes, livres de recettes, listes de courses, menus et données de santé',
    'Version 1.0.0 · Offline-first recipe manager':
        'Version 1.0.0 · Gestionnaire de recettes hors ligne',
    'Clear all data?': 'Effacer toutes les données ?',
    'All recipes, cookbooks, grocery lists, meal plans and health data will be deleted from this device. This cannot be undone.':
        'Toutes les recettes, livres de recettes, listes de courses, menus et données de santé seront supprimés de cet appareil. Cette action est irréversible.',
    'Delete everything': 'Tout supprimer',
    'All data cleared.': 'Toutes les données ont été effacées.',
    'Backup saved: {name}': 'Sauvegarde enregistrée : {name}',
    'Backup shared: {name}': 'Sauvegarde partagée : {name}',
    'Backup downloaded: {name}': 'Sauvegarde téléchargée : {name}',
    'Backup exported: {name}': 'Sauvegarde exportée : {name}',
    'Backup share cancelled. The file was not saved outside the app.':
        'Partage de la sauvegarde annulé. Le fichier n’a pas été enregistré en dehors de l’application.',
    'The backup file was created, but the share sheet could not be opened.':
        'Le fichier de sauvegarde a été créé, mais la feuille de partage n’a pas pu être ouverte.',
    'Could not export: {error}': 'Impossible d’exporter : {error}',
    'Backup JSON copied to clipboard.':
        'JSON de sauvegarde copié dans le presse-papiers.',
    'Restore backup?': 'Restaurer la sauvegarde ?',
    'This backup contains:\n\n• {recipes}\n• {lists}\n• {plan}\n• {cookbooks}\n• {weights}\n\nYour current data will be replaced.':
        'Cette sauvegarde contient :\n\n• {recipes}\n• {lists}\n• {plan}\n• {cookbooks}\n• {weights}\n\nVos données actuelles seront remplacées.',
    'Backup restored.': 'Sauvegarde restaurée.',
    'Could not restore: {error}': 'Impossible de restaurer : {error}',
    'Your data': 'Vos données',
    'Create a portable JSON file containing all of your Panfolio data.':
        'Créez un fichier JSON portable contenant toutes vos données Panfolio.',
    'Export backup file': 'Exporter le fichier de sauvegarde',
    'Copy backup JSON': 'Copier le JSON de sauvegarde',
    'Last export: {name}': 'Dernier export : {name}',
    'Import a Panfolio JSON backup. This replaces the data currently on this device.':
        'Importez une sauvegarde JSON Panfolio. Cela remplace les données actuellement sur cet appareil.',
    'Choose backup file': 'Choisir un fichier de sauvegarde',
    'Cloud sync': 'Synchronisation cloud',
    'Local-first mode': 'Mode local prioritaire',
    'Not connected': 'Non connecté',
    'Panfolio stores everything on this device. This build does not include a cloud backend yet, so the sync switch only saves your preference. Your data is never uploaded.':
        'Panfolio stocke tout sur cet appareil. Cette version n’inclut pas encore de backend cloud ; l’interrupteur de synchronisation enregistre seulement votre préférence. Vos données ne sont jamais envoyées.',
    'Sync across devices': 'Synchroniser entre appareils',
    'On. A backend connection is still required for data to move between devices.':
        'Activée. Une connexion à un backend reste nécessaire pour transférer les données entre appareils.',
    'Off. Turn this on when a cloud backend is connected.':
        'Désactivée. Activez-la lorsqu’un backend cloud est connecté.',
    'iPhone and iPad': 'iPhone et iPad',
    'The app is cross-platform. Install the same build on iOS or iPadOS, then restore a backup or use sync once it is connected.':
        'L’application est multiplateforme. Installez la même version sur iOS ou iPadOS, puis restaurez une sauvegarde ou utilisez la synchronisation lorsqu’elle est connectée.',
    'Move data manually today': 'Transférer les données manuellement',
    'Export a backup file on this device and restore it on another. This works on web, Android, iOS, and desktop.':
        'Exportez un fichier de sauvegarde sur cet appareil et restaurez-le sur un autre. Cela fonctionne sur le web, Android, iOS et ordinateur.',
    'What real sync needs': 'Ce qu’il faut pour une vraie synchronisation',
    '1. A cloud project (Supabase or Firebase).':
        '1. Un projet cloud (Supabase ou Firebase).',
    '2. Project URL and API key added to the build.':
        '2. L’URL du projet et la clé API ajoutées à la version.',
    '3. A recipes table with row-level security.':
        '3. Une table de recettes avec sécurité au niveau des lignes.',
    'Once those exist, the sync preference can drive upload and download. Until then, backups are the safe way to move data.':
        'Une fois ces éléments en place, la préférence de synchronisation pourra gérer l’envoi et le téléchargement. D’ici là, les sauvegardes restent le moyen sûr de transférer les données.',
    'Import from web': 'Importer depuis le web',
    'Paste a recipe URL or page source':
        'Collez l’URL d’une recette ou le code source de la page',
    'Import from social media': 'Importer depuis les réseaux sociaux',
    'Instagram, Facebook, TikTok, YouTube, Pinterest':
        'Instagram, Facebook, TikTok, YouTube, Pinterest',
    'Paste or upload text': 'Coller ou importer du texte',
    'Notes, Google Docs, Notion, Evernote, or a file':
        'Notes, Google Docs, Notion, Evernote ou un fichier',
    'Describe a recipe': 'Décrire une recette',
    'Use your voice to draft a recipe':
        'Utilisez votre voix pour rédiger une recette',
    'Add manually': 'Ajouter manuellement',
    'Type your own recipe': 'Saisissez votre propre recette',
    'Import from photo': 'Importer depuis une photo',
    'Scan a page or handwritten recipe':
        'Scannez une page ou une recette manuscrite',
    'Show list': 'Afficher en liste',
    'Show grid': 'Afficher en grille',
    'Newest first': 'Plus récentes d’abord',
    'Title (A-Z)': 'Titre (A-Z)',
    'Recently cooked': 'Cuisinées récemment',
    'Add recipe': 'Ajouter une recette',
    'Search recipes, ingredients, tags':
        'Rechercher des recettes, ingrédients, étiquettes',
    'Your recipe library is empty': 'Votre bibliothèque de recettes est vide',
    'Import a recipe from the web, scan a photo, or add one manually to get started.':
        'Importez une recette depuis le web, scannez une photo ou ajoutez-en une manuellement pour commencer.',
    'No recipes found': 'Aucune recette trouvée',
    'Try a different search term or clear the filters.':
        'Essayez un autre terme de recherche ou effacez les filtres.',
    'Rename cookbook': 'Renommer le livre de recettes',
    '“{name}” will be removed. The recipes inside it stay in your library.':
        '« {name} » sera supprimé. Les recettes qu’il contient restent dans votre bibliothèque.',
    'Cookbooks': 'Livres de recettes',
    'New cookbook': 'Nouveau livre de recettes',
    'No cookbooks yet': 'Aucun livre de recettes',
    'Group recipes into cookbooks for holidays, weeknights, or any collection you like.':
        'Regroupez vos recettes dans des livres pour les fêtes, les repas de semaine ou toute autre collection.',
    'Create a cookbook': 'Créer un livre de recettes',
    'Edit cookbook': 'Modifier le livre de recettes',
    'Choose recipes': 'Choisir des recettes',
    'Your recipe library is empty. Add or import a recipe first.':
        'Votre bibliothèque de recettes est vide. Ajoutez ou importez d’abord une recette.',
    '{name} removed from cookbook.':
        '{name} a été retiré du livre de recettes.',
    'Cookbook': 'Livre de recettes',
    'Cookbook not found': 'Livre de recettes introuvable',
    'It may have been deleted.': 'Il a peut-être été supprimé.',
    'Back to cookbooks': 'Retour aux livres de recettes',
    'Delete cookbook': 'Supprimer le livre de recettes',
    'Add recipes': 'Ajouter des recettes',
    'This cookbook is empty': 'Ce livre de recettes est vide',
    'Add recipes from your library to build this collection.':
        'Ajoutez des recettes de votre bibliothèque pour constituer cette collection.',
    'Remove from cookbook': 'Retirer du livre de recettes',
    'Give your cookbook a name.': 'Donnez un nom à votre livre de recettes.',
    'Weeknight dinners': 'Dîners de semaine',
    'Description (optional)': 'Description (facultatif)',
    'Quick meals the whole family loves':
        'Repas rapides que toute la famille adore',
    'All your recipes, one place': 'Toutes vos recettes, au même endroit',
    'Keep family favourites, handwritten cards and saved links together in a fast, searchable library.':
        'Regroupez les favoris de la famille, les fiches manuscrites et les liens enregistrés dans une bibliothèque rapide et consultable.',
    'Bring recipes in from anywhere': 'Importez des recettes de partout',
    'Import from a website URL, scan a cookbook page, or type your own. Panfolio pulls out ingredients and steps automatically.':
        'Importez depuis l’URL d’un site, scannez une page de livre ou saisissez votre recette. Panfolio extrait automatiquement les ingrédients et les étapes.',
    'Cook without distractions': 'Cuisinez sans distractions',
    'Everything works offline. Scale portions, build grocery lists, plan your week and cook hands-free.':
        'Tout fonctionne hors ligne. Ajustez les portions, créez des listes de courses, planifiez votre semaine et cuisinez mains libres.',
    'Recipe not found': 'Recette introuvable',
    'Edit recipe': 'Modifier la recette',
    'Mark as cooked': 'Marquer comme cuisinée',
    'Add to cookbook': 'Ajouter au livre de recettes',
    'Marked as cooked': 'Marquée comme cuisinée',
    'Prep {time}': 'Préparation {time}',
    'Cook {time}': 'Cuisson {time}',
    'View original recipe': 'Voir la recette d’origine',
    'Fewer servings': 'Moins de portions',
    'More servings': 'Plus de portions',
    'No ingredients added.': 'Aucun ingrédient ajouté.',
    'No instructions added.': 'Aucune instruction ajoutée.',
    'Start cooking': 'Commencer la cuisson',
    'Meal plan': 'Menu',
    'Could not share: {error}': 'Impossible de partager : {error}',
    'Nutrition': 'Nutrition',
    'Edit nutrition': 'Modifier la nutrition',
    'Not enough measurable ingredients to estimate nutrition. Tap the edit icon to add values yourself.':
        'Pas assez d’ingrédients mesurables pour estimer la nutrition. Touchez l’icône de modification pour saisir les valeurs.',
    'Your values (per serving).': 'Vos valeurs (par portion).',
    'Your values.': 'Vos valeurs.',
    "Grandma's tomato soup": 'La soupe de tomates de grand-mère',
    'Estimated per serving from the ingredient list. Values will vary by brand and portion.':
        'Estimation par portion à partir de la liste des ingrédients. Les valeurs varient selon la marque et la portion.',
    'Estimated total from the ingredient list. Values will vary by brand and portion.':
        'Estimation totale à partir de la liste des ingrédients. Les valeurs varient selon la marque et la portion.',
    'Create & add': 'Créer et ajouter',
    'Added to {name}': 'Ajouté à {name}',
    'Add to cookbooks': 'Ajouter à des livres de recettes',
    'Cookbooks updated': 'Livres de recettes mis à jour',
    'Delete recipe?': 'Supprimer la recette ?',
    '"{title}" will be removed from your library.':
        '« {title} » sera supprimée de votre bibliothèque.',
    'Add to grocery list': 'Ajouter à la liste de courses',
    '{name} ({count} items)': '{name} ({count} articles)',
    '+ New list': '+ Nouvelle liste',
    'Added {count} items to {name}': '{count} articles ajoutés à {name}',
    'Add to meal plan': 'Ajouter au menu',
    'Added to meal plan': 'Ajouté au menu',
    'Nutrition values': 'Valeurs nutritionnelles',
    'Enter values for one serving. Leave a field empty to skip it.':
        'Saisissez les valeurs pour une portion. Laissez un champ vide pour l’ignorer.',
    'Calories (kcal)': 'Calories (kcal)',
    'Protein (g)': 'Protéines (g)',
    'Carbs (g)': 'Glucides (g)',
    'Fat (g)': 'Lipides (g)',
    'Use estimate': 'Utiliser l’estimation',
    'New recipe': 'Nouvelle recette',
    'Save changes': 'Enregistrer les modifications',
    'Imported recipe': 'Recette importée',
    'Ingredients preview': 'Aperçu des ingrédients',
    'Save recipe': 'Enregistrer la recette',
    'Save & edit': 'Enregistrer et modifier',
    '+ {count} more': '+ {count} de plus',
    'Title *': 'Titre *',
    'Grandma’s tomato soup': 'La soupe de tomates de grand-mère',
    'Please enter a title': 'Veuillez saisir un titre',
    'Prep minutes': 'Minutes de préparation',
    'Cook minutes': 'Minutes de cuisson',
    'Total minutes': 'Minutes au total',
    'Image URL': 'URL de l’image',
    'Source URL': 'URL de la source',
    'Separate with commas, e.g. Dinner, Italian':
        'Séparez par des virgules, par ex. Dîner, italien',
    'Separate with commas': 'Séparez par des virgules',
    'One ingredient per line. Quantities and units are detected automatically.':
        'Un ingrédient par ligne. Les quantités et unités sont détectées automatiquement.',
    'One step per line.': 'Une étape par ligne.',
    'Enter a number': 'Saisissez un nombre',
    '2 cups flour\n1 tbsp olive oil\nSalt and pepper':
        '2 tasses de farine\n1 c. à soupe d’huile d’olive\nSel et poivre',
    'Chop the onions.\nSauté until golden.':
        'Émincez les oignons.\nFaites sauter jusqu’à coloration dorée.',
    'Stop reading aloud': 'Arrêter la lecture',
    'Read steps aloud': 'Lire les étapes à voix haute',
    'Stop hands-free mode': 'Arrêter le mode mains libres',
    'Hands-free voice': 'Voix mains libres',
    'Timer': 'Minuteur',
    'Step {index} of {total}': 'Étape {index} sur {total}',
    'No steps': 'Aucune étape',
    'This recipe has no instructions yet. Add steps by editing the recipe.':
        'Cette recette n’a pas encore d’instructions. Ajoutez des étapes en modifiant la recette.',
    'Suggested timers': 'Minuteurs suggérés',
    'Nice! Marked as cooked.': 'Parfait ! Marquée comme cuisinée.',
    'Text-to-speech is not available on this device.':
        'La synthèse vocale n’est pas disponible sur cet appareil.',
    'Speech recognition is not available. Use Chrome on the web, allow microphone access, or check your device settings.':
        'La reconnaissance vocale n’est pas disponible. Utilisez Chrome sur le web, autorisez le microphone ou vérifiez les réglages de votre appareil.',
    'Voice input stopped: {message}': 'Saisie vocale arrêtée : {message}',
    'Voice input: {message}': 'Saisie vocale : {message}',
    'Step {index}. {step}.{timers}': 'Étape {index}. {step}.{timers}',
    ' Suggested timer: {timers}.': ' Minuteur suggéré : {timers}.',
    'No ingredients listed.': 'Aucun ingrédient indiqué.',
    'Timer finished.': 'Minuteur terminé.',
    'Timer finished!': 'Minuteur terminé !',
    '{count} min': '{count} min',
    'Order groceries': 'Commander les courses',
    'New list': 'Nouvelle liste',
    'Rename list': 'Renommer la liste',
    'Clear checked': 'Effacer les articles cochés',
    'Delete list': 'Supprimer la liste',
    'Add item': 'Ajouter un article',
    'No grocery lists yet': 'Aucune liste de courses',
    'Create a list here, or add ingredients straight from any recipe.':
        'Créez une liste ici ou ajoutez des ingrédients directement depuis une recette.',
    'Create list': 'Créer une liste',
    '{name} ({count} left)': '{name} ({count} restants)',
    '{count} left · {done} done': '{count} restants · {done} terminés',
    'By aisle': 'Par rayon',
    'By recipe': 'Par recette',
    'This list is empty': 'Cette liste est vide',
    'Add an item, or open a recipe and tap "Groceries".':
        'Ajoutez un article ou ouvrez une recette et touchez « Courses ».',
    'Delete item': 'Supprimer l’article',
    'New grocery list': 'Nouvelle liste de courses',
    'Delete list?': 'Supprimer la liste ?',
    '"{name}" and its items will be removed.':
        '« {name} » et ses articles seront supprimés.',
    'Shopping list copied.': 'Liste de courses copiée.',
    'Could not open {name}.': 'Impossible d’ouvrir {name}.',
    '{name} could not be opened. Copy your list instead.':
        'Impossible d’ouvrir {name}. Copiez plutôt votre liste.',
    'No grocery list yet': 'Aucune liste de courses',
    'Add ingredients to a list first, then come back to order.':
        'Ajoutez d’abord des ingrédients à une liste, puis revenez pour commander.',
    'Everything is checked off': 'Tout est coché',
    'There are no unchecked items in {name}.':
        'Il n’y a aucun article non coché dans {name}.',
    'Back to groceries': 'Retour aux courses',
    'Shop {name}': 'Faire les courses : {name}',
    '{items} across {aisles}. Copy or share the list, then open a delivery partner to check out.':
        '{items} répartis sur {aisles}. Copiez ou partagez la liste, puis ouvrez un partenaire de livraison pour finaliser.',
    'Copy list': 'Copier la liste',
    'Share list': 'Partager la liste',
    'Your basket': 'Votre panier',
    'Delivery partners': 'Partenaires de livraison',
    'Panfolio hands your list to the retailer of your choice. Availability, prices, and checkout are handled by them.':
        'Panfolio transmet votre liste au commerçant de votre choix. La disponibilité, les prix et le paiement sont gérés par lui.',
    'Grocery delivery in many regions':
        'Livraison de courses dans de nombreuses régions',
    'Pickup and delivery': 'Retrait et livraison',
    'Groceries delivered with Amazon': 'Courses livrées avec Amazon',
    'UK delivery and collection': 'Livraison et retrait au Royaume-Uni',
    'Meal planner': 'Planificateur de menus',
    'P {protein} g · C {carbs} g · F {fat} g':
        'P {protein} g · G {carbs} g · L {fat} g',
    '~{calories} kcal · P {protein} g · C {carbs} g · F {fat} g':
        '~{calories} kcal · P {protein} g · G {carbs} g · L {fat} g',
    '~{calories} kcal': '~{calories} kcal',
    '{calories} / {target} kcal': '{calories} / {target} kcal',
    'Add a recipe first.': 'Ajoutez d’abord une recette.',
    'Choose for {meal}': 'Choisir pour {meal}',
    '{calories} kcal per day · {maintenance} kcal maintenance':
        '{calories} kcal par jour · {maintenance} kcal d’entretien',
    'Goal weight reached': 'Poids objectif atteint',
    '{remaining} {unit} to go': 'Encore {remaining} {unit}',
    'Today’s planned meals': 'Repas prévus aujourd’hui',
    'Nothing planned yet. Add recipes in the meal planner to see your daily nutrition.':
        'Rien de prévu. Ajoutez des recettes dans le planificateur pour voir la nutrition quotidienne.',
    'Recipe removed': 'Recette supprimée',
    'Water intake': 'Hydratation',
    'Water goal': 'Objectif d’eau',
    '{total} / {goal} ml today': '{total} / {goal} ml aujourd’hui',
    '250 ml': '250 ml',
    '500 ml': '500 ml',
    'Weight progress': 'Progression du poids',
    'Set goal': 'Définir l’objectif',
    'Edit goal': 'Modifier l’objectif',
    'Log weight': 'Enregistrer le poids',
    'Log your weight to start tracking progress.':
        'Enregistrez votre poids pour commencer le suivi.',
    'Start {start} · Goal {target} {unit}':
        'Début {start} · Objectif {target} {unit}',
    'Delete entry': 'Supprimer l’entrée',
    'Daily water goal': 'Objectif d’eau quotidien',
    'Millilitres': 'Millilitres',
    'Weight (lb)': 'Poids (lb)',
    'Weight (kg)': 'Poids (kg)',
    'Set a nutrition goal': 'Définir un objectif nutritionnel',
    'Calculate a daily calorie target for weight loss, maintenance or gain, and see how your planned meals stack up.':
        'Calculez un objectif calorique quotidien pour perdre, maintenir ou prendre du poids, et comparez vos repas prévus.',
    'Calculate my target': 'Calculer mon objectif',
    'Nutrition values are estimates based on the ingredients in each recipe. They are not a substitute for medical or dietary advice.':
        'Les valeurs nutritionnelles sont des estimations basées sur les ingrédients de chaque recette. Elles ne remplacent pas un avis médical ou diététique.',
    'Set your goal': 'Définir votre objectif',
    'Panfolio uses the Mifflin–St Jeor formula to estimate your daily energy needs. These numbers are a starting point, not medical advice.':
        'Panfolio utilise la formule Mifflin–St Jeor pour estimer vos besoins énergétiques quotidiens. Ces chiffres sont un point de départ, pas un avis médical.',
    'Enter an age between 13 and 100.': 'Saisissez un âge entre 13 et 100 ans.',
    'Height ({unit})': 'Taille ({unit})',
    'Enter your height.': 'Saisissez votre taille.',
    'Enter {min}–{max} {unit}.': 'Saisissez {min}–{max} {unit}.',
    'Weight ({unit})': 'Poids ({unit})',
    'Enter your weight.': 'Saisissez votre poids.',
    'Goal weight ({unit})': 'Poids objectif ({unit})',
    'Enter a goal weight.': 'Saisissez un poids objectif.',
    'Activity level': 'Niveau d’activité',
    'Weekly change: {kg} kg ({lb} lb)':
        'Évolution hebdomadaire : {kg} kg ({lb} lb)',
    'Custom calorie target (optional)':
        'Objectif calorique personnalisé (facultatif)',
    'Leave empty to calculate automatically':
        'Laissez vide pour calculer automatiquement',
    'Fill in your details to see your target.':
        'Renseignez vos informations pour voir votre objectif.',
    '{calories} kcal per day': '{calories} kcal par jour',
    'Maintenance: {maintenance} kcal': 'Entretien : {maintenance} kcal',
    'Save goal': 'Enregistrer l’objectif',
    'Remove goal': 'Supprimer l’objectif',
    'Check the values and try again.': 'Vérifiez les valeurs et réessayez.',
    'Save recipes from social posts':
        'Enregistrez des recettes depuis les réseaux sociaux',
    'Paste a link from Instagram, Facebook, TikTok, YouTube, or Pinterest. Panfolio reads the post caption and any recipe data embedded in the page.':
        'Collez un lien Instagram, Facebook, TikTok, YouTube ou Pinterest. Panfolio lit la légende et les données de recette intégrées à la page.',
    'Share a post from TikTok, Instagram, YouTube, Facebook, or your browser, or paste a link below. Panfolio reads the caption and recipe data.':
        'Partagez une publication depuis TikTok, Instagram, YouTube, Facebook ou votre navigateur, ou collez un lien ci-dessous. Panfolio lit la légende et les données de la recette.',
    'Post or video link': 'Lien de publication ou de vidéo',
    'Reading post...': 'Lecture de la publication...',
    'Import from link': 'Importer depuis le lien',
    'Paste the caption instead': 'Coller plutôt la légende',
    'Social sites often block direct downloads. If the link cannot be read, open the post, copy its full caption, and paste it here.':
        'Les réseaux sociaux bloquent souvent les téléchargements directs. Si le lien ne peut pas être lu, ouvrez la publication, copiez toute la légende et collez-la ici.',
    'Creamy garlic pasta 🍝\n\nIngredients:\n250g pasta\n...\n\nMethod:\n1. Boil the pasta...':
        'Pâtes crémeuses à l’ail 🍝\n\nIngrédients :\n250 g de pâtes\n...\n\nMéthode :\n1. Faites bouillir les pâtes...',
    'Use pasted caption': 'Utiliser la légende collée',
    'Add manually instead': 'Ajouter manuellement à la place',
    'Paste a link to a post or video first.':
        'Collez d’abord un lien vers une publication ou une vidéo.',
    'Enter a valid link starting with http:// or https://.':
        'Saisissez un lien valide commençant par http:// ou https://.',
    'Could not import that link. Open the post, copy its caption, and paste it below.':
        'Impossible d’importer ce lien. Ouvrez la publication, copiez sa légende et collez-la ci-dessous.',
    'Paste the post caption or description first.':
        'Collez d’abord la légende ou la description de la publication.',
    'Could not find a recipe in that text. Copy the full caption, including the ingredient list.':
        'Aucune recette trouvée dans ce texte. Copiez toute la légende, y compris la liste des ingrédients.',
    'Recipe built from the pasted caption. Review it before saving.':
        'Recette créée à partir de la légende collée. Vérifiez-la avant d’enregistrer.',
    'Paste a recipe URL': 'Coller l’URL d’une recette',
    'Fetching...': 'Téléchargement...',
    'Fetch and import': 'Télécharger et importer',
    'Social media link': 'Lien de réseau social',
    'Describe with voice': 'Décrire à la voix',
    'Photo': 'Photo',
    'Trouble fetching? Paste the page source':
        'Problème de téléchargement ? Collez le code source',
    'Open the recipe page in your browser, view the page source, and paste it here. Parsing happens locally.':
        'Ouvrez la page de la recette dans votre navigateur, affichez le code source et collez-le ici. L’analyse se fait localement.',
    'Parse pasted HTML': 'Analyser le HTML collé',
    'Please paste a recipe URL.': 'Veuillez coller l’URL d’une recette.',
    'Please enter a valid URL starting with http:// or https://':
        'Veuillez saisir une URL valide commençant par http:// ou https://',
    '{message} Open the page, copy its HTML source, and paste it below instead.':
        '{message} Ouvrez la page, copiez son code HTML et collez-le ci-dessous.',
    'No recipe could be detected in that page. You can add it manually instead, or paste the page source below.':
        'Aucune recette n’a pu être détectée sur cette page. Vous pouvez l’ajouter manuellement ou coller le code source ci-dessous.',
    'No recipe could be detected in that page. You can add it manually instead.':
        'Aucune recette n’a pu être détectée sur cette page. Vous pouvez l’ajouter manuellement.',
    'Paste the page HTML source first.':
        'Collez d’abord le code source HTML de la page.',
    'Could not fetch that page. Some sites block direct downloads (especially in a browser). Open the page, copy its HTML source, and paste it below instead.':
        'Impossible de récupérer cette page. Certains sites bloquent les téléchargements directs (surtout dans un navigateur). Ouvrez la page, copiez son code HTML et collez-le ci-dessous.',
    'Bring in text from anywhere': 'Importez du texte de partout',
    'Copy recipe notes from Google Docs, Notion, Evernote, Apple Notes, email, or any other app. You can also upload a .txt, .md, or .html file.':
        'Copiez des notes de recette depuis Google Docs, Notion, Evernote, Apple Notes, un e-mail ou toute autre application. Vous pouvez aussi importer un fichier .txt, .md ou .html.',
    'Recipe text': 'Texte de la recette',
    'Grandma’s pancakes\n\nIngredients\n2 cups flour\n...\n\nInstructions\n1. Mix...':
        'Crêpes de grand-mère\n\nIngrédients\n2 tasses de farine\n...\n\nInstructions\n1. Mélangez...',
    'Paste from clipboard': 'Coller depuis le presse-papiers',
    'Upload file': 'Importer un fichier',
    'Source link (optional)': 'Lien source (facultatif)',
    'Reading...': 'Lecture...',
    'Detect recipe': 'Détecter la recette',
    'The clipboard does not contain any text.':
        'Le presse-papiers ne contient aucun texte.',
    'Text pasted. Tap “Detect recipe” to review it.':
        'Texte collé. Touchez « Détecter la recette » pour le vérifier.',
    'Could not read that file: {error}':
        'Impossible de lire ce fichier : {error}',
    'Paste or upload some recipe text first.':
        'Collez ou importez d’abord du texte de recette.',
    'Could not separate the recipe. Use clear headings such as "Ingredients" and "Instructions", or add the recipe manually.':
        'Impossible de séparer la recette. Utilisez des titres clairs comme « Ingrédients » et « Instructions », ou ajoutez la recette manuellement.',
    'Loaded {name}. Review the recipe before saving.':
        '{name} chargé. Vérifiez la recette avant d’enregistrer.',
    'Scan a recipe': 'Scanner une recette',
    'Take a clear, well-lit photo of a cookbook page or recipe card.':
        'Prenez une photo nette et bien éclairée d’une page de livre ou d’une fiche recette.',
    'Reading image...': 'Lecture de l’image...',
    'Choose photo': 'Choisir une photo',
    'Edit the detected text, or paste it manually.':
        'Modifiez le texte détecté ou collez-le manuellement.',
    'Paste the recipe text here...': 'Collez le texte de la recette ici...',
    'Text detected. Review it below before saving.':
        'Texte détecté. Vérifiez-le ci-dessous avant d’enregistrer.',
    'No text could be read from that image. Try a clearer photo or paste the text below.':
        'Aucun texte n’a pu être lu sur cette image. Essayez une photo plus nette ou collez le texte ci-dessous.',
    'Automatic text recognition is available on Android and iOS. On this platform, paste or type the recipe text below.':
        'La reconnaissance automatique de texte est disponible sur Android et iOS. Sur cette plateforme, collez ou saisissez le texte de la recette ci-dessous.',
    'Paste or type some recipe text first.':
        'Collez ou saisissez d’abord du texte de recette.',
    'Could not separate the recipe text. Try using clear section headings like "Ingredients" and "Instructions".':
        'Impossible de séparer le texte de la recette. Essayez des titres de section clairs comme « Ingrédients » et « Instructions ».',
    'Voice to recipe': 'Recette à la voix',
    'Describe what you want to cook': 'Décrivez ce que vous voulez cuisiner',
    'Say the dish name, then "Ingredients" and the amounts, then "Instructions" and the steps. Panfolio turns your words into an editable recipe.':
        'Dites le nom du plat, puis « Ingrédients » et les quantités, puis « Instructions » et les étapes. Panfolio transforme vos paroles en recette modifiable.',
    'Example: “Creamy tomato pasta. Ingredients: two hundred grams pasta, one cup tomato sauce, two tablespoons cream. Instructions: boil the pasta. Warm the sauce. Mix and serve.”':
        'Exemple : « Pâtes crémeuses à la tomate. Ingrédients : deux cents grammes de pâtes, une tasse de sauce tomate, deux cuillères à soupe de crème. Instructions : faites bouillir les pâtes. Réchauffez la sauce. Mélangez et servez. »',
    'Listening… speak naturally': 'Écoute… parlez naturellement',
    'Your words appear here...\n\nIngredients\n...\n\nInstructions\n...':
        'Vos paroles apparaissent ici...\n\nIngrédients\n...\n\nInstructions\n...',
    'Stop listening': 'Arrêter l’écoute',
    'Start speaking': 'Commencer à parler',
    'Build recipe': 'Créer la recette',
    'Speech recognition is not available. Use Chrome on the web, allow microphone access, or type your recipe below.':
        'La reconnaissance vocale n’est pas disponible. Utilisez Chrome sur le web, autorisez le microphone ou saisissez votre recette ci-dessous.',
    'Say or type your recipe first.':
        'Dites ou saisissez d’abord votre recette.',
    'Could not build a recipe from that. Try saying "Ingredients", then the amounts, then "Instructions", then the steps.':
        'Impossible de créer une recette à partir de cela. Essayez de dire « Ingrédients », puis les quantités, puis « Instructions », puis les étapes.',
    'Saved as a draft: add ingredients and steps in the editor.':
        'Enregistrée comme brouillon : ajoutez les ingrédients et les étapes dans l’éditeur.',
    'Audio is handled by your device or browser speech service. Panfolio stores only the text you keep.':
        'L’audio est traité par le service vocal de votre appareil ou navigateur. Panfolio ne conserve que le texte que vous gardez.',
    'Describing a recipe': 'Décrire une recette',
    'Your recipe': 'Votre recette',
    'Add recipe manually': 'Ajouter une recette manuellement',
    'No saved recipes': 'Aucune recette enregistrée',
    'There was a problem': 'Un problème est survenu',
    'Not found': 'Introuvable',
    'That page does not exist.': 'Cette page n’existe pas.',
    'Go to library': 'Aller à la bibliothèque',
    'The selected file could not be read.':
        'Le fichier sélectionné n’a pas pu être lu.',
    'That file is empty.': 'Ce fichier est vide.',
    'Backup file is not valid JSON.':
        'Le fichier de sauvegarde JSON est invalide.',
    'This file is not a Panfolio backup.':
        'Ce fichier n’est pas une sauvegarde Panfolio.',
    'No scraper service is configured.':
        'Aucun service d’extraction n’est configuré.',
    'Scraper service returned no HTML.':
        'Le service d’extraction n’a renvoyé aucun HTML.',
    'Scraper service returned {status}.':
        'Le service d’extraction a renvoyé {status}.',
    'The scraper service could not be reached. Check SCRAPER_URL and the service logs.':
        'Le service d’extraction est inaccessible. Vérifiez SCRAPER_URL et les journaux du service.',
    'The scraper service returned an unexpected response.':
        'Le service d’extraction a renvoyé une réponse inattendue.',
    'The page returned no content.': 'La page n’a renvoyé aucun contenu.',
    'The page could not be downloaded directly from this device.':
        'La page n’a pas pu être téléchargée directement depuis cet appareil.',
    'The page could not be downloaded directly from this device. Panfolio used whatever preview information was available.':
        'La page n’a pas pu être téléchargée directement depuis cet appareil. Panfolio a utilisé les informations d’aperçu disponibles.',
    'No structured recipe data was found, so the post caption was used. Review the ingredients and steps before saving.':
        'Aucune donnée de recette structurée n’a été trouvée ; la légende a été utilisée. Vérifiez les ingrédients et les étapes avant d’enregistrer.',
    'No ingredient list was found in the post. Add the ingredients in the editor before saving.':
        'Aucune liste d’ingrédients n’a été trouvée dans la publication. Ajoutez les ingrédients dans l’éditeur avant d’enregistrer.',
    'No recipe could be read from this {platform} link. Open the post, copy its caption or description, and paste it into the caption box below.':
        'Aucune recette n’a pu être lue depuis ce lien {platform}. Ouvrez la publication, copiez sa légende ou sa description et collez-la dans la zone ci-dessous.',
    'Source: {url}': 'Source : {url}',
    'Shared from Panfolio': 'Partagé depuis Panfolio',
    'No recipe could be read from this {platform} link.':
        'Aucune recette n’a pu être lue depuis ce lien {platform}.',
    'Could not import that link.': 'Impossible d’importer ce lien.',
    'Could not fetch that page.': 'Impossible de récupérer cette page.',
    'Something went wrong.': 'Un problème est survenu.',
    'No lists yet': 'Aucune liste',
    'Recipe': 'Recette',
    'Recipes in this cookbook': 'Recettes de ce livre',
    'Manage': 'Gérer',
    'Close': 'Fermer',
    'OK': 'OK',
    'Yes': 'Oui',
    'No': 'Non',
    'Retry': 'Réessayer',
    'Search': 'Rechercher',
    'Loading...': 'Chargement...',
    'No results': 'Aucun résultat',
    'Add ingredients': 'Ajouter des ingrédients',
    'Add steps': 'Ajouter des étapes',
    'Delete recipe': 'Supprimer la recette',
    'Delete cookbook?': 'Supprimer le livre de recettes ?',
    'Remove': 'Retirer',
    'Share recipe': 'Partager la recette',
    'View recipe': 'Voir la recette',
    'Edit list': 'Modifier la liste',
    'New': 'Nouveau',
    'Tomorrow': 'Demain',
    'Yesterday': 'Hier',
    'Never': 'Jamais',
    'At': 'À',
    'of': 'sur',
    'and': 'et',
    'or': 'ou',
    'count.recipe.one': '{count} recette',
    'count.recipe.other': '{count} recettes',
    'count.ingredient.one': '{count} ingrédient',
    'count.ingredient.other': '{count} ingrédients',
    'count.step.one': '{count} étape',
    'count.step.other': '{count} étapes',
    'count.serving.one': '{count} portion',
    'count.serving.other': '{count} portions',
    'count.item.one': '{count} article',
    'count.item.other': '{count} articles',
    'count.aisle.one': '{count} rayon',
    'count.aisle.other': '{count} rayons',
    'count.cookbook.one': '{count} livre de recettes',
    'count.cookbook.other': '{count} livres de recettes',
    'count.mealPlanEntry.one': '{count} entrée de menu',
    'count.mealPlanEntry.other': '{count} entrées de menu',
    'count.weightEntry.one': '{count} relevé de poids',
    'count.weightEntry.other': '{count} relevés de poids',
    'count.waterLog.one': '{count} relevé d’eau',
    'count.waterLog.other': '{count} relevés d’eau',
    'count.groceryList.one': '{count} liste de courses',
    'count.groceryList.other': '{count} listes de courses',
    'count.timeCooked.one': 'Cuisinée {count} fois',
    'count.timeCooked.other': 'Cuisinée {count} fois',
    'A calm home for everything you cook.':
        'Un foyer paisible pour tout ce que vous cuisinez.',
    'Clear search': 'Effacer la recherche',
    'Decrease {label}': 'Diminuer {label}',
    'Increase {label}': 'Augmenter {label}',
    'A cloud project, such as Supabase or Firebase.':
        'Un projet cloud, comme Supabase ou Firebase.',
    'A project URL and API key added to the build.':
        'Une URL de projet et une clé API ajoutées à la compilation.',
    'A recipes table with row-level security.':
        'Une table de recettes avec sécurité au niveau des lignes.',
    'About you': 'À propos de vous',
    'Add a recipe': 'Ajouter une recette',
    'Add to favorites': 'Ajouter aux favoris',
    'Anything worth remembering for next time.':
        'Tout ce qui mérite d’être retenu pour la prochaine fois.',
    'Basics': 'L’essentiel',
    'Bring any recipe home': 'Ramenez toutes les recettes chez vous',
    'Captions, notes or a text file': 'Légendes, notes ou fichier texte',
    'Choose a Panfolio JSON backup from this device or your cloud storage.':
        'Choisissez une sauvegarde JSON Panfolio sur cet appareil ou dans votre stockage cloud.',
    'Choose a list for these ingredients.':
        'Choisissez une liste pour ces ingrédients.',
    'Clear filters': 'Effacer les filtres',
    'Close cooking mode': 'Quitter le mode cuisine',
    'Cook offline': 'Cuisinez hors ligne',
    'Cook with intention': 'Cuisinez avec intention',
    'Cookbook actions': 'Actions du livre de recettes',
    'Cookbook photo': 'Photo du livre de recettes',
    'Cooking mode': 'Mode cuisine',
    'Could not import that social link. Open the post, copy its caption, and paste it below.':
        'Impossible d’importer ce lien social. Ouvrez la publication, copiez sa légende et collez-la ci-dessous.',
    'Create a complete JSON backup of your recipes, plans, lists, cookbooks and health history.':
        'Créez une sauvegarde JSON complète de vos recettes, menus, listes, livres de recettes et historique de santé.',
    'DRAFT': 'BROUILLON',
    'Daily target': 'Objectif quotidien',
    'Device sync': 'Synchronisation de l’appareil',
    'Estimated from your planned meals': 'Estimé à partir de vos repas prévus',
    'Export a backup on this device and restore it on another. This works on web, Android, iOS, and desktop.':
        'Exportez une sauvegarde sur cet appareil et restaurez-la sur un autre. Cela fonctionne sur le web, Android, iOS et ordinateur.',
    'Grocery lists': 'Listes de courses',
    'Group recipes your way.': 'Regroupez les recettes à votre façon.',
    'Hands-free': 'Mains libres',
    'Help future-you find this recipe.':
        'Aidez votre futur vous à retrouver cette recette.',
    'Before you import': 'Avant d’importer',
    'I agree': 'J’accepte',
    'Take photo': 'Prendre une photo',
    'Could not open the camera or photo library.':
        'Impossible d’ouvrir l’appareil photo ou la photothèque.',
    'Only import recipes you have the right to save or adapt. Imported content stays on this device and is never uploaded by Panfolio. You are responsible for respecting copyright and each site\'s terms.':
        'N’importez que les recettes que vous avez le droit d’enregistrer ou d’adapter. Le contenu importé reste sur cet appareil et n’est jamais envoyé par Panfolio. Vous êtes responsable du respect des droits d’auteur et des conditions de chaque site.',
    'Import a recipe': 'Importer une recette',
    'Import anywhere': 'Importez de partout',
    'Importing a backup replaces the data currently on this device.':
        'L’importation d’une sauvegarde remplace les données actuellement sur cet appareil.',
    'Instagram, TikTok, YouTube and more': 'Instagram, TikTok, YouTube et plus',
    'Keep tweaks, substitutions, and family favourites here.':
        'Consignez ici vos ajustements, substitutions et recettes familiales préférées.',
    'Link to where it came from or add a cover photo.':
        'Ajoutez le lien d’origine ou une photo de couverture.',
    'Local-first': 'Local d’abord',
    'Made for home cooks': 'Pensé pour les cuisiniers maison',
    'Manual entry': 'Saisie manuelle',
    'Match your system or choose a look for Panfolio.':
        'Suivez votre système ou choisissez l’apparence de Panfolio.',
    'Meal entries': 'Repas enregistrés',
    'Methods': 'Méthodes',
    'More': 'Plus',
    'Move your data': 'Transférez vos données',
    'Name your recipe and set the essentials.':
        'Nommez votre recette et définissez l’essentiel.',
    'Next week': 'Semaine prochaine',
    'No notes yet': 'Aucune note pour l’instant',
    'OR IMPORT': 'OU IMPORTER',
    'Open backup & restore': 'Ouvrir sauvegarde et restauration',
    'Open meal planner': 'Ouvrir le planificateur de repas',
    'Open the post, copy its share link, and paste it below.':
        'Ouvrez la publication, copiez son lien de partage et collez-le ci-dessous.',
    'Order for': 'Commander pour',
    'Organize': 'Organisation',
    'Other ways to import': 'Autres façons d’importer',
    'Overview': 'Aperçu',
    'Panfolio': 'Panfolio',
    'Paste a recipe link, scan a cookbook page, or dictate a dish. Panfolio turns it into an editable recipe that stays yours.':
        'Collez un lien de recette, scannez une page de livre ou dictez un plat. Panfolio en fait une recette modifiable qui reste la vôtre.',
    'Paste text': 'Coller le texte',
    'Pick a recipe for this slot.': 'Choisissez une recette pour ce créneau.',
    'Previous step': 'Étape précédente',
    'Previous week': 'Semaine précédente',
    'Prices and availability are set by each retailer. Panfolio never places an order for you.':
        'Les prix et la disponibilité sont définis par chaque commerçant. Panfolio ne passe jamais commande à votre place.',
    'Reading aloud': 'Lecture à voix haute',
    'Recipe URL': 'URL de la recette',
    'Remove from favorites': 'Retirer des favoris',
    'Remove your goal?': 'Supprimer votre objectif ?',
    'Save from social': 'Enregistrer depuis les réseaux',
    'Say the recipe out loud': 'Dictez la recette à voix haute',
    'Scan a page or recipe card': 'Scanner une page ou une fiche recette',
    'See all': 'Tout voir',
    'Social post': 'Publication sociale',
    'Source & media': 'Source et médias',
    'Start from a blank recipe': 'Commencer avec une recette vierge',
    'Start from scratch or bring one in from anywhere.':
        'Partez de zéro ou importez une recette de n’importe où.',
    'Start {start} – Goal {target} {unit}':
        'Début {start} – Objectif {target} {unit}',
    'Switch the interface language across the app.':
        'Changez la langue de l’interface dans toute l’application.',
    'Take a clear, well-lit photo of a cookbook page or recipe card. Panfolio reads the text and lets you review it before saving.':
        'Prenez une photo nette et bien éclairée d’une page de livre ou d’une fiche recette. Panfolio lit le texte et vous permet de le vérifier avant d’enregistrer.',
    'This week': 'Cette semaine',
    'Time': 'Durée',
    "Today's planned meals": 'Repas prévus aujourd’hui',
    'Used for ingredients, weight and nutrition.':
        'Utilisé pour les ingrédients, le poids et la nutrition.',
    'Voice note': 'Note vocale',
    'Water logs': 'Relevés d’eau',
    'Week plan': 'Plan de la semaine',
    'Weekly change': 'Évolution hebdomadaire',
    'Weight entries': 'Relevés de poids',
    'Works with most recipe blogs and publisher sites. Social links are detected automatically.':
        'Fonctionne avec la plupart des blogs de recettes et sites d’éditeurs. Les liens sociaux sont détectés automatiquement.',
    'Your calorie target and macro goals will be cleared. Weight and water history will be kept.':
        'Votre objectif calorique et vos objectifs de macronutriments seront effacés. L’historique du poids et de l’eau sera conservé.',
    'Your collections': 'Vos collections',
    'Your current data will be replaced with this backup.':
        'Vos données actuelles seront remplacées par cette sauvegarde.',
    'Your data, portable': 'Vos données, portables',
    'Your goal': 'Votre objectif',
    'Your kitchen, your data. Everything stays on this device.':
        'Votre cuisine, vos données. Tout reste sur cet appareil.',
    'Your library': 'Votre bibliothèque',
    'https://...': 'https://...',
    'kcal per day': 'kcal par jour',
    '{planned} of {total} meals planned': '{planned} repas prévus sur {total}',
    '{value} of {target} kcal': '{value} sur {target} kcal',
    '{value} {unit} per week': '{value} {unit} par semaine',
    'Load more': 'Charger plus',
    'Ad': 'Annonce',
    'Banner ad preview': 'Aperçu de la bannière publicitaire',
    'A word about ads': 'À propos des annonces',
    'Panfolio shows a small number of ads to stay free. On iOS, you can allow tracking so ads are more relevant. You can change this at any time in Settings.':
        'Panfolio affiche un petit nombre d’annonces pour rester gratuite. Sur iOS, vous pouvez autoriser le suivi pour rendre les annonces plus pertinentes. Vous pouvez modifier ce choix à tout moment dans les Réglages.',
    'Continue': 'Continuer',
    'Privacy choices': 'Choix de confidentialité',
    'Manage ad personalization and tracking permissions':
        'Gérer la personnalisation des annonces et les autorisations de suivi',
    'Privacy policy': 'Politique de confidentialité',
    'Read how Panfolio handles your data':
        'Découvrez comment Panfolio traite vos données',
    'No privacy choices are required right now.':
        'Aucun choix de confidentialité n’est requis pour le moment.',
    'The privacy policy link is not configured yet. Recipes and health entries stay on this device. Ads use Google AdMob and never receive health data.':
        'Le lien de la politique de confidentialité n’est pas encore configuré. Les recettes et les données de santé restent sur cet appareil. Les annonces utilisent Google AdMob et ne reçoivent jamais de données de santé.',
    'Not enough free storage to save the backup. Free up space and try again.':
        'Espace de stockage insuffisant pour enregistrer la sauvegarde. Libérez de l’espace et réessayez.',
    'The backup file could not be saved.':
        'Le fichier de sauvegarde n’a pas pu être enregistré.',
    'Backup file is damaged.': 'Le fichier de sauvegarde est endommagé.',
    'Recipes unavailable': 'Recettes indisponibles',
    'Panfolio could not open the local recipe database. Nothing was deleted or overwritten. Try again.':
        'Panfolio n’a pas pu ouvrir la base de données locale des recettes. Rien n’a été supprimé ni écrasé. Réessayez.',
  };

  static const Map<String, String> _ar = {
    'System': 'النظام',
    'English': 'الإنجليزية',
    'Français': 'الفرنسية',
    'العربية': 'العربية',
    'Language': 'اللغة',
    'Theme': 'السمة',
    'Appearance': 'المظهر',
    'Measurement units': 'وحدات القياس',
    'Metric': 'متري',
    'Imperial': 'إمبراطوري',
    'Settings': 'الإعدادات',
    'Library': 'المكتبة',
    'Recipes': 'الوصفات',
    'Health': 'الصحة',
    'Sync': 'المزامنة',
    'Data': 'البيانات',
    'About': 'حول',
    'Privacy': 'الخصوصية',
    'Cancel': 'إلغاء',
    'Save': 'حفظ',
    'Delete': 'حذف',
    'Edit': 'تعديل',
    'Add': 'إضافة',
    'Done': 'تم',
    'Create': 'إنشاء',
    'Rename': 'إعادة تسمية',
    'Next': 'التالي',
    'Previous': 'السابق',
    'Finish': 'إنهاء',
    'Start': 'بدء',
    'Pause': 'إيقاف مؤقت',
    'Reset': 'إعادة ضبط',
    'Clear': 'مسح',
    'Skip': 'تخطّي',
    'Get started': 'ابدأ',
    'Today': 'اليوم',
    'Not now': 'ليس الآن',
    'Working...': 'جارٍ العمل...',
    'View': 'عرض',
    'Groceries': 'البقالة',
    'Restore': 'استعادة',
    'Export': 'تصدير',
    'Ingredients': 'المكوّنات',
    'Instructions': 'الخطوات',
    'Notes': 'ملاحظات',
    'Calories': 'السعرات',
    'Protein': 'البروتين',
    'Carbs': 'الكربوهيدرات',
    'Fat': 'الدهون',
    '{nutrient} {value} g': '{nutrient} {value} غ',
    '{value} / {target} {unit}': '{value} / {target} {unit}',
    '{value} {unit}': '{value} {unit}',
    'g': 'غ',
    'kcal': 'سعرة',
    'kg': 'كغ',
    'lb': 'رطل',
    'cm': 'سم',
    'in': 'بوصة',
    'Custom': 'مخصص',
    'Estimated': 'تقديري',
    'Favorite': 'المفضلة',
    'Favorites': 'المفضلات',
    'All': 'الكل',
    'Sort': 'ترتيب',
    'Share': 'مشاركة',
    'Plan': 'تخطيط',
    'Undo': 'تراجع',
    'List': 'القائمة',
    'Meal': 'الوجبة',
    'Item': 'العنصر',
    'Quantity': 'الكمية',
    'Unit': 'الوحدة',
    'Name': 'الاسم',
    'Description': 'الوصف',
    'Author': 'المؤلف',
    'Servings': 'الحصص',
    'Tags': 'الوسوم',
    'Categories': 'الفئات',
    'Age': 'العمر',
    'Sex': 'الجنس',
    'Maintain': 'الحفاظ على الوزن',
    'Lose weight': 'إنقاص الوزن',
    'Gain weight': 'زيادة الوزن',
    'Female': 'أنثى',
    'Male': 'ذكر',
    'Prefer not to say': 'أفضل عدم الذكر',
    'Sedentary': 'قليل الحركة',
    'Lightly active': 'نشاط خفيف',
    'Moderately active': 'نشاط متوسط',
    'Very active': 'نشاط عالٍ',
    'Athlete': 'رياضي',
    'Desk job, little exercise': 'عمل مكتبي مع قليل من التمارين',
    'Light exercise 1–3 days a week': 'تمارين خفيفة من 1 إلى 3 أيام أسبوعيًا',
    'Exercise 3–5 days a week': 'تمارين من 3 إلى 5 أيام أسبوعيًا',
    'Hard exercise 6–7 days a week': 'تمارين شاقة من 6 إلى 7 أيام أسبوعيًا',
    'Training twice a day or physical job': 'تدريب مرتين يوميًا أو عمل بدني',
    'Breakfast': 'الفطور',
    'Lunch': 'الغداء',
    'Dinner': 'العشاء',
    'Snack': 'وجبة خفيفة',
    'Light': 'فاتح',
    'Dark': 'داكن',
    'Produce': 'خضار وفواكه',
    'Bakery': 'مخبوزات',
    'Meat & Seafood': 'لحوم ومأكولات بحرية',
    'Dairy & Eggs': 'ألبان وبيض',
    'Frozen': 'مجمدات',
    'Pantry': 'مؤن',
    'Spices & Baking': 'بهارات ومخبوزات',
    'Beverages': 'مشروبات',
    'Household': 'مستلزمات منزلية',
    'Other': 'أخرى',
    'Added manually': 'أضيف يدويًا',
    'Deleted recipe': 'وصفة محذوفة',
    'Health & goals': 'الصحة والأهداف',
    'Calorie target, macros, weight progress and water intake':
        'هدف السعرات والعناصر الكبرى وتقدم الوزن وشرب الماء',
    'Backup & restore': 'النسخ الاحتياطي والاستعادة',
    'Export or import all your Panfolio data':
        'صدّر أو استورد كل بيانات Panfolio',
    'Clear all data': 'مسح جميع البيانات',
    'Remove recipes, cookbooks, grocery lists, meal plans and health data':
        'حذف الوصفات وكتب الوصفات وقوائم التسوق وخطط الوجبات وبيانات الصحة',
    'Version 1.0.0 · Offline-first recipe manager':
        'الإصدار 1.0.0 · مدير وصفات يعمل دون اتصال',
    'Clear all data?': 'مسح جميع البيانات؟',
    'All recipes, cookbooks, grocery lists, meal plans and health data will be deleted from this device. This cannot be undone.':
        'ستُحذف جميع الوصفات وكتب الوصفات وقوائم التسوق وخطط الوجبات وبيانات الصحة من هذا الجهاز. لا يمكن التراجع عن ذلك.',
    'Delete everything': 'حذف كل شيء',
    'All data cleared.': 'تم مسح جميع البيانات.',
    'Backup saved: {name}': 'تم حفظ النسخة الاحتياطية: {name}',
    'Backup shared: {name}': 'تمت مشاركة النسخة الاحتياطية: {name}',
    'Backup downloaded: {name}': 'تم تنزيل النسخة الاحتياطية: {name}',
    'Backup exported: {name}': 'تم تصدير النسخة الاحتياطية: {name}',
    'Backup share cancelled. The file was not saved outside the app.':
        'تم إلغاء مشاركة النسخة الاحتياطية. لم يُحفظ الملف خارج التطبيق.',
    'The backup file was created, but the share sheet could not be opened.':
        'تم إنشاء ملف النسخة الاحتياطية، ولكن تعذّر فتح قائمة المشاركة.',
    'Could not export: {error}': 'تعذر التصدير: {error}',
    'Backup JSON copied to clipboard.':
        'تم نسخ JSON النسخة الاحتياطية إلى الحافظة.',
    'Restore backup?': 'استعادة النسخة الاحتياطية؟',
    'This backup contains:\n\n• {recipes}\n• {lists}\n• {plan}\n• {cookbooks}\n• {weights}\n\nYour current data will be replaced.':
        'تحتوي هذه النسخة الاحتياطية على:\n\n• {recipes}\n• {lists}\n• {plan}\n• {cookbooks}\n• {weights}\n\nستُستبدل بياناتك الحالية.',
    'Backup restored.': 'تمت استعادة النسخة الاحتياطية.',
    'Could not restore: {error}': 'تعذرت الاستعادة: {error}',
    'Your data': 'بياناتك',
    'Create a portable JSON file containing all of your Panfolio data.':
        'أنشئ ملف JSON قابلًا للنقل يحتوي على كل بيانات Panfolio.',
    'Export backup file': 'تصدير ملف النسخة الاحتياطية',
    'Copy backup JSON': 'نسخ JSON النسخة الاحتياطية',
    'Last export: {name}': 'آخر تصدير: {name}',
    'Import a Panfolio JSON backup. This replaces the data currently on this device.':
        'استورد نسخة احتياطية JSON من Panfolio. سيستبدل ذلك البيانات الموجودة حاليًا على هذا الجهاز.',
    'Choose backup file': 'اختيار ملف النسخة الاحتياطية',
    'Cloud sync': 'المزامنة السحابية',
    'Local-first mode': 'الوضع المحلي أولًا',
    'Not connected': 'غير متصل',
    'Panfolio stores everything on this device. This build does not include a cloud backend yet, so the sync switch only saves your preference. Your data is never uploaded.':
        'يخزّن Panfolio كل شيء على هذا الجهاز. لا يتضمن هذا الإصدار خدمة سحابية بعد، لذا يحفظ مفتاح المزامنة تفضيلك فقط. لا تُرفع بياناتك أبدًا.',
    'Sync across devices': 'المزامنة بين الأجهزة',
    'On. A backend connection is still required for data to move between devices.':
        'مفعّلة. لا يزال الاتصال بخدمة خلفية مطلوبًا لنقل البيانات بين الأجهزة.',
    'Off. Turn this on when a cloud backend is connected.':
        'متوقفة. شغّلها عند توصيل خدمة سحابية خلفية.',
    'iPhone and iPad': 'iPhone وiPad',
    'The app is cross-platform. Install the same build on iOS or iPadOS, then restore a backup or use sync once it is connected.':
        'التطبيق متعدد المنصات. ثبّت الإصدار نفسه على iOS أو iPadOS، ثم استعد نسخة احتياطية أو استخدم المزامنة عند توصيلها.',
    'Move data manually today': 'نقل البيانات يدويًا الآن',
    'Export a backup file on this device and restore it on another. This works on web, Android, iOS, and desktop.':
        'صدّر ملف نسخة احتياطية على هذا الجهاز واستعده على جهاز آخر. يعمل ذلك على الويب وAndroid وiOS وسطح المكتب.',
    'What real sync needs': 'ما تحتاجه المزامنة الحقيقية',
    '1. A cloud project (Supabase or Firebase).':
        '1. مشروع سحابي (Supabase أو Firebase).',
    '2. Project URL and API key added to the build.':
        '2. عنوان URL للمشروع ومفتاح API مضافان إلى الإصدار.',
    '3. A recipes table with row-level security.':
        '3. جدول وصفات مع أمان على مستوى الصفوف.',
    'Once those exist, the sync preference can drive upload and download. Until then, backups are the safe way to move data.':
        'عند توفر ذلك، يمكن لتفضيل المزامنة إدارة الرفع والتنزيل. حتى ذلك الحين، تبقى النسخ الاحتياطية الطريقة الآمنة لنقل البيانات.',
    'Import from web': 'استيراد من الويب',
    'Paste a recipe URL or page source': 'الصق عنوان URL لوصفة أو مصدر الصفحة',
    'Import from social media': 'استيراد من وسائل التواصل',
    'Instagram, Facebook, TikTok, YouTube, Pinterest':
        'Instagram وFacebook وTikTok وYouTube وPinterest',
    'Paste or upload text': 'لصق أو رفع نص',
    'Notes, Google Docs, Notion, Evernote, or a file':
        'ملاحظات أو Google Docs أو Notion أو Evernote أو ملف',
    'Describe a recipe': 'وصف وصفة',
    'Use your voice to draft a recipe': 'استخدم صوتك لصياغة وصفة',
    'Add manually': 'إضافة يدويًا',
    'Type your own recipe': 'اكتب وصفتك الخاصة',
    'Import from photo': 'استيراد من صورة',
    'Scan a page or handwritten recipe': 'امسح صفحة أو وصفة مكتوبة بخط اليد',
    'Show list': 'عرض كقائمة',
    'Show grid': 'عرض كشبكة',
    'Newest first': 'الأحدث أولًا',
    'Title (A-Z)': 'العنوان (A-Z)',
    'Recently cooked': 'طُهيت مؤخرًا',
    'Add recipe': 'إضافة وصفة',
    'Search recipes, ingredients, tags': 'ابحث في الوصفات والمكوّنات والوسوم',
    'Your recipe library is empty': 'مكتبة وصفاتك فارغة',
    'Import a recipe from the web, scan a photo, or add one manually to get started.':
        'استورد وصفة من الويب أو امسح صورة أو أضف وصفة يدويًا للبدء.',
    'No recipes found': 'لم يتم العثور على وصفات',
    'Try a different search term or clear the filters.':
        'جرّب كلمة بحث أخرى أو امسح عوامل التصفية.',
    'Rename cookbook': 'إعادة تسمية كتاب الوصفات',
    '“{name}” will be removed. The recipes inside it stay in your library.':
        'سيُحذف «{name}». ستبقى الوصفات داخله في مكتبتك.',
    'Cookbooks': 'كتب الوصفات',
    'New cookbook': 'كتاب وصفات جديد',
    'No cookbooks yet': 'لا توجد كتب وصفات بعد',
    'Group recipes into cookbooks for holidays, weeknights, or any collection you like.':
        'اجمع الوصفات في كتب للأعياد أو أمسيات الأسبوع أو أي مجموعة تريدها.',
    'Create a cookbook': 'إنشاء كتاب وصفات',
    'Edit cookbook': 'تعديل كتاب الوصفات',
    'Choose recipes': 'اختيار الوصفات',
    'Your recipe library is empty. Add or import a recipe first.':
        'مكتبة وصفاتك فارغة. أضف أو استورد وصفة أولًا.',
    '{name} removed from cookbook.': 'تمت إزالة {name} من كتاب الوصفات.',
    'Cookbook': 'كتاب الوصفات',
    'Cookbook not found': 'كتاب الوصفات غير موجود',
    'It may have been deleted.': 'ربما تم حذفه.',
    'Back to cookbooks': 'العودة إلى كتب الوصفات',
    'Delete cookbook': 'حذف كتاب الوصفات',
    'Add recipes': 'إضافة وصفات',
    'This cookbook is empty': 'كتاب الوصفات هذا فارغ',
    'Add recipes from your library to build this collection.':
        'أضف وصفات من مكتبتك لبناء هذه المجموعة.',
    'Remove from cookbook': 'إزالة من كتاب الوصفات',
    'Give your cookbook a name.': 'أعط كتاب الوصفات اسمًا.',
    'Weeknight dinners': 'عشاء أمسيات الأسبوع',
    'Description (optional)': 'الوصف (اختياري)',
    'Quick meals the whole family loves': 'وجبات سريعة تحبها العائلة كلها',
    'All your recipes, one place': 'كل وصفاتك في مكان واحد',
    'Keep family favourites, handwritten cards and saved links together in a fast, searchable library.':
        'اجمع مفضلات العائلة والبطاقات المكتوبة بخط اليد والروابط المحفوظة في مكتبة سريعة قابلة للبحث.',
    'Bring recipes in from anywhere': 'أحضر الوصفات من أي مكان',
    'Import from a website URL, scan a cookbook page, or type your own. Panfolio pulls out ingredients and steps automatically.':
        'استورد من عنوان موقع أو امسح صفحة كتاب وصفات أو اكتب وصفتك. يستخرج Panfolio المكوّنات والخطوات تلقائيًا.',
    'Cook without distractions': 'اطبخ بلا مشتتات',
    'Everything works offline. Scale portions, build grocery lists, plan your week and cook hands-free.':
        'كل شيء يعمل دون اتصال. عدّل الحصص وأنشئ قوائم تسوق وخطط أسبوعك واطبخ دون استخدام اليدين.',
    'Recipe not found': 'الوصفة غير موجودة',
    'Edit recipe': 'تعديل الوصفة',
    'Mark as cooked': 'وضع علامة كـ مطهية',
    'Add to cookbook': 'إضافة إلى كتاب وصفات',
    'Marked as cooked': 'تم وضع علامة مطهية',
    'Prep {time}': 'التحضير {time}',
    'Cook {time}': 'الطهي {time}',
    'View original recipe': 'عرض الوصفة الأصلية',
    'Fewer servings': 'حصص أقل',
    'More servings': 'حصص أكثر',
    'No ingredients added.': 'لم تُضف مكوّنات.',
    'No instructions added.': 'لم تُضف خطوات.',
    'Start cooking': 'ابدأ الطهي',
    'Meal plan': 'خطة الوجبات',
    'Could not share: {error}': 'تعذرت المشاركة: {error}',
    'Nutrition': 'التغذية',
    'Edit nutrition': 'تعديل التغذية',
    'Not enough measurable ingredients to estimate nutrition. Tap the edit icon to add values yourself.':
        'لا توجد مكوّنات قابلة للقياس تكفي لتقدير التغذية. اضغط أيقونة التعديل لإدخال القيم بنفسك.',
    'Your values (per serving).': 'قيمك (لكل حصة).',
    'Your values.': 'قيمك.',
    "Grandma's tomato soup": 'حساء الطماطم من جدتك',
    'Estimated per serving from the ingredient list. Values will vary by brand and portion.':
        'تقدير لكل حصة من قائمة المكوّنات. تختلف القيم حسب العلامة والحصة.',
    'Estimated total from the ingredient list. Values will vary by brand and portion.':
        'تقدير إجمالي من قائمة المكوّنات. تختلف القيم حسب العلامة والحصة.',
    'Create & add': 'إنشاء وإضافة',
    'Added to {name}': 'أضيف إلى {name}',
    'Add to cookbooks': 'إضافة إلى كتب الوصفات',
    'Cookbooks updated': 'تم تحديث كتب الوصفات',
    'Delete recipe?': 'حذف الوصفة؟',
    '"{title}" will be removed from your library.':
        'ستُحذف «{title}» من مكتبتك.',
    'Add to grocery list': 'إضافة إلى قائمة التسوق',
    '{name} ({count} items)': '{name} ({count} عناصر)',
    '+ New list': '+ قائمة جديدة',
    'Added {count} items to {name}': 'أضيفت {count} عناصر إلى {name}',
    'Add to meal plan': 'إضافة إلى خطة الوجبات',
    'Added to meal plan': 'أضيف إلى خطة الوجبات',
    'Nutrition values': 'القيم الغذائية',
    'Enter values for one serving. Leave a field empty to skip it.':
        'أدخل القيم لحصة واحدة. اترك الحقل فارغًا لتخطيه.',
    'Calories (kcal)': 'السعرات (kcal)',
    'Protein (g)': 'البروتين (g)',
    'Carbs (g)': 'الكربوهيدرات (g)',
    'Fat (g)': 'الدهون (g)',
    'Use estimate': 'استخدام التقدير',
    'New recipe': 'وصفة جديدة',
    'Save changes': 'حفظ التغييرات',
    'Imported recipe': 'وصفة مستوردة',
    'Ingredients preview': 'معاينة المكونات',
    'Save recipe': 'حفظ الوصفة',
    'Save & edit': 'حفظ وتعديل',
    '+ {count} more': '+ {count} إضافية',
    'Title *': 'العنوان *',
    'Grandma’s tomato soup': 'شوربة الطماطم على طريقة الجدة',
    'Please enter a title': 'يرجى إدخال عنوان',
    'Prep minutes': 'دقائق التحضير',
    'Cook minutes': 'دقائق الطهي',
    'Total minutes': 'إجمالي الدقائق',
    'Image URL': 'رابط الصورة',
    'Source URL': 'رابط المصدر',
    'Separate with commas, e.g. Dinner, Italian':
        'افصل بفواصل، مثل: العشاء، إيطالي',
    'Separate with commas': 'افصل بفواصل',
    'One ingredient per line. Quantities and units are detected automatically.':
        'مكوّن واحد في كل سطر. تُكتشف الكميات والوحدات تلقائيًا.',
    'One step per line.': 'خطوة واحدة في كل سطر.',
    'Enter a number': 'أدخل رقمًا',
    '2 cups flour\n1 tbsp olive oil\nSalt and pepper':
        'كوبان طحين\n1 ملعقة كبيرة زيت زيتون\nملح وفلفل',
    'Chop the onions.\nSauté until golden.':
        'افرم البصل.\nاقلِ حتى يصبح ذهبيًا.',
    'Stop reading aloud': 'إيقاف القراءة بصوت عالٍ',
    'Read steps aloud': 'قراءة الخطوات بصوت عالٍ',
    'Stop hands-free mode': 'إيقاف الوضع بلا استخدام اليدين',
    'Hands-free voice': 'صوت بلا استخدام اليدين',
    'Timer': 'المؤقت',
    'Step {index} of {total}': 'الخطوة {index} من {total}',
    'No steps': 'لا توجد خطوات',
    'This recipe has no instructions yet. Add steps by editing the recipe.':
        'لا تحتوي هذه الوصفة على تعليمات بعد. أضف خطوات بتعديل الوصفة.',
    'Suggested timers': 'مؤقتات مقترحة',
    'Nice! Marked as cooked.': 'رائع! تم وضع علامة مطهية.',
    'Text-to-speech is not available on this device.':
        'تحويل النص إلى كلام غير متاح على هذا الجهاز.',
    'Speech recognition is not available. Use Chrome on the web, allow microphone access, or check your device settings.':
        'التعرف على الكلام غير متاح. استخدم Chrome على الويب أو اسمح بالوصول إلى الميكروفون أو تحقق من إعدادات جهازك.',
    'Voice input stopped: {message}': 'توقف الإدخال الصوتي: {message}',
    'Voice input: {message}': 'الإدخال الصوتي: {message}',
    'Step {index}. {step}.{timers}': 'الخطوة {index}. {step}.{timers}',
    ' Suggested timer: {timers}.': ' المؤقت المقترح: {timers}.',
    'No ingredients listed.': 'لا توجد مكوّنات مدرجة.',
    'Timer finished.': 'انتهى المؤقت.',
    'Timer finished!': 'انتهى المؤقت!',
    '{count} min': '{count} دقيقة',
    'Order groceries': 'طلب البقالة',
    'New list': 'قائمة جديدة',
    'Rename list': 'إعادة تسمية القائمة',
    'Clear checked': 'مسح المحدد',
    'Delete list': 'حذف القائمة',
    'Add item': 'إضافة عنصر',
    'No grocery lists yet': 'لا توجد قوائم تسوق بعد',
    'Create a list here, or add ingredients straight from any recipe.':
        'أنشئ قائمة هنا أو أضف مكوّنات مباشرة من أي وصفة.',
    'Create list': 'إنشاء قائمة',
    '{name} ({count} left)': '{name} ({count} متبقٍ)',
    '{count} left · {done} done': '{count} متبقٍ · {done} مكتمل',
    'By aisle': 'حسب الممر',
    'By recipe': 'حسب الوصفة',
    'This list is empty': 'هذه القائمة فارغة',
    'Add an item, or open a recipe and tap "Groceries".':
        'أضف عنصرًا أو افتح وصفة واضغط «البقالة».',
    'Delete item': 'حذف العنصر',
    'New grocery list': 'قائمة تسوق جديدة',
    'Delete list?': 'حذف القائمة؟',
    '"{name}" and its items will be removed.': 'ستُحذف «{name}» وعناصرها.',
    'Shopping list copied.': 'تم نسخ قائمة التسوق.',
    'Could not open {name}.': 'تعذر فتح {name}.',
    '{name} could not be opened. Copy your list instead.':
        'تعذر فتح {name}. انسخ قائمتك بدلًا من ذلك.',
    'No grocery list yet': 'لا توجد قائمة تسوق بعد',
    'Add ingredients to a list first, then come back to order.':
        'أضف مكوّنات إلى قائمة أولًا ثم عُد للطلب.',
    'Everything is checked off': 'كل شيء محدد',
    'There are no unchecked items in {name}.':
        'لا توجد عناصر غير محددة في {name}.',
    'Back to groceries': 'العودة إلى البقالة',
    'Shop {name}': 'تسوّق {name}',
    '{items} across {aisles}. Copy or share the list, then open a delivery partner to check out.':
        '{items} موزعة على {aisles}. انسخ القائمة أو شاركها ثم افتح شريك توصيل لإتمام الطلب.',
    'Copy list': 'نسخ القائمة',
    'Share list': 'مشاركة القائمة',
    'Your basket': 'سلتك',
    'Delivery partners': 'شركاء التوصيل',
    'Panfolio hands your list to the retailer of your choice. Availability, prices, and checkout are handled by them.':
        'يسلّم Panfolio قائمتك إلى المتجر الذي تختاره. يتولى المتجر التوفر والأسعار وإتمام الشراء.',
    'Grocery delivery in many regions': 'توصيل بقالة في مناطق كثيرة',
    'Pickup and delivery': 'استلام وتوصيل',
    'Groceries delivered with Amazon': 'بقالة تُوصَّل عبر Amazon',
    'UK delivery and collection': 'توصيل واستلام في المملكة المتحدة',
    'Meal planner': 'مخطط الوجبات',
    'P {protein} g · C {carbs} g · F {fat} g':
        'ب {protein} غ · ك {carbs} غ · د {fat} غ',
    '~{calories} kcal · P {protein} g · C {carbs} g · F {fat} g':
        '~{calories} سعرة · ب {protein} غ · ك {carbs} غ · د {fat} غ',
    '~{calories} kcal': '~{calories} سعرة',
    '{calories} / {target} kcal': '{calories} / {target} سعرة',
    'Add a recipe first.': 'أضف وصفة أولًا.',
    'Choose for {meal}': 'اختر لـ{meal}',
    '{calories} kcal per day · {maintenance} kcal maintenance':
        '{calories} سعرة يوميًا · {maintenance} سعرة للثبات',
    'Goal weight reached': 'تم الوصول إلى وزن الهدف',
    '{remaining} {unit} to go': 'متبقٍ {remaining} {unit}',
    'Today’s planned meals': 'وجبات اليوم المخططة',
    'Nothing planned yet. Add recipes in the meal planner to see your daily nutrition.':
        'لا شيء مخطط بعد. أضف وصفات في مخطط الوجبات لرؤية تغذيتك اليومية.',
    'Recipe removed': 'وصفة محذوفة',
    'Water intake': 'شرب الماء',
    'Water goal': 'هدف الماء',
    '{total} / {goal} ml today': '{total} / {goal} مل اليوم',
    '250 ml': '250 مل',
    '500 ml': '500 مل',
    'Weight progress': 'تقدم الوزن',
    'Set goal': 'تحديد الهدف',
    'Edit goal': 'تعديل الهدف',
    'Log weight': 'تسجيل الوزن',
    'Log your weight to start tracking progress.':
        'سجّل وزنك لبدء تتبع التقدم.',
    'Start {start} · Goal {target} {unit}':
        'البداية {start} · الهدف {target} {unit}',
    'Delete entry': 'حذف القيد',
    'Daily water goal': 'هدف الماء اليومي',
    'Millilitres': 'ملليلتر',
    'Weight (lb)': 'الوزن (lb)',
    'Weight (kg)': 'الوزن (kg)',
    'Set a nutrition goal': 'تحديد هدف غذائي',
    'Calculate a daily calorie target for weight loss, maintenance or gain, and see how your planned meals stack up.':
        'احسب هدف سعرات يوميًا لإنقاص الوزن أو الحفاظ عليه أو زيادته، وشاهد كيف تتجمع وجباتك المخططة.',
    'Calculate my target': 'احسب هدفي',
    'Nutrition values are estimates based on the ingredients in each recipe. They are not a substitute for medical or dietary advice.':
        'القيم الغذائية تقديرات بناءً على مكوّنات كل وصفة. وهي ليست بديلًا عن المشورة الطبية أو الغذائية.',
    'Set your goal': 'حدد هدفك',
    'Panfolio uses the Mifflin–St Jeor formula to estimate your daily energy needs. These numbers are a starting point, not medical advice.':
        'يستخدم Panfolio معادلة Mifflin–St Jeor لتقدير احتياجك اليومي من الطاقة. هذه الأرقام نقطة بداية وليست مشورة طبية.',
    'Enter an age between 13 and 100.': 'أدخل عمرًا بين 13 و100.',
    'Height ({unit})': 'الطول ({unit})',
    'Enter your height.': 'أدخل طولك.',
    'Enter {min}–{max} {unit}.': 'أدخل {min}–{max} {unit}.',
    'Weight ({unit})': 'الوزن ({unit})',
    'Enter your weight.': 'أدخل وزنك.',
    'Goal weight ({unit})': 'وزن الهدف ({unit})',
    'Enter a goal weight.': 'أدخل وزن الهدف.',
    'Activity level': 'مستوى النشاط',
    'Weekly change: {kg} kg ({lb} lb)': 'التغير الأسبوعي: {kg} كغ ({lb} رطل)',
    'Custom calorie target (optional)': 'هدف سعرات مخصص (اختياري)',
    'Leave empty to calculate automatically': 'اتركه فارغًا للحساب تلقائيًا',
    'Fill in your details to see your target.': 'أدخل بياناتك لرؤية هدفك.',
    '{calories} kcal per day': '{calories} سعرة يوميًا',
    'Maintenance: {maintenance} kcal': 'الثبات: {maintenance} سعرة',
    'Save goal': 'حفظ الهدف',
    'Remove goal': 'إزالة الهدف',
    'Check the values and try again.': 'تحقق من القيم وحاول مجددًا.',
    'Save recipes from social posts': 'احفظ وصفات من منشورات التواصل',
    'Paste a link from Instagram, Facebook, TikTok, YouTube, or Pinterest. Panfolio reads the post caption and any recipe data embedded in the page.':
        'الصق رابطًا من Instagram أو Facebook أو TikTok أو YouTube أو Pinterest. يقرأ Panfolio وصف المنشور وأي بيانات وصفة مضمّنة في الصفحة.',
    'Share a post from TikTok, Instagram, YouTube, Facebook, or your browser, or paste a link below. Panfolio reads the caption and recipe data.':
        'شارك منشورًا من TikTok أو Instagram أو YouTube أو Facebook أو متصفحك، أو ألصق رابطًا أدناه. يقرأ Panfolio التعليق وبيانات الوصفة.',
    'Post or video link': 'رابط منشور أو فيديو',
    'Reading post...': 'جارٍ قراءة المنشور...',
    'Import from link': 'استيراد من الرابط',
    'Paste the caption instead': 'لصق الوصف بدلًا من ذلك',
    'Social sites often block direct downloads. If the link cannot be read, open the post, copy its full caption, and paste it here.':
        'غالبًا ما تحظر مواقع التواصل التنزيل المباشر. إذا تعذر قراءة الرابط، افتح المنشور وانسخ الوصف كاملًا والصقه هنا.',
    'Creamy garlic pasta 🍝\n\nIngredients:\n250g pasta\n...\n\nMethod:\n1. Boil the pasta...':
        'معكرونة بالثوم الكريمي 🍝\n\nالمكوّنات:\n250 غ معكرونة\n...\n\nالطريقة:\n1. اسلق المعكرونة...',
    'Use pasted caption': 'استخدام الوصف الملصق',
    'Add manually instead': 'إضافة يدويًا بدلًا من ذلك',
    'Paste a link to a post or video first.': 'الصق رابط منشور أو فيديو أولًا.',
    'Enter a valid link starting with http:// or https://.':
        'أدخل رابطًا صالحًا يبدأ بـ http:// أو https://.',
    'Could not import that link. Open the post, copy its caption, and paste it below.':
        'تعذر استيراد ذلك الرابط. افتح المنشور وانسخ وصفه والصقه أدناه.',
    'Paste the post caption or description first.': 'الصق وصف المنشور أولًا.',
    'Could not find a recipe in that text. Copy the full caption, including the ingredient list.':
        'تعذر العثور على وصفة في ذلك النص. انسخ الوصف كاملًا بما في ذلك قائمة المكوّنات.',
    'Recipe built from the pasted caption. Review it before saving.':
        'تم إنشاء وصفة من الوصف الملصق. راجعها قبل الحفظ.',
    'Paste a recipe URL': 'لصق رابط وصفة',
    'Fetching...': 'جارٍ التنزيل...',
    'Fetch and import': 'تنزيل واستيراد',
    'Social media link': 'رابط وسائل التواصل',
    'Describe with voice': 'الوصف بالصوت',
    'Photo': 'صورة',
    'Trouble fetching? Paste the page source':
        'تواجه مشكلة في التنزيل؟ الصق مصدر الصفحة',
    'Open the recipe page in your browser, view the page source, and paste it here. Parsing happens locally.':
        'افتح صفحة الوصفة في متصفحك واعرض مصدر الصفحة والصقه هنا. يتم التحليل محليًا.',
    'Parse pasted HTML': 'تحليل HTML الملصق',
    'Please paste a recipe URL.': 'يرجى لصق رابط وصفة.',
    'Please enter a valid URL starting with http:// or https://':
        'يرجى إدخال رابط صالح يبدأ بـ http:// أو https://',
    '{message} Open the page, copy its HTML source, and paste it below instead.':
        '{message} افتح الصفحة وانسخ مصدر HTML والصقه أدناه.',
    'No recipe could be detected in that page. You can add it manually instead, or paste the page source below.':
        'تعذر اكتشاف وصفة في تلك الصفحة. يمكنك إضافتها يدويًا أو لصق مصدر الصفحة أدناه.',
    'No recipe could be detected in that page. You can add it manually instead.':
        'تعذر اكتشاف وصفة في تلك الصفحة. يمكنك إضافتها يدويًا.',
    'Paste the page HTML source first.': 'الصق مصدر HTML للصفحة أولًا.',
    'Could not fetch that page. Some sites block direct downloads (especially in a browser). Open the page, copy its HTML source, and paste it below instead.':
        'تعذر تنزيل تلك الصفحة. بعض المواقع تحظر التنزيل المباشر (خاصة في المتصفح). افتح الصفحة وانسخ مصدر HTML والصقه أدناه.',
    'Bring in text from anywhere': 'أحضر النص من أي مكان',
    'Copy recipe notes from Google Docs, Notion, Evernote, Apple Notes, email, or any other app. You can also upload a .txt, .md, or .html file.':
        'انسخ ملاحظات الوصفة من Google Docs أو Notion أو Evernote أو Apple Notes أو البريد أو أي تطبيق آخر. يمكنك أيضًا رفع ملف .txt أو .md أو .html.',
    'Recipe text': 'نص الوصفة',
    'Grandma’s pancakes\n\nIngredients\n2 cups flour\n...\n\nInstructions\n1. Mix...':
        'فطائر الجدة\n\nالمكوّنات\nكوبان طحين\n...\n\nالخطوات\n1. اخلط...',
    'Paste from clipboard': 'لصق من الحافظة',
    'Upload file': 'رفع ملف',
    'Source link (optional)': 'رابط المصدر (اختياري)',
    'Reading...': 'جارٍ القراءة...',
    'Detect recipe': 'اكتشاف الوصفة',
    'The clipboard does not contain any text.': 'لا تحتوي الحافظة على أي نص.',
    'Text pasted. Tap “Detect recipe” to review it.':
        'تم لصق النص. اضغط «اكتشاف الوصفة» لمراجعته.',
    'Could not read that file: {error}': 'تعذرت قراءة ذلك الملف: {error}',
    'Paste or upload some recipe text first.': 'الصق أو ارفع نص وصفة أولًا.',
    'Could not separate the recipe. Use clear headings such as "Ingredients" and "Instructions", or add the recipe manually.':
        'تعذر فصل الوصفة. استخدم عناوين واضحة مثل «المكوّنات» و«الخطوات» أو أضف الوصفة يدويًا.',
    'Loaded {name}. Review the recipe before saving.':
        'تم تحميل {name}. راجع الوصفة قبل الحفظ.',
    'Scan a recipe': 'مسح وصفة',
    'Take a clear, well-lit photo of a cookbook page or recipe card.':
        'التقط صورة واضحة وجيدة الإضاءة لصفحة كتاب وصفات أو بطاقة وصفة.',
    'Reading image...': 'جارٍ قراءة الصورة...',
    'Choose photo': 'اختيار صورة',
    'Edit the detected text, or paste it manually.':
        'عدّل النص المكتشف أو الصقه يدويًا.',
    'Paste the recipe text here...': 'الصق نص الوصفة هنا...',
    'Text detected. Review it below before saving.':
        'تم اكتشاف النص. راجعه أدناه قبل الحفظ.',
    'No text could be read from that image. Try a clearer photo or paste the text below.':
        'تعذرت قراءة أي نص من تلك الصورة. جرّب صورة أوضح أو الصق النص أدناه.',
    'Automatic text recognition is available on Android and iOS. On this platform, paste or type the recipe text below.':
        'التعرف التلقائي على النص متاح على Android وiOS. على هذه المنصة، الصق أو اكتب نص الوصفة أدناه.',
    'Paste or type some recipe text first.': 'الصق أو اكتب نص وصفة أولًا.',
    'Could not separate the recipe text. Try using clear section headings like "Ingredients" and "Instructions".':
        'تعذر فصل نص الوصفة. جرّب عناوين أقسام واضحة مثل «المكوّنات» و«الخطوات».',
    'Voice to recipe': 'وصفة بالصوت',
    'Describe what you want to cook': 'صف ما تريد طهيه',
    'Say the dish name, then "Ingredients" and the amounts, then "Instructions" and the steps. Panfolio turns your words into an editable recipe.':
        'قل اسم الطبق ثم «المكوّنات» والكميات ثم «الخطوات» والخطوات. يحول Panfolio كلماتك إلى وصفة قابلة للتعديل.',
    'Example: “Creamy tomato pasta. Ingredients: two hundred grams pasta, one cup tomato sauce, two tablespoons cream. Instructions: boil the pasta. Warm the sauce. Mix and serve.”':
        'مثال: «معكرونة طماطم كريمية. المكوّنات: مئتا غرام معكرونة، كوب صلصة طماطم، ملعقتان كبيرتان كريمة. الخطوات: اسلق المعكرونة. سخّن الصلصة. اخلط وقدم.»',
    'Listening… speak naturally': 'يستمع… تحدث بشكل طبيعي',
    'Your words appear here...\n\nIngredients\n...\n\nInstructions\n...':
        'تظهر كلماتك هنا...\n\nالمكوّنات\n...\n\nالخطوات\n...',
    'Stop listening': 'إيقاف الاستماع',
    'Start speaking': 'ابدأ التحدث',
    'Build recipe': 'إنشاء الوصفة',
    'Speech recognition is not available. Use Chrome on the web, allow microphone access, or type your recipe below.':
        'التعرف على الكلام غير متاح. استخدم Chrome على الويب أو اسمح بالميكروفون أو اكتب وصفتك أدناه.',
    'Say or type your recipe first.': 'قل أو اكتب وصفتك أولًا.',
    'Could not build a recipe from that. Try saying "Ingredients", then the amounts, then "Instructions", then the steps.':
        'تعذر إنشاء وصفة من ذلك. جرّب قول «المكوّنات» ثم الكميات ثم «الخطوات» ثم الخطوات.',
    'Saved as a draft: add ingredients and steps in the editor.':
        'حُفظت كمسودة: أضف المكوّنات والخطوات في المحرر.',
    'Audio is handled by your device or browser speech service. Panfolio stores only the text you keep.':
        'تتم معالجة الصوت بواسطة خدمة الكلام في جهازك أو متصفحك. يحفظ Panfolio النص الذي تحتفظ به فقط.',
    'Describing a recipe': 'وصف وصفة',
    'Your recipe': 'وصفتك',
    'Add recipe manually': 'إضافة وصفة يدويًا',
    'No saved recipes': 'لا توجد وصفات محفوظة',
    'There was a problem': 'حدثت مشكلة',
    'Not found': 'غير موجود',
    'That page does not exist.': 'تلك الصفحة غير موجودة.',
    'Go to library': 'الذهاب إلى المكتبة',
    'The selected file could not be read.': 'تعذرت قراءة الملف المحدد.',
    'That file is empty.': 'ذلك الملف فارغ.',
    'Backup file is not valid JSON.': 'ملف النسخة الاحتياطية JSON غير صالح.',
    'This file is not a Panfolio backup.':
        'هذا الملف ليس نسخة احتياطية من Panfolio.',
    'No scraper service is configured.': 'لا توجد خدمة استخراج مهيأة.',
    'Scraper service returned no HTML.': 'لم تُعد خدمة الاستخراج أي HTML.',
    'Scraper service returned {status}.': 'أعادت خدمة الاستخراج {status}.',
    'The scraper service could not be reached. Check SCRAPER_URL and the service logs.':
        'تعذر الوصول إلى خدمة الاستخراج. تحقق من SCRAPER_URL وسجلات الخدمة.',
    'The scraper service returned an unexpected response.':
        'أعادت خدمة الاستخراج استجابة غير متوقعة.',
    'The page returned no content.': 'لم تُعد الصفحة أي محتوى.',
    'The page could not be downloaded directly from this device.':
        'تعذر تنزيل الصفحة مباشرة من هذا الجهاز.',
    'The page could not be downloaded directly from this device. Panfolio used whatever preview information was available.':
        'تعذر تنزيل الصفحة مباشرة من هذا الجهاز. استخدم Panfolio معلومات المعاينة المتاحة.',
    'No structured recipe data was found, so the post caption was used. Review the ingredients and steps before saving.':
        'لم تُعثر على بيانات وصفة منظمة، لذا استُخدم وصف المنشور. راجع المكوّنات والخطوات قبل الحفظ.',
    'No ingredient list was found in the post. Add the ingredients in the editor before saving.':
        'لم تُعثر على قائمة مكوّنات في المنشور. أضف المكوّنات في المحرر قبل الحفظ.',
    'No recipe could be read from this {platform} link. Open the post, copy its caption or description, and paste it into the caption box below.':
        'تعذرت قراءة وصفة من رابط {platform} هذا. افتح المنشور وانسخ وصفه أو وصفه والصقه في مربع الوصف أدناه.',
    'Source: {url}': 'المصدر: {url}',
    'Shared from Panfolio': 'تمت المشاركة من Panfolio',
    'No recipe could be read from this {platform} link.':
        'تعذرت قراءة وصفة من رابط {platform} هذا.',
    'Could not import that link.': 'تعذر استيراد ذلك الرابط.',
    'Could not fetch that page.': 'تعذر تنزيل تلك الصفحة.',
    'Something went wrong.': 'حدث خطأ ما.',
    'No lists yet': 'لا توجد قوائم بعد',
    'Recipe': 'الوصفة',
    'Recipes in this cookbook': 'وصفات هذا الكتاب',
    'Manage': 'إدارة',
    'Close': 'إغلاق',
    'OK': 'حسنًا',
    'Yes': 'نعم',
    'No': 'لا',
    'Retry': 'إعادة المحاولة',
    'Search': 'بحث',
    'Loading...': 'جارٍ التحميل...',
    'No results': 'لا نتائج',
    'Add ingredients': 'إضافة مكوّنات',
    'Add steps': 'إضافة خطوات',
    'Delete recipe': 'حذف الوصفة',
    'Delete cookbook?': 'حذف كتاب الوصفات؟',
    'Remove': 'إزالة',
    'Share recipe': 'مشاركة الوصفة',
    'View recipe': 'عرض الوصفة',
    'Edit list': 'تعديل القائمة',
    'New': 'جديد',
    'Tomorrow': 'غدًا',
    'Yesterday': 'أمس',
    'Never': 'أبدًا',
    'At': 'عند',
    'of': 'من',
    'and': 'و',
    'or': 'أو',
    'count.recipe.zero': 'لا وصفات',
    'count.recipe.one': 'وصفة واحدة',
    'count.recipe.two': 'وصفتان',
    'count.recipe.few': '{count} وصفات',
    'count.recipe.many': '{count} وصفة',
    'count.recipe.other': '{count} وصفة',
    'count.ingredient.zero': 'لا مكوّنات',
    'count.ingredient.one': 'مكوّن واحد',
    'count.ingredient.two': 'مكوّنان',
    'count.ingredient.few': '{count} مكوّنات',
    'count.ingredient.many': '{count} مكوّنًا',
    'count.ingredient.other': '{count} مكوّن',
    'count.step.zero': 'لا خطوات',
    'count.step.one': 'خطوة واحدة',
    'count.step.two': 'خطوتان',
    'count.step.few': '{count} خطوات',
    'count.step.many': '{count} خطوة',
    'count.step.other': '{count} خطوة',
    'count.serving.zero': 'لا حصص',
    'count.serving.one': 'حصة واحدة',
    'count.serving.two': 'حصتان',
    'count.serving.few': '{count} حصص',
    'count.serving.many': '{count} حصة',
    'count.serving.other': '{count} حصة',
    'count.item.zero': 'لا عناصر',
    'count.item.one': 'عنصر واحد',
    'count.item.two': 'عنصران',
    'count.item.few': '{count} عناصر',
    'count.item.many': '{count} عنصرًا',
    'count.item.other': '{count} عنصر',
    'count.aisle.zero': 'لا ممرات',
    'count.aisle.one': 'ممر واحد',
    'count.aisle.two': 'ممران',
    'count.aisle.few': '{count} ممرات',
    'count.aisle.many': '{count} ممرًا',
    'count.aisle.other': '{count} ممر',
    'count.cookbook.zero': 'لا كتب وصفات',
    'count.cookbook.one': 'كتاب وصفات واحد',
    'count.cookbook.two': 'كتابا وصفات',
    'count.cookbook.few': '{count} كتب وصفات',
    'count.cookbook.many': '{count} كتاب وصفات',
    'count.cookbook.other': '{count} كتاب وصفات',
    'count.mealPlanEntry.zero': 'لا وجبات مخططة',
    'count.mealPlanEntry.one': 'وجبة مخططة واحدة',
    'count.mealPlanEntry.two': 'وجبتان مخططتان',
    'count.mealPlanEntry.few': '{count} وجبات مخططة',
    'count.mealPlanEntry.many': '{count} وجبة مخططة',
    'count.mealPlanEntry.other': '{count} وجبة مخططة',
    'count.weightEntry.zero': 'لا قيود وزن',
    'count.weightEntry.one': 'قيد وزن واحد',
    'count.weightEntry.two': 'قيدا وزن',
    'count.weightEntry.few': '{count} قيود وزن',
    'count.weightEntry.many': '{count} قيد وزن',
    'count.weightEntry.other': '{count} قيد وزن',
    'count.waterLog.zero': 'لا سجلات ماء',
    'count.waterLog.one': 'سجل ماء واحد',
    'count.waterLog.two': 'سجلا ماء',
    'count.waterLog.few': '{count} سجلات ماء',
    'count.waterLog.many': '{count} سجل ماء',
    'count.waterLog.other': '{count} سجل ماء',
    'count.groceryList.zero': 'لا قوائم تسوق',
    'count.groceryList.one': 'قائمة تسوق واحدة',
    'count.groceryList.two': 'قائمتا تسوق',
    'count.groceryList.few': '{count} قوائم تسوق',
    'count.groceryList.many': '{count} قائمة تسوق',
    'count.groceryList.other': '{count} قائمة تسوق',
    'count.timeCooked.zero': 'لم تُطهَ بعد',
    'count.timeCooked.one': 'طُهيت مرة واحدة',
    'count.timeCooked.two': 'طُهيت مرتين',
    'count.timeCooked.few': 'طُهيت {count} مرات',
    'count.timeCooked.many': 'طُهيت {count} مرة',
    'count.timeCooked.other': 'طُهيت {count} مرة',
    'A calm home for everything you cook.': 'بيت هادئ لكل ما تطهينه.',
    'Clear search': 'مسح البحث',
    'Decrease {label}': 'تقليل {label}',
    'Increase {label}': 'زيادة {label}',
    'A cloud project, such as Supabase or Firebase.':
        'مشروع سحابي مثل Supabase أو Firebase.',
    'A project URL and API key added to the build.':
        'عنوان URL للمشروع ومفتاح API مضافان إلى البناء.',
    'A recipes table with row-level security.':
        'جدول وصفات مع أمان على مستوى الصفوف.',
    'About you': 'عنك',
    'Add a recipe': 'إضافة وصفة',
    'Add to favorites': 'إضافة إلى المفضلة',
    'Anything worth remembering for next time.':
        'أي شيء يستحق التذكّر في المرة القادمة.',
    'Basics': 'الأساسيات',
    'Bring any recipe home': 'اجمع أي وصفة إلى مكتبتك',
    'Captions, notes or a text file': 'تعليقات أو ملاحظات أو ملف نصي',
    'Choose a Panfolio JSON backup from this device or your cloud storage.':
        'اختر نسخة احتياطية JSON من Panfolio على هذا الجهاز أو في التخزين السحابي.',
    'Choose a list for these ingredients.': 'اختر قائمة لهذه المكوّنات.',
    'Clear filters': 'مسح عوامل التصفية',
    'Close cooking mode': 'إغلاق وضع الطهي',
    'Cook offline': 'اطبخ دون اتصال',
    'Cook with intention': 'اطبخ بوعي',
    'Cookbook actions': 'إجراءات كتاب الوصفات',
    'Cookbook photo': 'صورة كتاب الوصفات',
    'Cooking mode': 'وضع الطهي',
    'Could not import that social link. Open the post, copy its caption, and paste it below.':
        'تعذّر استيراد رابط التواصل هذا. افتح المنشور وانسخ التعليق وألصقه أدناه.',
    'Create a complete JSON backup of your recipes, plans, lists, cookbooks and health history.':
        'أنشئ نسخة احتياطية JSON كاملة من وصفاتك وخططك وقوائمك وكتب وصفاتك وسجل صحتك.',
    'DRAFT': 'مسودة',
    'Daily target': 'الهدف اليومي',
    'Device sync': 'مزامنة الجهاز',
    'Estimated from your planned meals': 'مقدّر من وجباتك المخطّطة',
    'Export a backup on this device and restore it on another. This works on web, Android, iOS, and desktop.':
        'صدّر نسخة احتياطية على هذا الجهاز واستعدها على جهاز آخر. يعمل ذلك على الويب وAndroid وiOS وسطح المكتب.',
    'Grocery lists': 'قوائم التسوّق',
    'Group recipes your way.': 'نظّم الوصفات كما تحب.',
    'Hands-free': 'دون استخدام اليدين',
    'Help future-you find this recipe.':
        'ساعد نفسك في المستقبل على إيجاد هذه الوصفة.',
    'Before you import': 'قبل الاستيراد',
    'I agree': 'أوافق',
    'Take photo': 'التقاط صورة',
    'Could not open the camera or photo library.':
        'تعذّر فتح الكاميرا أو مكتبة الصور.',
    'Only import recipes you have the right to save or adapt. Imported content stays on this device and is never uploaded by Panfolio. You are responsible for respecting copyright and each site\'s terms.':
        'استورد فقط الوصفات التي تملك حق حفظها أو تعديلها. يبقى المحتوى المستورد على هذا الجهاز ولا ترسله Panfolio أبدًا. أنت مسؤول عن احترام حقوق النشر وشروط كل موقع.',
    'Import a recipe': 'استيراد وصفة',
    'Import anywhere': 'استيراد من أي مكان',
    'Importing a backup replaces the data currently on this device.':
        'استيراد نسخة احتياطية يستبدل البيانات الحالية على هذا الجهاز.',
    'Instagram, TikTok, YouTube and more': 'Instagram وTikTok وYouTube والمزيد',
    'Keep tweaks, substitutions, and family favourites here.':
        'احفظ هنا تعديلاتك وبدائلك ووصفات عائلتك المفضلة.',
    'Link to where it came from or add a cover photo.':
        'أضف رابط المصدر أو صورة غلاف.',
    'Local-first': 'محلي أولًا',
    'Made for home cooks': 'صُنع لعشّاق الطبخ المنزلي',
    'Manual entry': 'إدخال يدوي',
    'Match your system or choose a look for Panfolio.':
        'اتبع نظام جهازك أو اختر مظهر Panfolio.',
    'Meal entries': 'إدخالات الوجبات',
    'Methods': 'الطرق',
    'More': 'المزيد',
    'Move your data': 'انقل بياناتك',
    'Name your recipe and set the essentials.': 'سمِّ وصفتك وحدّد الأساسيات.',
    'Next week': 'الأسبوع القادم',
    'No notes yet': 'لا ملاحظات بعد',
    'OR IMPORT': 'أو استورد',
    'Open backup & restore': 'فتح النسخ الاحتياطي والاستعادة',
    'Open meal planner': 'فتح مخطط الوجبات',
    'Open the post, copy its share link, and paste it below.':
        'افتح المنشور وانسخ رابط المشاركة وألصقه أدناه.',
    'Order for': 'اطلب لـ',
    'Organize': 'التنظيم',
    'Other ways to import': 'طرق أخرى للاستيراد',
    'Overview': 'نظرة عامة',
    'Panfolio': 'Panfolio',
    'Paste a recipe link, scan a cookbook page, or dictate a dish. Panfolio turns it into an editable recipe that stays yours.':
        'ألصق رابط وصفة أو امسح صفحة كتاب طبخ أو أملِ طبقًا. يحوّله Panfolio إلى وصفة قابلة للتعديل تبقى ملكك.',
    'Paste text': 'لصق النص',
    'Pick a recipe for this slot.': 'اختر وصفة لهذا الموعد.',
    'Previous step': 'الخطوة السابقة',
    'Previous week': 'الأسبوع السابق',
    'Prices and availability are set by each retailer. Panfolio never places an order for you.':
        'الأسعار والتوفّر يحددهما كل متجر. Panfolio لا يقدّم أي طلب نيابة عنك.',
    'Reading aloud': 'القراءة بصوت عالٍ',
    'Recipe URL': 'رابط الوصفة',
    'Remove from favorites': 'إزالة من المفضلة',
    'Remove your goal?': 'إزالة هدفك؟',
    'Save from social': 'حفظ من وسائل التواصل',
    'Say the recipe out loud': 'انطق الوصفة بصوت عالٍ',
    'Scan a page or recipe card': 'امسح صفحة أو بطاقة وصفة',
    'See all': 'عرض الكل',
    'Social post': 'منشور اجتماعي',
    'Source & media': 'المصدر والوسائط',
    'Start from a blank recipe': 'ابدأ بوصفة فارغة',
    'Start from scratch or bring one in from anywhere.':
        'ابدأ من الصفر أو استورد وصفة من أي مكان.',
    'Start {start} – Goal {target} {unit}':
        'البداية {start} – الهدف {target} {unit}',
    'Switch the interface language across the app.':
        'غيّر لغة الواجهة في التطبيق بأكمله.',
    'Take a clear, well-lit photo of a cookbook page or recipe card. Panfolio reads the text and lets you review it before saving.':
        'التقط صورة واضحة وجيدة الإضاءة لصفحة كتاب طبخ أو بطاقة وصفة. يقرأ Panfolio النص ويتيح لك مراجعته قبل الحفظ.',
    'This week': 'هذا الأسبوع',
    'Time': 'الوقت',
    "Today's planned meals": 'وجبات اليوم المخطّطة',
    'Used for ingredients, weight and nutrition.':
        'يُستخدم للمكوّنات والوزن والتغذية.',
    'Voice note': 'ملاحظة صوتية',
    'Water logs': 'سجلات الماء',
    'Week plan': 'خطة الأسبوع',
    'Weekly change': 'التغيّر الأسبوعي',
    'Weight entries': 'إدخالات الوزن',
    'Works with most recipe blogs and publisher sites. Social links are detected automatically.':
        'يعمل مع معظم مدوّنات الوصفات ومواقع الناشرين. تُكتشف روابط التواصل تلقائيًا.',
    'Your calorie target and macro goals will be cleared. Weight and water history will be kept.':
        'سيتم مسح هدف السعرات وأهداف المغذيات الكبرى. سيبقى سجل الوزن والماء محفوظًا.',
    'Your collections': 'مجموعاتك',
    'Your current data will be replaced with this backup.':
        'سيتم استبدال بياناتك الحالية بهذه النسخة الاحتياطية.',
    'Your data, portable': 'بياناتك قابلة للنقل',
    'Your goal': 'هدفك',
    'Your kitchen, your data. Everything stays on this device.':
        'مطبخك وبياناتك. كل شيء يبقى على هذا الجهاز.',
    'Your library': 'مكتبتك',
    'https://...': 'https://...',
    'kcal per day': 'سعرة حرارية يوميًا',
    '{planned} of {total} meals planned': '{planned} من {total} وجبة مخطّطة',
    '{value} of {target} kcal': '{value} من {target} سعرة حرارية',
    '{value} {unit} per week': '{value} {unit} أسبوعيًا',
    'Load more': 'تحميل المزيد',
    'Ad': 'إعلان',
    'Banner ad preview': 'معاينة إعلان البانر',
    'A word about ads': 'كلمة عن الإعلانات',
    'Panfolio shows a small number of ads to stay free. On iOS, you can allow tracking so ads are more relevant. You can change this at any time in Settings.':
        'يعرض Panfolio عددًا صغيرًا من الإعلانات ليبقى مجانيًا. على iOS، يمكنك السماح بالتتبع لتكون الإعلانات أكثر ملاءمة. يمكنك تغيير ذلك في أي وقت من الإعدادات.',
    'Continue': 'متابعة',
    'Privacy choices': 'خيارات الخصوصية',
    'Manage ad personalization and tracking permissions':
        'إدارة تخصيص الإعلانات وأذونات التتبع',
    'Privacy policy': 'سياسة الخصوصية',
    'Read how Panfolio handles your data':
        'اقرأ كيف يتعامل Panfolio مع بياناتك',
    'No privacy choices are required right now.':
        'لا توجد خيارات خصوصية مطلوبة حاليًا.',
    'The privacy policy link is not configured yet. Recipes and health entries stay on this device. Ads use Google AdMob and never receive health data.':
        'رابط سياسة الخصوصية غير مهيأ بعد. تبقى الوصفات وبيانات الصحة على هذا الجهاز. تستخدم الإعلانات Google AdMob ولا تتلقى بيانات الصحة أبدًا.',
    'Not enough free storage to save the backup. Free up space and try again.':
        'لا توجد مساحة تخزين كافية لحفظ النسخة الاحتياطية. حرّر بعض المساحة وحاول مرة أخرى.',
    'The backup file could not be saved.': 'تعذّر حفظ ملف النسخة الاحتياطية.',
    'Backup file is damaged.': 'ملف النسخة الاحتياطية تالف.',
    'Recipes unavailable': 'الوصفات غير متاحة',
    'Panfolio could not open the local recipe database. Nothing was deleted or overwritten. Try again.':
        'تعذّر على Panfolio فتح قاعدة بيانات الوصفات المحلية. لم يُحذف أو يُستبدل أي شيء. حاول مرة أخرى.',
  };
}

extension AppStringsContext on BuildContext {
  Locale get appLocale => Localizations.localeOf(this);

  String tr(String key, {Map<String, Object?> args = const {}}) {
    return AppStrings.tr(appLocale, key, args: args);
  }

  String trc(String noun, int count, {Map<String, Object?> args = const {}}) {
    return AppStrings.count(appLocale, noun, count, args: args);
  }

  String minutes(int? minutes) => AppStrings.minutes(appLocale, minutes);

  String timerLabel(Duration duration) =>
      AppStrings.duration(appLocale, duration);

  String aisle(String aisle) => AppStrings.aisle(appLocale, aisle);

  String serviceMessage(String message) =>
      AppStrings.serviceMessage(appLocale, message);
}
