import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/core/ads/ad_policy.dart';
import 'package:panfolio/data/services/backup_service.dart';
import 'package:panfolio/domain/entities/app_settings.dart';
import 'package:panfolio/domain/entities/health.dart';
import 'package:panfolio/domain/entities/recipe.dart';

void main() {
  group('HealthProfile safety', () {
    final now = DateTime(2026, 1, 1);

    HealthProfile profile({
      required BiologicalSex sex,
      double? manualCalorieTarget,
    }) {
      return HealthProfile(
        goal: FitnessGoal.lose,
        sex: sex,
        age: 30,
        heightCm: 165,
        weightKg: 60,
        targetWeightKg: 55,
        activityLevel: ActivityLevel.sedentary,
        manualCalorieTarget: manualCalorieTarget,
        updatedAt: now,
      );
    }

    test('clamps a manual target to the safe lower bound', () {
      expect(
        profile(
          sex: BiologicalSex.female,
          manualCalorieTarget: 800,
        ).calorieTarget,
        1200,
      );
      expect(
        profile(
          sex: BiologicalSex.male,
          manualCalorieTarget: 1000,
        ).calorieTarget,
        1500,
      );
    });

    test('clamps a manual target to the safe upper bound', () {
      expect(
        profile(
          sex: BiologicalSex.female,
          manualCalorieTarget: 9000,
        ).calorieTarget,
        6000,
      );
    });

    test('keeps a manual target inside the safe range', () {
      expect(
        profile(
          sex: BiologicalSex.female,
          manualCalorieTarget: 2100,
        ).calorieTarget,
        2100,
      );
    });
  });

  group('AdPolicy', () {
    final now = DateTime(2026, 1, 10, 12);

    AppSettings settings({
      bool onboardingDone = true,
      DateTime? firstLaunchAt,
      int sessionCount = 0,
    }) {
      return AppSettings(
        onboardingDone: onboardingDone,
        firstLaunchAt: firstLaunchAt,
        sessionCount: sessionCount,
      );
    }

    test('never shows ads before onboarding completes', () {
      expect(
        AdPolicy.isEligible(settings(onboardingDone: false), release: false),
        false,
      );
      expect(
        AdPolicy.isEligible(
          settings(onboardingDone: false),
          release: true,
          now: now,
        ),
        false,
      );
    });

    test('allows debug builds immediately after onboarding', () {
      expect(AdPolicy.isEligible(settings(), release: false), true);
    });

    test('enforces the grace period in release builds', () {
      expect(
        AdPolicy.isEligible(
          settings(
            firstLaunchAt: now.subtract(const Duration(hours: 47)),
            sessionCount: 10,
          ),
          release: true,
          now: now,
        ),
        false,
      );
      expect(
        AdPolicy.isEligible(
          settings(
            firstLaunchAt: now.subtract(const Duration(hours: 49)),
            sessionCount: 10,
          ),
          release: true,
          now: now,
        ),
        true,
      );
    });

    test('enforces the minimum session count in release builds', () {
      expect(
        AdPolicy.isEligible(
          settings(
            firstLaunchAt: now.subtract(const Duration(days: 7)),
            sessionCount: 4,
          ),
          release: true,
          now: now,
        ),
        false,
      );
      expect(
        AdPolicy.isEligible(
          settings(
            firstLaunchAt: now.subtract(const Duration(days: 7)),
            sessionCount: 5,
          ),
          release: true,
          now: now,
        ),
        true,
      );
    });

    test('keeps the requested placement cadence', () {
      expect(AdPolicy.gracePeriod, const Duration(hours: 48));
      expect(AdPolicy.minimumSessions, 5);
      expect(AdPolicy.libraryInterval, 10);
    });
  });

  group('BackupService stream format', () {
    final now = DateTime(2026, 1, 1);
    late BackupService service;
    late BackupPayload payload;

    setUp(() {
      service = BackupService();
      payload = BackupPayload(
        recipes: [
          Recipe(id: 'r1', title: 'Soup', createdAt: now, updatedAt: now),
        ],
        groceryLists: const [],
        mealPlan: const [],
      );
    });

    test('writes a JSONL header and one object per line', () {
      final lines = const LineSplitter().convert(service.encode(payload));
      final header = jsonDecode(lines.first) as Map<String, dynamic>;
      expect(header['app'], BackupService.appId);
      expect(header['version'], BackupService.formatVersion);
      expect(header['format'], BackupService.lineFormat);
      expect(
        lines
            .skip(1)
            .map((line) => jsonDecode(line))
            .map((line) => (line as Map)['type']),
        ['recipe', 'health'],
      );
    });

    test('decodes a chunked JSONL stream', () async {
      final bytes = utf8.encode(service.encode(payload));
      final chunks = <List<int>>[];
      for (var i = 0; i < bytes.length; i += 7) {
        chunks.add(
          bytes.sublist(i, i + 7 > bytes.length ? bytes.length : i + 7),
        );
      }

      final decoded = await service.decodeStream(Stream.fromIterable(chunks));
      expect(decoded.recipes, hasLength(1));
      expect(decoded.recipes.single.title, 'Soup');
    });

    test('falls back to legacy JSON backups', () async {
      const legacy =
          '{"app":"papricka","version":1,"recipes":'
          '[{"id":"old","title":"Toast","createdAt":"2026-01-01T00:00:00.000",'
          '"updatedAt":"2026-01-01T00:00:00.000"}],"groceryLists":[],"mealPlan":[]}';
      final decoded = await service.decodeStream(
        Stream.value(utf8.encode(legacy)),
      );
      expect(decoded.recipes.single.title, 'Toast');
    });

    test('decodes legacy JSONL headers', () async {
      const legacy =
          '{"app":"papricka","version":2,"format":"jsonl"}\n'
          '{"type":"recipe","data":{"id":"old","title":"Toast",'
          '"createdAt":"2026-01-01T00:00:00.000",'
          '"updatedAt":"2026-01-01T00:00:00.000"}}\n';
      final decoded = await service.decodeStream(
        Stream.value(utf8.encode(legacy)),
      );
      expect(decoded.recipes.single.title, 'Toast');
    });
  });
}
