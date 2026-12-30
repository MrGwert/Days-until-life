/// Предварительный расчёт общеустановленного возраста выхода
/// на страховую пенсию по старости в Российской Федерации.
///
/// Льготные и досрочные основания здесь намеренно не учитываются.
enum PensionGender { male, female }

class PensionAge {
  const PensionAge(this.years, [this.months = 0]);

  final int years;
  final int months;
}

class PensionCalculator {
  const PensionCalculator._();

  static PensionAge generalAgeFor(DateTime birthDate, PensionGender gender) {
    final year = birthDate.year;

    if (gender == PensionGender.male) {
      if (year <= 1958) return const PensionAge(60);
      if (year == 1959) return const PensionAge(60, 6);
      if (year == 1960) return const PensionAge(61, 6);
      if (year == 1961) return const PensionAge(63);
      if (year == 1962) return const PensionAge(64);
      return const PensionAge(65);
    }

    if (year <= 1963) return const PensionAge(55);
    if (year == 1964) return const PensionAge(55, 6);
    if (year == 1965) return const PensionAge(56, 6);
    if (year == 1966) return const PensionAge(58);
    if (year == 1967) return const PensionAge(59);
    return const PensionAge(60);
  }

  /// Дата достижения общеустановленного пенсионного возраста.
  /// Прибавление месяцев сохраняет число рождения, если оно существует
  /// в целевом месяце; иначе используется последний день месяца.
  static DateTime generalRetirementDate(
    DateTime birthDate,
    PensionGender gender,
  ) {
    final age = generalAgeFor(birthDate, gender);
    return addMonthsClamped(
      birthDate,
      age.years * 12 + age.months,
    );
  }

  static DateTime addMonthsClamped(DateTime date, int months) {
    final totalMonths = date.year * 12 + date.month - 1 + months;
    final year = totalMonths ~/ 12;
    final month = totalMonths % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = date.day > lastDay ? lastDay : date.day;
    return DateTime(year, month, day);
  }

  /// Считает календарные дни без ошибок на переходах летнего времени.
  /// Результат положительный, если [to] позже [from].
  static int daysBetween(DateTime from, DateTime to) {
    final fromUtc = DateTime.utc(from.year, from.month, from.day);
    final toUtc = DateTime.utc(to.year, to.month, to.day);
    return toUtc.difference(fromUtc).inDays;
  }
}
