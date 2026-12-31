import '../core/pension_calculator.dart';

enum PensionMode { waiting, retired }

class PensionProfile {
  const PensionProfile({
    required this.mode,
    required this.birthDate,
    required this.gender,
    required this.pensionDate,
    this.customPensionDate = false,
    this.notificationHour = 9,
    this.notificationMinute = 0,
  });

  final PensionMode mode;
  final DateTime birthDate;
  final PensionGender gender;

  /// Для waiting — расчётная/изменённая пользователем дата выхода.
  /// Для retired — фактическая дата выхода на пенсию.
  final DateTime pensionDate;
  final bool customPensionDate;
  final int notificationHour;
  final int notificationMinute;

  Map<String, Object> toMap() => {
        'mode': mode.name,
        'birthDate': _dateString(birthDate),
        'gender': gender.name,
        'pensionDate': _dateString(pensionDate),
        'customPensionDate': customPensionDate,
        'notificationHour': notificationHour,
        'notificationMinute': notificationMinute,
      };

  factory PensionProfile.fromMap(Map<String, dynamic> map) {
    return PensionProfile(
      mode: PensionMode.values.byName(map['mode'] as String),
      birthDate: DateTime.parse(map['birthDate'] as String),
      gender: PensionGender.values.byName(map['gender'] as String),
      pensionDate: DateTime.parse(map['pensionDate'] as String),
      customPensionDate: map['customPensionDate'] == true,
      notificationHour: (map['notificationHour'] as num?)?.toInt() ?? 9,
      notificationMinute: (map['notificationMinute'] as num?)?.toInt() ?? 0,
    );
  }

  PensionProfile copyWith({
    PensionMode? mode,
    DateTime? birthDate,
    PensionGender? gender,
    DateTime? pensionDate,
    bool? customPensionDate,
    int? notificationHour,
    int? notificationMinute,
  }) {
    return PensionProfile(
      mode: mode ?? this.mode,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      pensionDate: pensionDate ?? this.pensionDate,
      customPensionDate: customPensionDate ?? this.customPensionDate,
      notificationHour: notificationHour ?? this.notificationHour,
      notificationMinute: notificationMinute ?? this.notificationMinute,
    );
  }

  static String _dateString(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
