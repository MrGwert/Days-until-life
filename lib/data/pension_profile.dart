import '../core/pension_calculator.dart';

enum PensionMode { waiting, retired }

class PensionProfile {
  const PensionProfile({
    required this.mode,
    required this.birthDate,
    required this.gender,
    required this.pensionDate,
    this.customPensionDate = false,
  });

  final PensionMode mode;
  final DateTime birthDate;
  final PensionGender gender;

  /// Для waiting — расчётная/изменённая пользователем дата выхода.
  /// Для retired — фактическая дата выхода на пенсию.
  final DateTime pensionDate;
  final bool customPensionDate;

  Map<String, Object> toMap() => {
        'mode': mode.name,
        'birthDate': _dateString(birthDate),
        'gender': gender.name,
        'pensionDate': _dateString(pensionDate),
        'customPensionDate': customPensionDate,
      };

  factory PensionProfile.fromMap(Map<String, dynamic> map) {
    return PensionProfile(
      mode: PensionMode.values.byName(map['mode'] as String),
      birthDate: DateTime.parse(map['birthDate'] as String),
      gender: PensionGender.values.byName(map['gender'] as String),
      pensionDate: DateTime.parse(map['pensionDate'] as String),
      customPensionDate: map['customPensionDate'] == true,
    );
  }

  static String _dateString(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
