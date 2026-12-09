import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/services/scraper_client.dart';
import 'package:panfolio/domain/entities/health.dart';
import 'package:panfolio/domain/entities/meal_plan.dart';
import 'package:panfolio/domain/entities/recipe.dart';
import 'package:panfolio/domain/services/meal_nutrition.dart';
import 'package:panfolio/domain/services/recipe_text_parser.dart';
import 'package:panfolio/domain/services/timer_detector.dart';
import 'package:panfolio/domain/services/voice_command_parser.dart';
import 'package:panfolio/domain/services/voice_recipe_formatter.dart';

void main() {
  group('HealthProfile', () {
    final profile = HealthProfile(
      goal: FitnessGoal.maintain,
      sex: BiologicalSex.male,
      age: 30,
      heightCm: 180,
      weightKg: 80,
      targetWeightKg: 75,
      activityLevel: ActivityLevel.moderate,
      updatedAt: DateTime(2026, 1, 1),
    );

    test('uses Mifflin-St Jeor BMR and activity factor', () {
      expect(profile.bmr, closeTo(1780, 0.01));
      expect(profile.maintenanceCalories, closeTo(2759, 0.01));
      expect(profile.calorieTarget, closeTo(2759, 0.01));
    });

    test('adjusts for weight loss without going below the floor', () {
      final lose = profile.copyWith(
        goal: FitnessGoal.lose,
        weeklyChangeKg: 0.5,
      );
      expect(lose.calorieTarget, closeTo(2209, 0.01));

      final veryLow = HealthProfile(
        goal: FitnessGoal.lose,
        sex: BiologicalSex.female,
        age: 80,
        heightCm: 150,
        weightKg: 40,
        targetWeightKg: 40,
        activityLevel: ActivityLevel.sedentary,
        weeklyChangeKg: 1,
        updatedAt: DateTime(2026, 1, 1),
      );
      expect(veryLow.calorieTarget, 1200);
    });

    test('honours a manual calorie target and splits macros', () {
      final manual = profile.copyWith(manualCalorieTarget: 1800);
      expect(manual.calorieTarget, 1800);
      final macroCalories =
          manual.proteinTargetGrams * 4 +
          manual.carbsTargetGrams * 4 +
          manual.fatTargetGrams * 9;
      expect(macroCalories, closeTo(1800, 0.01));
    });

    test('round-trips profile JSON', () {
      final restored = HealthProfile.fromJson(profile.toJson());
      expect(restored.goal, profile.goal);
      expect(restored.sex, profile.sex);
      expect(restored.age, profile.age);
      expect(restored.heightCm, profile.heightCm);
      expect(restored.activityLevel, profile.activityLevel);
      expect(restored.targetWeightKg, profile.targetWeightKg);
      expect(restored.calorieTarget, closeTo(profile.calorieTarget, 0.01));
    });
  });

  group('HealthData', () {
    test('sums water per day and finds latest and first weight', () {
      final data = HealthData(
        waterLogs: [
          WaterLog(date: DateTime(2026, 11, 8, 8), milliliters: 250),
          WaterLog(date: DateTime(2026, 11, 8, 14), milliliters: 500),
          WaterLog(date: DateTime(2026, 11, 7), milliliters: 750),
        ],
        weightEntries: [
          WeightEntry(id: 'old', date: DateTime(2026, 10, 1), weightKg: 82),
          WeightEntry(id: 'new', date: DateTime(2026, 11, 1), weightKg: 79.5),
        ],
      );

      expect(data.waterFor(DateTime(2026, 11, 8, 20)), 750);
      expect(data.waterFor(DateTime(2026, 11, 7)), 750);
      expect(data.waterFor(DateTime(2026, 11, 9)), 0);
      expect(data.latestWeight?.id, 'new');
      expect(data.firstWeight?.id, 'old');
      expect(data.currentWeightKg, 79.5);
      expect(data.startingWeightKg, 82);
    });

    test('round-trips water, weights and goal', () {
      final data = HealthData(
        waterGoalMl: 2500,
        waterLogs: [WaterLog(date: DateTime(2026, 11, 8), milliliters: 500)],
        weightEntries: [
          WeightEntry(id: 'w1', date: DateTime(2026, 11, 8), weightKg: 70),
        ],
      );
      final restored = HealthData.fromJson(data.toJson());
      expect(restored.waterGoalMl, 2500);
      expect(restored.waterFor(DateTime(2026, 11, 8)), 500);
      expect(restored.latestWeight?.weightKg, 70);
    });
  });

  group('MealNutritionCalculator', () {
    final recipe = Recipe(
      id: 'r1',
      title: 'Test recipe',
      calories: 400,
      proteinGrams: 20,
      carbsGrams: 40,
      fatGrams: 10,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    test('scales custom nutrition by servings override', () {
      final entry = MealPlanEntry(
        id: 'e1',
        date: DateTime(2026, 11, 8),
        mealType: MealType.dinner,
        recipeId: 'r1',
        servingsOverride: 2,
      );
      final nutrition = MealNutritionCalculator().forEntry(recipe, entry);
      expect(nutrition.calories, 800);
      expect(nutrition.proteinGrams, 40);
      expect(nutrition.carbsGrams, 80);
      expect(nutrition.fatGrams, 20);
    });

    test('aggregates entries for the selected day only', () {
      final calculator = MealNutritionCalculator();
      final entries = [
        MealPlanEntry(
          id: 'e1',
          date: DateTime(2026, 11, 8),
          mealType: MealType.lunch,
          recipeId: 'r1',
        ),
        MealPlanEntry(
          id: 'e2',
          date: DateTime(2026, 11, 8),
          mealType: MealType.dinner,
          recipeId: 'r1',
          servingsOverride: 2,
        ),
        MealPlanEntry(
          id: 'e3',
          date: DateTime(2026, 11, 9),
          mealType: MealType.breakfast,
          recipeId: 'r1',
        ),
      ];
      final day = calculator.forDay(DateTime(2026, 11, 8), entries, {
        'r1': recipe,
      });
      expect(day.calories, 1200);
      expect(day.proteinGrams, 60);
      expect(day.carbsGrams, 120);
      expect(day.fatGrams, 30);
    });
  });

  group('TimerDetector', () {
    final detector = TimerDetector();

    test('finds minutes, ranges, hours and fractions', () {
      expect(
        detector.first('Bake for 20-25 minutes')?.duration,
        const Duration(minutes: 20),
      );
      expect(detector.detect('Bake for 20-25 minutes').map((e) => e.duration), [
        const Duration(minutes: 20),
        const Duration(minutes: 25),
      ]);
      expect(
        detector.first('Simmer for five minutes')?.duration,
        const Duration(minutes: 5),
      );
      expect(
        detector.first('Rest for ½ hour')?.duration,
        const Duration(minutes: 30),
      );
      expect(
        detector.first('Cook for 1.5 hours')?.duration,
        const Duration(minutes: 90),
      );
      expect(
        detector.first('Wait an hour')?.duration,
        const Duration(hours: 1),
      );
      expect(detector.first('Cook for twenty-five minutes')?.label, '25 min');
    });

    test('deduplicates repeated durations and labels them', () {
      final suggestions = detector.detect('Wait 2 minutes, then 2 minutes.');
      expect(suggestions, hasLength(1));
      expect(suggestions.first.label, '2 min');
    });
  });

  group('VoiceCommandParser', () {
    final parser = VoiceCommandParser();

    test('maps cooking commands', () {
      expect(parser.parse('next step'), VoiceCommand.next);
      expect(parser.parse('go back'), VoiceCommand.previous);
      expect(parser.parse('repeat that'), VoiceCommand.repeat);
      expect(
        parser.parse('start a timer for ten minutes'),
        VoiceCommand.startTimer,
      );
      expect(parser.parse('show ingredients'), VoiceCommand.ingredients);
      expect(parser.parse('finish cooking'), VoiceCommand.finish);
      expect(parser.parse('stop listening'), VoiceCommand.stopListening);
      expect(parser.parse('stop timer'), VoiceCommand.pause);
      expect(parser.parse('what is the weather'), VoiceCommand.unknown);
    });
  });

  group('VoiceRecipeFormatter', () {
    final formatter = VoiceRecipeFormatter();

    test('splits headings and sentences into parsable lines', () {
      final formatted = formatter.format(
        'Creamy pasta. Ingredients: two hundred grams pasta, one cup cream. '
        'Instructions: Boil the pasta. Mix and serve.',
      );
      expect(formatted.split('\n'), [
        'Creamy pasta.',
        'Ingredients',
        '200 grams pasta',
        '1 cup cream.',
        'Instructions',
        'Boil the pasta.',
        'Mix and serve.',
      ]);
    });

    test('recognizes a heading at the start of the transcript', () {
      final formatted = formatter.format(
        'Ingredients: two eggs, one cup milk. Instructions: whisk.',
      );
      expect(formatted.split('\n'), [
        'Ingredients',
        '2 eggs',
        '1 cup milk.',
        'Instructions',
        'whisk.',
      ]);
    });

    test('splits headings in unpunctuated dictation', () {
      final formatted = formatter.format(
        'Creamy tomato pasta ingredients 200 grams pasta one cup tomato sauce '
        'instructions boil the pasta mix and serve',
      );
      final parsed = RecipeTextParser().parse(formatted);
      expect(parsed.title, 'Creamy tomato pasta');
      expect(parsed.ingredients, ['200 grams pasta', '1 cup tomato sauce']);
      expect(parsed.instructions, ['boil the pasta mix and serve']);
    });

    test('does not treat prose mentions of ingredients as headings', () {
      final formatted = formatter.format(
        'Check out the reel for ingredients and method!',
      );
      expect(formatted, 'Check out the reel for ingredients and method!');
    });

    test('splits dictated ingredient lists into separate lines', () {
      final formatted = formatter.format(
        'Pancakes. Ingredients: two eggs, one cup milk and two tablespoons '
        'sugar, 1 pinch salt. Instructions: whisk everything.',
      );
      final parsed = RecipeTextParser().parse(formatted);
      expect(parsed.ingredients, [
        '2 eggs',
        '1 cup milk',
        '2 tablespoons sugar',
        '1 pinch salt.',
      ]);
      expect(parsed.instructions, ['whisk everything.']);
    });

    test('normalizes spoken fractions and articles', () {
      final formatted = formatter.format(
        'Ingredients: half a cup of milk, a pinch of salt.',
      );
      expect(formatted.split('\n'), [
        'Ingredients',
        '0.5 cup of milk',
        '1 pinch of salt.',
      ]);
    });
  });

  group('ScraperClient', () {
    test('is only configured when a URL is supplied', () {
      expect(ScraperClient(baseUrl: '').isConfigured, isFalse);
      expect(
        ScraperClient(baseUrl: 'http://localhost:8001').isConfigured,
        isTrue,
      );
    });
  });
}
