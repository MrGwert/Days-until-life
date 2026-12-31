import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/pension_calculator.dart';
import 'data/pension_profile.dart';
import 'data/pension_profile_storage.dart';
import 'data/joke.dart';
import 'data/joke_repository.dart';
import 'services/notification_service.dart';
import 'screens/about_app_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DaysUntilLifeApp());
}

enum AppTheme { light, dark, book, matrix, beach }

extension AppThemeLabel on AppTheme {
  String get label => switch (this) {
        AppTheme.light => 'Светлая',
        AppTheme.dark => 'Тёмная',
        AppTheme.book => 'Книжная',
        AppTheme.matrix => 'Матрица',
        AppTheme.beach => 'Морской берег',
      };
}

class DaysUntilLifeApp extends StatefulWidget {
  const DaysUntilLifeApp({super.key});

  @override
  State<DaysUntilLifeApp> createState() => _DaysUntilLifeAppState();
}

class _DaysUntilLifeAppState extends State<DaysUntilLifeApp> {
  AppTheme _theme = AppTheme.light;
  String? _backgroundImagePath;
  final ImagePicker _imagePicker = ImagePicker();

  final PensionProfileStorage _profileStorage = PensionProfileStorage();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  PensionProfile? _profile;
  bool _profileLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  static const _themePreferenceKey = 'app_theme_v1';
  static const _backgroundImagePreferenceKey = 'app_background_image_v1';

  Future<void> _loadProfile() async {
    try {
      final preferences = SharedPreferencesAsync();
      final savedTheme = await preferences.getString(_themePreferenceKey);
      final savedBackground =
          await preferences.getString(_backgroundImagePreferenceKey);
      final profile = await _profileStorage.load();
      if (!mounted) return;
      setState(() {
        _theme = AppTheme.values.firstWhere(
          (item) => item.name == savedTheme,
          orElse: () => AppTheme.light,
        );
        _backgroundImagePath = savedBackground;
        _profile = profile;
        _profileLoaded = true;
      });
      if (profile != null) {
        try {
          await NotificationService.instance.initialize();
          if (await NotificationService.instance.areNotificationsEnabled()) {
            await NotificationService.instance.scheduleDailyReminder(profile);
          }
        } catch (_) {
          // Ошибка уведомлений не должна мешать запуску приложения.
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _profileLoaded = true);
    }
  }

  Future<void> _saveAppSettings() async {
    final preferences = SharedPreferencesAsync();
    await preferences.setString(_themePreferenceKey, _theme.name);
    if (_backgroundImagePath == null) {
      await preferences.remove(_backgroundImagePreferenceKey);
    } else {
      await preferences.setString(
        _backgroundImagePreferenceKey,
        _backgroundImagePath!,
      );
    }
  }

  Future<void> _saveProfile(PensionProfile profile) async {
    await _profileStorage.save(profile);
    try {
      await NotificationService.instance.initialize();
      var notificationsEnabled =
          await NotificationService.instance.areNotificationsEnabled();
      if (!notificationsEnabled) {
        notificationsEnabled =
            await NotificationService.instance.requestPermission();
      }
      if (notificationsEnabled) {
        await NotificationService.instance.scheduleDailyReminder(profile);
      } else {
        await NotificationService.instance.cancelDailyReminder();
      }
    } catch (_) {
      // Сохранение профиля остаётся успешным, даже если уведомления недоступны.
    }
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  void _openProfileOverview() {
    final navigator = _navigatorKey.currentState;
    final profile = _profile;
    if (navigator == null || profile == null) return;
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => PensionProfileOverviewScreen(
          profile: profile,
          onSave: _saveProfile,
        ),
      ),
    );
  }

