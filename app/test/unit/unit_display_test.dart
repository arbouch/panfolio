import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/core/utils/unit_display.dart';
import 'package:panfolio/domain/entities/app_settings.dart';

void main() {
  group('convertForDisplay', () {
    test('converts imperial volume to metric', () {
      final result = convertForDisplay(1, 'cup', UnitSystem.metric);
      expect(result.unit, 'ml');
      expect(result.quantity, closeTo(236.6, 0.5));
    });

    test('converts large metric volumes to litres', () {
      final result = convertForDisplay(5, 'cups', UnitSystem.metric);
      expect(result.unit, 'l');
      expect(result.quantity, closeTo(1.18, 0.02));
    });

    test('converts imperial weight to metric', () {
      final result = convertForDisplay(8, 'oz', UnitSystem.metric);
      expect(result.unit, 'g');
      expect(result.quantity, closeTo(226.8, 1));
    });

    test('converts metric volume to imperial cups', () {
      final result = convertForDisplay(500, 'ml', UnitSystem.imperial);
      expect(result.unit, 'cup');
      expect(result.quantity, closeTo(2.11, 0.05));
    });

    test('converts metric weight to imperial ounces', () {
      final result = convertForDisplay(100, 'g', UnitSystem.imperial);
      expect(result.unit, 'oz');
      expect(result.quantity, closeTo(3.53, 0.05));
    });

    test('keeps units that do not need conversion', () {
      final result = convertForDisplay(2, 'cloves', UnitSystem.metric);
      expect(result.unit, 'cloves');
      expect(result.quantity, 2);
    });
  });
}
