import 'package:days_until_life/core/pension_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PensionCalculator — общий возраст выхода на пенсию', () {
    test('мужчина 1962 года рождения — 64 года', () {
      expect(
        PensionCalculator.generalRetirementDate(
          DateTime(1962, 8, 7),
          PensionGender.male,
        ),
        DateTime(2026, 8, 7),
      );
    });

    test('женщина 1967 года рождения — 59 лет', () {
      expect(
        PensionCalculator.generalRetirementDate(
          DateTime(1967, 3, 12),
          PensionGender.female,
        ),
        DateTime(2026, 3, 12),
      );
    });

    test('учитывает переходные поколения: мужчина 1959 года', () {
      expect(
        PensionCalculator.generalRetirementDate(
          DateTime(1959, 8, 31),
          PensionGender.male,
        ),
        DateTime(2020, 2, 29),
      );
    });

    test('учитывает переходные поколения: женщина 1965 года', () {
      expect(
        PensionCalculator.generalRetirementDate(
          DateTime(1965, 9, 10),
          PensionGender.female,
        ),
        DateTime(2022, 3, 10),
      );
    });

    test('считает календарные дни независимо от перехода времени', () {
      expect(
        PensionCalculator.daysBetween(
          DateTime(2026, 3, 28),
          DateTime(2026, 3, 30),
        ),
        2,
      );
    });
  });
}