  void _openProfileEditor() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => PensionProfileScreen(
          initialProfile: _profile,
          onSave: (profile) async {
            await _saveProfile(profile);
            if (mounted) navigator.pop();
          },
        ),
      ),
    );
  }

  ThemeData get _themeData {
    final brightness = (_theme == AppTheme.dark || _theme == AppTheme.matrix)
        ? Brightness.dark
        : Brightness.light;
    final seed = switch (_theme) {
      AppTheme.light => const Color(0xFF477A62),
      AppTheme.dark => const Color(0xFF8CBFA5),
      AppTheme.book => const Color(0xFF795C35),
      AppTheme.matrix => const Color(0xFF00D65A),
      AppTheme.beach => const Color(0xFF795C35),
    };
    final baseScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: switch (_theme) {
        AppTheme.book => const Color(0xFFF5F0E3),
        AppTheme.matrix => const Color(0xFF050B07),
        AppTheme.beach => const Color(0xFFF5F0E3),
        _ => null,
      },
    );
    const matrixText = Color(0xFFB7FF6A);
    final scheme = _theme == AppTheme.matrix
        ? baseScheme.copyWith(
            primary: matrixText,
            secondary: matrixText,
            onSurface: matrixText,
            onSurfaceVariant: matrixText,
            onPrimary: const Color(0xFF050B07),
          )
        : baseScheme;
    final appTextTheme = Typography.material2021().black.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _InstantPageTransitionsBuilder(),
        },
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: switch (_theme) {
        AppTheme.book => const Color(0xFFF5F0E3),
        AppTheme.matrix => const Color(0xFF050B07),
        AppTheme.beach => const Color(0xFFF5F0E3),
        _ => null,
      },
      textTheme: appTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        centerTitle: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Дней до пенсии',
      debugShowCheckedModeBanner: false,
      theme: _themeData,
      themeAnimationDuration: Duration.zero,
            home: !_profileLoaded
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _profile == null
              ? PensionProfileScreen(onSave: _saveProfile)
              : HomeScreen(
                  profile: _profile!,
                  theme: _theme,
                  backgroundImagePath: _backgroundImagePath,
                  onOpenSettings: _showSettings,
                ),
    );
  }

  Future<void> _pickBackgroundImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (picked == null) return;
      final directory = await getApplicationDocumentsDirectory();
      final extension = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';
      // Для каждого выбора создаём новый путь: Image.file не сможет
      // повторно использовать изображение предыдущей фотографии из кэша.
      final fileName =
          'custom_background_${DateTime.now().microsecondsSinceEpoch}.$extension';
      final destination = File('${directory.path}/$fileName');
      final savedFile = await File(picked.path).copy(destination.path);

      final previousPath = _backgroundImagePath;
      if (!mounted) return;
      setState(() => _backgroundImagePath = savedFile.path);
      await _saveAppSettings();

      // Старый файл удаляем только после переключения на новую фотографию.
      if (previousPath != null && previousPath != savedFile.path) {
        try {
          await File(previousPath).delete();
        } catch (_) {
          // Не мешаем отображению новой фотографии из-за очистки старого файла.
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(_navigatorKey.currentState!.overlay!.context)
          .showSnackBar(
        const SnackBar(content: Text('Не удалось установить изображение.')),
      );
    }
  }

  Future<void> _resetBackgroundImage() async {
    final oldPath = _backgroundImagePath;
    setState(() => _backgroundImagePath = null);
    await _saveAppSettings();
    if (oldPath != null) {
      try { await File(oldPath).delete(); } catch (_) {}
    }
  }

  void _showSettings() {
    final navigatorContext = _navigatorKey.currentState?.overlay?.context;
    if (navigatorContext == null) return;
    showModalBottomSheet<void>(
      context: navigatorContext,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _theme == AppTheme.beach
          ? const Color(0xFFF5F0E3)
          : null,
      sheetAnimationStyle: AnimationStyle.noAnimation,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(            mainAxisSize: MainAxisSize.min,            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: const Text('Пенсионный профиль'),
                subtitle: const Text('Дата рождения, режим и дата пенсии'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openProfileOverview();
                },
              ),
              const Divider(),
              Text('Настройки отображения',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Text('Тема', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppTheme.values.map((item) {
                  return ChoiceChip(
                    label: Text(item.label),
                    selected: _theme == item,
                    onSelected: (_) async {
                      setState(() => _theme = item);
                      setSheetState(() {});
                      await _saveAppSettings();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Фоновое изображение'),
                subtitle: Text(_backgroundImagePath == null
                    ? 'Стандартный пляжный фон'
                    : 'Выбрано своё изображение'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await _pickBackgroundImage();
                  setSheetState(() {});
                },
              ),
              if (_backgroundImagePath != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      await _resetBackgroundImage();
                      setSheetState(() {});
                    },
                    icon: const Icon(Icons.restore),
                    label: const Text('Вернуть стандартный фон'),
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Готово'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PensionProfileOverviewScreen extends StatefulWidget {
  const PensionProfileOverviewScreen({
    required this.profile,
    required this.onSave,
    super.key,
  });

  final PensionProfile profile;
  final Future<void> Function(PensionProfile profile) onSave;

  @override
  State<PensionProfileOverviewScreen> createState() =>
      _PensionProfileOverviewScreenState();
}

class _PensionProfileOverviewScreenState
    extends State<PensionProfileOverviewScreen> {
  late PensionProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';

  String _time(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  Future<void> _save(PensionProfile updated) async {
    await widget.onSave(updated);
    if (mounted) setState(() => _profile = updated);
  }

  Future<void> _editMode() async {
    final selected = await showDialog<PensionMode>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('На каком вы этапе?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<PensionMode>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Я ещё жду пенсию'),
              value: PensionMode.waiting,
              groupValue: _profile.mode,
              onChanged: (value) => Navigator.pop(dialogContext, value),
            ),
            RadioListTile<PensionMode>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Я уже на пенсии'),
              value: PensionMode.retired,
              groupValue: _profile.mode,
              onChanged: (value) => Navigator.pop(dialogContext, value),
            ),
          ],
        ),
      ),
    );
    if (selected == null || selected == _profile.mode) return;
    if (selected == PensionMode.retired &&
        _profile.pensionDate.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сначала укажите фактическую дату выхода на пенсию.'),
        ),
      );
      return;
    }
    await _save(_profile.copyWith(mode: selected));
  }

  Future<void> _editBirthDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _profile.birthDate,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: 'Дата рождения',
      cancelText: 'Отмена',
      confirmText: 'Сохранить',
    );
    if (selected == null) return;
    final calculated = PensionCalculator.generalRetirementDate(
      selected,
      _profile.gender,
    );
    final newPensionDate = _profile.customPensionDate
        ? _profile.pensionDate
        : calculated;
    if (newPensionDate.isBefore(selected)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Дата пенсии не может быть раньше рождения.')),
      );
      return;
    }
    await _save(_profile.copyWith(
      birthDate: selected,
      pensionDate: newPensionDate,
    ));
  }

  Future<void> _editGender() async {
    final selected = await showDialog<PensionGender>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Пол'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<PensionGender>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Мужчина'),
              value: PensionGender.male,
              groupValue: _profile.gender,
              onChanged: (value) => Navigator.pop(dialogContext, value),
            ),
            RadioListTile<PensionGender>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Женщина'),
              value: PensionGender.female,
              groupValue: _profile.gender,
              onChanged: (value) => Navigator.pop(dialogContext, value),
            ),
          ],
        ),
      ),
    );
    if (selected == null || selected == _profile.gender) return;
    final calculated = PensionCalculator.generalRetirementDate(
      _profile.birthDate,
      selected,
    );
    final newPensionDate = _profile.customPensionDate
        ? _profile.pensionDate
        : calculated;
    await _save(_profile.copyWith(
      gender: selected,
      pensionDate: newPensionDate,
    ));
  }

  Future<void> _editPensionDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _profile.pensionDate.isAfter(DateTime(2100, 12, 31))
          ? DateTime(2100, 12, 31)
          : _profile.pensionDate,
      firstDate: _profile.birthDate,
      lastDate: _profile.mode == PensionMode.retired
          ? today
          : DateTime(2100, 12, 31),
      helpText: _profile.mode == PensionMode.retired
          ? 'Фактическая дата выхода на пенсию'
          : 'Предварительная дата пенсии',
      cancelText: 'Отмена',
      confirmText: 'Сохранить',
    );
    if (selected == null) return;
    final calculated = PensionCalculator.generalRetirementDate(
      _profile.birthDate,
      _profile.gender,
    );
    await _save(_profile.copyWith(
      pensionDate: selected,
      customPensionDate: _profile.mode == PensionMode.waiting &&
          (selected.year != calculated.year ||
              selected.month != calculated.month ||
              selected.day != calculated.day),
    ));
  }

  Future<void> _editNotificationTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _profile.notificationHour,
        minute: _profile.notificationMinute,
      ),
      helpText: 'Время ежедневного напоминания',
      cancelText: 'Отмена',
      confirmText: 'Сохранить',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (selected == null) return;
    await _save(_profile.copyWith(
      notificationHour: selected.hour,
      notificationMinute: selected.minute,
    ));
  }

  Widget _detail({
    required String title,
    required String value,
    required VoidCallback onEdit,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: Text(
        value,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      trailing: IconButton(
        tooltip: 'Изменить: $title',
        onPressed: onEdit,
        icon: const Icon(Icons.edit_outlined),
      ),
      onTap: onEdit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWaiting = _profile.mode == PensionMode.waiting;
    return Scaffold(      appBar: AppBar(title: const Text('Мой профиль')),      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    _detail(
                      title: 'Этап',
                      value: isWaiting
                          ? 'Ожидаю выхода на пенсию'
                          : 'Уже на пенсии',
                      onEdit: _editMode,
                    ),
                    const Divider(height: 1),
                    _detail(
                      title: 'Дата рождения',
                      value: _date(_profile.birthDate),
                      onEdit: _editBirthDate,
                    ),
                    const Divider(height: 1),
                    _detail(
                      title: 'Пол',
                      value: _profile.gender == PensionGender.male
                          ? 'Мужчина'
                          : 'Женщина',
                      onEdit: _editGender,
                    ),
                    const Divider(height: 1),
                    _detail(
                      title: isWaiting
                          ? 'Предварительная дата пенсии'
                          : 'Фактическая дата выхода',
                      value: _date(_profile.pensionDate),
                      onEdit: _editPensionDate,
                    ),
                    const Divider(height: 1),
                    _detail(
                      title: 'Ежедневное уведомление',
                      value: _time(TimeOfDay(
                        hour: _profile.notificationHour,
                        minute: _profile.notificationMinute,
                      )),
                      onEdit: _editNotificationTime,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Нажмите на карандаш рядом с нужным пунктом, чтобы изменить только его. Остальные данные останутся прежними.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Предварительная дата выхода на пенсию носит справочный характер.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class PensionProfileScreen extends StatefulWidget {
  const PensionProfileScreen({
    required this.onSave,
    this.initialProfile,
    super.key,
  });

  final PensionProfile? initialProfile;
  final Future<void> Function(PensionProfile profile) onSave;

  @override
  State<PensionProfileScreen> createState() => _PensionProfileScreenState();
}

class _PensionProfileScreenState extends State<PensionProfileScreen> {
  PensionMode _mode = PensionMode.waiting;
  DateTime? _birthDate;
  PensionGender? _gender;
  DateTime? _pensionDate;
  bool _customPensionDate = false;
  TimeOfDay _notificationTime = const TimeOfDay(hour: 9, minute: 0);
  bool _working = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    final profile = widget.initialProfile;
    if (profile != null) {
      _mode = profile.mode;
      _birthDate = profile.birthDate;
      _gender = profile.gender;
      _pensionDate = profile.pensionDate;
      _customPensionDate = profile.customPensionDate;
      _notificationTime = TimeOfDay(
        hour: profile.notificationHour,
        minute: profile.notificationMinute,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runQuestionnaire();
    });
  }

  DateTime? get _calculatedDate {
    if (_birthDate == null || _gender == null) return null;
    return PensionCalculator.generalRetirementDate(_birthDate!, _gender!);
  }

  DateTime? get _effectivePensionDate =>
      _mode == PensionMode.waiting && !_customPensionDate
          ? _calculatedDate
          : _pensionDate;

  String _dateLabel(DateTime? date) {
    if (date == null) return 'Не выбрана';
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Future<T?> _question<T>({
    required String title,
    required String description,
    required Widget content,
    required String confirmLabel,
    T? initialValue,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(description),
              const SizedBox(height: 16),
              content,
            ],
          ),
        ),
        actions: [
          if (widget.initialProfile != null)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Отмена'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, initialValue),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _runQuestionnaire() async {
    if (_working) return;
    setState(() {
      _working = true;
      _message = null;
    });

    try {
      final selectedMode = await showDialog<PensionMode>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Давайте познакомимся'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('На каком этапе вы сейчас?'),
              const SizedBox(height: 12),
              RadioListTile<PensionMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Я ещё жду пенсию'),
                value: PensionMode.waiting,
                groupValue: _mode,
                onChanged: (value) => Navigator.pop(dialogContext, value),
              ),
              RadioListTile<PensionMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Я уже на пенсии'),
                value: PensionMode.retired,
                groupValue: _mode,
                onChanged: (value) => Navigator.pop(dialogContext, value),
              ),
            ],
          ),
          actions: [
            if (widget.initialProfile != null)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Отмена'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, _mode),
              child: const Text('Далее'),
            ),
          ],
        ),
      );
      if (selectedMode == null) return;
      _mode = selectedMode;

      final today = DateTime.now();
      final birthDate = await showDatePicker(
        context: context,
        initialDate: _birthDate ?? DateTime(today.year - 60, today.month, today.day),
        firstDate: DateTime(1900),
        lastDate: today,
        helpText: 'Когда вы родились?',
        cancelText: 'Отмена',
        confirmText: 'Продолжить',
      );
      if (birthDate == null) return;
      _birthDate = birthDate;

      final selectedGender = await showDialog<PensionGender>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Выберите пол'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<PensionGender>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Мужчина'),
                value: PensionGender.male,
                groupValue: _gender,
                onChanged: (value) => Navigator.pop(dialogContext, value),
              ),
              RadioListTile<PensionGender>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Женщина'),
                value: PensionGender.female,
                groupValue: _gender,
                onChanged: (value) => Navigator.pop(dialogContext, value),
              ),
            ],
          ),
          actions: [
            if (widget.initialProfile != null)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Отмена'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, _gender),
              child: const Text('Далее'),
            ),
          ],
        ),
      );
      if (selectedGender == null) return;
      _gender = selectedGender;

      final calculated = _calculatedDate!;
      final previousDate = _pensionDate ?? calculated;
      final initialPensionDate = _mode == PensionMode.waiting && !_customPensionDate
          ? calculated
          : previousDate;
      final pensionDate = await showDatePicker(
        context: context,
        initialDate: initialPensionDate.isAfter(DateTime(2100, 12, 31))
            ? DateTime(2100, 12, 31)
            : initialPensionDate,
        firstDate: DateTime(1900),
        lastDate: _mode == PensionMode.retired ? today : DateTime(2100, 12, 31),
        helpText: _mode == PensionMode.retired
            ? 'Когда вы вышли на пенсию?'
            : 'Предварительная дата выхода на пенсию',
        cancelText: 'Отмена',
        confirmText: 'Продолжить',
      );
      if (pensionDate == null) return;
      _pensionDate = pensionDate;
      _customPensionDate = _mode == PensionMode.waiting &&
          (pensionDate.year != calculated.year ||
              pensionDate.month != calculated.month ||
              pensionDate.day != calculated.day);

      final notificationTime = await showTimePicker(
        context: context,
        initialTime: _notificationTime,        helpText: 'Во сколько присылать ежедневное напоминание?',
        cancelText: 'Отмена',        confirmText: 'Выбрать время',
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      );
      if (notificationTime == null) return;
      _notificationTime = notificationTime;

      if (_pensionDate!.isBefore(_birthDate!)) {
        if (mounted) {
          setState(() => _message = 'Дата пенсии не может быть раньше даты рождения. Повторите настройку.');
        }
        return;
      }

      if (!mounted) return;
      final shouldSave = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Проверьте ответы'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Этап: ${_mode == PensionMode.waiting ? 'Ожидаю пенсию' : 'Уже на пенсии'}'),
              const SizedBox(height: 8),
              Text('Дата рождения: ${_dateLabel(_birthDate)}'),
              Text('Пол: ${_gender == PensionGender.male ? 'Мужчина' : 'Женщина'}'),
              Text('Дата пенсии: ${_dateLabel(_effectivePensionDate)}'),
              Text('Ежедневное уведомление: ${_notificationTime.hour.toString().padLeft(2, '0')}:${_notificationTime.minute.toString().padLeft(2, '0')}'),
              const SizedBox(height: 12),
              const Text('Расчёт пенсионной даты предварительный. Право на пенсию зависит также от стажа и ИПК.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Изменить'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      );
      if (shouldSave != true) return;

      final profile = PensionProfile(
        mode: _mode,
        birthDate: _birthDate!,
        gender: _gender!,
        pensionDate: _effectivePensionDate!,
        customPensionDate: _mode == PensionMode.waiting && _customPensionDate,
        notificationHour: _notificationTime.hour,
        notificationMinute: _notificationTime.minute,
      );
      await widget.onSave(profile);
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Не удалось сохранить данные. Попробуйте ещё раз.');
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initialProfile != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Изменение профиля' : 'Настройка приложения')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.notifications_active_outlined,
                    size: 56, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  _message ?? (editing
                      ? 'Ответьте на несколько вопросов во всплывающих окнах, чтобы изменить профиль и время напоминания.'
                      : 'Ответьте на несколько простых вопросов во всплывающих окнах. Это займёт всего пару минут.'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _working ? null : _runQuestionnaire,
                  child: Text(_working ? 'Опрос открыт…' : (editing ? 'Изменить ответы' : 'Начать настройку')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.profile,
    required this.theme,
    required this.onOpenSettings,
    required this.backgroundImagePath,
    super.key,
  });

  final PensionProfile profile;
  final AppTheme theme;
  final VoidCallback onOpenSettings;
  final String? backgroundImagePath;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  Timer? _dayRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadJokeData();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayRefresh();
  }

  void _scheduleDayRefresh() {
    final now = DateTime.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _dayRefreshTimer = Timer(nextDay.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleDayRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayRefreshTimer?.cancel();
    super.dispose();
  }

  final JokeRepository _jokeRepository = JokeRepository();
  List<Joke> _jokes = [];
  bool _jokesLoading = true;
  String? _jokesError;

  int _jokeIndex = 0;
  final Set<int> _shownInCycle = {0};
  final Set<String> _liked = {};
  final List<String> _history = [];

  static const _likedKey = 'jokes_liked_v1';
  static const _historyKey = 'jokes_history_v1';
  static const _shownKey = 'jokes_shown_cycle_v1';
  static const _currentKey = 'jokes_current_index_v1';
  static const _initializedKey = 'jokes_initialized_v1';

  Future<void> _loadJokeData() async {
    try {
      final jokes = await _jokeRepository.loadAll();
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _jokes = jokes;
        _jokesLoading = false;
      _liked
        ..clear()
        ..addAll(prefs.getStringList(_likedKey) ?? const []);
      _history
        ..clear()
        ..addAll(prefs.getStringList(_historyKey) ?? const []);
      _jokeIndex = (prefs.getInt(_currentKey) ?? 0).clamp(0, _jokes.length - 1);
      _shownInCycle
        ..clear()
        ..addAll((prefs.getStringList(_shownKey) ?? const [])
            .map(int.tryParse).whereType<int>());
      if (_shownInCycle.isEmpty) _shownInCycle.add(_jokeIndex);
      if (!(prefs.getBool(_initializedKey) ?? false)) {
        _history.add(_jokes[_jokeIndex].text);
        prefs.setBool(_initializedKey, true);
      }
      });
      await _saveJokeData();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _jokesLoading = false;
        _jokesError = 'Не удалось загрузить библиотеку анекдотов: $error';
      });
    }
  }

  Future<void> _saveJokeData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_currentKey, _jokeIndex);
    await prefs.setBool(_initializedKey, true);
    await prefs.setStringList(_likedKey, _liked.toList());
    await prefs.setStringList(_historyKey, _history);
    await prefs.setStringList(
      _shownKey,
      _shownInCycle.map((value) => value.toString()).toList(),
    );
  }

  bool get _isMatrix => widget.theme == AppTheme.matrix;
  bool get _isBeach => widget.theme == AppTheme.beach;

  void _nextJoke() {
    setState(() {
      final remaining = List<int>.generate(_jokes.length, (i) => i)
          .where((i) => !_shownInCycle.contains(i))
          .toList();
      if (remaining.isEmpty) {
        _shownInCycle.clear();
        remaining.addAll(List<int>.generate(_jokes.length, (i) => i));
      }
      remaining.shuffle();
      _jokeIndex = remaining.first;
      _shownInCycle.add(_jokeIndex);
      _history.add(_jokes[_jokeIndex].text);
    });
    _saveJokeData();
  }

  void _toggleLike() {
    final joke = _jokes[_jokeIndex].text;
    setState(() {
      if (!_liked.add(joke)) _liked.remove(joke);
    });
    _saveJokeData();
  }

  void _openJokeList({required bool liked}) {
    final items = liked ? _liked.toList() : _history.toList();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(
          title: Text(liked ? 'Понравившиеся' : 'История'),
          actions: [
            if (!liked)
              IconButton(
                tooltip: 'Очистить историю',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Очистить историю?'),
                      content: const Text('Все записи истории будут удалены. Понравившиеся анекдоты останутся.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Отмена'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text('Очистить'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    setState(() => _history.clear());
                    await _saveJokeData();
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
        body: items.isEmpty
            ? Center(
                child: Text(liked
                    ? 'Пока нет понравившихся анекдотов'
                    : 'История пока пуста'),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) => Card(
                  child: ListTile(                    title: Text(items[index]),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Анекдот'),
                        content: SelectableText(items[index]),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Закрыть'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    ));
  }

  void _copyJoke() {
    Clipboard.setData(ClipboardData(text: _jokes[_jokeIndex].text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Анекдот скопирован')),
    );
  }

  void _showFullJoke() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Анекдот'),
        content: SelectableText(_jokes[_jokeIndex].text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
          FilledButton.tonal(
            onPressed: () {
              Navigator.pop(context);
              _copyJoke();
            },
            child: const Text('Скопировать'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final numberColor =
        _isMatrix ? const Color(0xFF00E65C) : colors.primary;
    final today = DateTime.now();
    final isRetired = widget.profile.mode == PensionMode.retired;
    final daysRaw = isRetired
        ? PensionCalculator.daysBetween(widget.profile.pensionDate, today)
        : PensionCalculator.daysBetween(today, widget.profile.pensionDate);
    final days = daysRaw < 0 ? 0 : daysRaw;
    final counterTitle = isRetired ? 'Дней на пенсии' : 'Дней до пенсии';
    final waitingDateHasPassed =
        !isRetired && daysRaw < 0;

    if (_jokesLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_jokesError != null || _jokes.isEmpty) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _jokesError ?? 'Библиотека анекдотов пуста.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      drawer: _buildDrawer(context),
      appBar: AppBar(
        title: const SizedBox.shrink(),
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Открыть меню',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            onPressed: widget.onOpenSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final jokeAreaHeight =
                (constraints.maxHeight * 0.44).clamp(0.0, 340.0).toDouble();
            return Stack(
              fit: StackFit.expand,
              children: [
                if (widget.backgroundImagePath != null &&
                    File(widget.backgroundImagePath!).existsSync())
                  Positioned.fill(
                    child: Image.file(
                      File(widget.backgroundImagePath!),
                      fit: BoxFit.cover,
                    ),
                  )
                else if (_isBeach)
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/beach_background.webp',
                      fit: BoxFit.cover,
                    ),
                  ),
                Center(
                  child: Transform.translate(
                    offset: const Offset(0, -80),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          counterTitle,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          days.toString(),
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.displayLarge?.copyWith(
                                    fontSize: 88,
                                    height: 1.12,
                                    fontWeight: FontWeight.w800,
                                    color: numberColor,
                                    decoration: TextDecoration.none,
                                  ),
                        ),
                        if (waitingDateHasPassed) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Расчётная дата уже наступила — проверьте профиль',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 10,
                  height: jokeAreaHeight,
                  child: LayoutBuilder(
                    builder: (context, jokeConstraints) => SingleChildScrollView(
                      reverse: false,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: jokeConstraints.maxHeight,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _buildJokeCard(context),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildJokeCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLiked = _liked.contains(_jokes[_jokeIndex].text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              tooltip: isLiked ? 'Убрать отметку «Нравится»' : 'Нравится',
              onPressed: _toggleLike,
              icon: Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                color: isLiked ? Colors.red : null,
                size: 28,
              ),
            ),
          ],
        ),
        Material(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _showFullJoke,
            onLongPress: _copyJoke,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Text(
                _jokes[_jokeIndex].text,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      height: 1.45,
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: _nextJoke,
          icon: const Icon(Icons.autorenew),
          label: const Text('Следующий анекдот'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            textStyle: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return NavigationDrawer(
      onDestinationSelected: (index) {
        Navigator.pop(context);
        if (index == 0) {
          _openJokeList(liked: true);
        } else if (index == 1) {
          _openJokeList(liked: false);
        } else if (index == 4) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AboutAppScreen(),
            ),
          );
        } else {
          final names = ['Мои достижения', 'Поделиться приложением'];
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Раздел «${names[index - 2]}» будет добавлен следующим этапом')),
          );
        }
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 16, 20),
          child: Text(
            'Ваше время —\nваши правила',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.favorite_border),
          label: Text('Понравившиеся'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.history),
          label: Text('История'),
        ),
        const Divider(indent: 28, endIndent: 28),
        const NavigationDrawerDestination(
          icon: Icon(Icons.emoji_events_outlined),
          label: Text('Мои достижения'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.share_outlined),
          label: Text('Поделиться приложением'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.info_outline),
          label: Text('О приложении'),
        ),
      ],
    );
  }
}


class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}