import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/pension_calculator.dart';
import 'data/pension_profile.dart';
import 'data/pension_profile_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DaysUntilLifeApp());
}

enum AppTheme { light, dark, book, matrix }

extension AppThemeLabel on AppTheme {
  String get label => switch (this) {
        AppTheme.light => 'Светлая',
        AppTheme.dark => 'Тёмная',
        AppTheme.book => 'Книжная',
        AppTheme.matrix => 'Матрица',
      };
}

class DaysUntilLifeApp extends StatefulWidget {
  const DaysUntilLifeApp({super.key});

  @override
  State<DaysUntilLifeApp> createState() => _DaysUntilLifeAppState();
}

class _DaysUntilLifeAppState extends State<DaysUntilLifeApp> {
  AppTheme _theme = AppTheme.book;
  double _fontScale = 1;
  bool _animations = true;

  final PensionProfileStorage _profileStorage = PensionProfileStorage();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  PensionProfile? _profile;
  bool _profileLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _profileStorage.load();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _profileLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _profileLoaded = true);
    }
  }

  Future<void> _saveProfile(PensionProfile profile) async {
    await _profileStorage.save(profile);
    if (!mounted) return;
    setState(() => _profile = profile);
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
    final brightness =
        _theme == AppTheme.dark ? Brightness.dark : Brightness.light;
    final seed = switch (_theme) {
      AppTheme.light => const Color(0xFF477A62),
      AppTheme.dark => const Color(0xFF8CBFA5),
      AppTheme.book => const Color(0xFF795C35),
      AppTheme.matrix => const Color(0xFF00D65A),
    };
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: switch (_theme) {
        AppTheme.book => const Color(0xFFF5F0E3),
        AppTheme.matrix => const Color(0xFF050B07),
        _ => null,
      },
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: switch (_theme) {
        AppTheme.book => const Color(0xFFF5F0E3),
        AppTheme.matrix => const Color(0xFF050B07),
        _ => null,
      },
      textTheme: Typography.material2021().black.apply(
            fontSizeFactor: _fontScale,
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          ),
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
      home: !_profileLoaded
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _profile == null
              ? PensionProfileScreen(onSave: _saveProfile)
              : HomeScreen(
                  profile: _profile!,
                  theme: _theme,
                  onOpenSettings: _showSettings,
                  onEditProfile: _openProfileEditor,
                ),
    );
  }

  void _showSettings() {
    final navigatorContext = _navigatorKey.currentState?.overlay?.context;
    if (navigatorContext == null) return;
    showModalBottomSheet<void>(
      context: navigatorContext,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: const Text('Пенсионный профиль'),
                subtitle: const Text('Дата рождения, режим и дата пенсии'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openProfileEditor();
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
                    onSelected: (_) {
                      setState(() => _theme = item);
                      setSheetState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text('Размер текста',
                  style: Theme.of(context).textTheme.titleMedium),
              Slider(
                value: _fontScale,
                min: 0.9,
                max: 1.4,
                divisions: 5,
                label: '${(_fontScale * 100).round()}%',
                onChanged: (value) {
                  setState(() => _fontScale = value);
                  setSheetState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Лёгкая анимация'),
                value: _animations,
                onChanged: (value) {
                  setState(() => _animations = value);
                  setSheetState(() {});
                },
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
  late PensionMode _mode;
  DateTime? _birthDate;
  PensionGender? _gender;
  DateTime? _pensionDate;
  bool _customPensionDate = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = widget.initialProfile;
    _mode = profile?.mode ?? PensionMode.waiting;
    _birthDate = profile?.birthDate;
    _gender = profile?.gender;
    _pensionDate = profile?.pensionDate;
    _customPensionDate = profile?.customPensionDate ?? false;
    if (_mode == PensionMode.retired && _pensionDate == null) {
      _pensionDate = DateTime.now();
    }
  }

  DateTime? get _calculatedDate {
    if (_birthDate == null || _gender == null) return null;
    return PensionCalculator.generalRetirementDate(_birthDate!, _gender!);
  }

  DateTime? get _displayedPensionDate {
    if (_mode == PensionMode.waiting && !_customPensionDate) {
      return _calculatedDate;
    }
    return _pensionDate;
  }

  void _selectMode(PensionMode mode) {
    setState(() {
      _mode = mode;
      _error = null;
      if (mode == PensionMode.waiting) {
        _customPensionDate = false;
        _pensionDate = _calculatedDate;
      } else {
        if (widget.initialProfile?.mode == PensionMode.retired) {
          _pensionDate = widget.initialProfile!.pensionDate;
        } else {
          _pensionDate = DateTime.now();
        }
      }
    });
  }

  Future<void> _pickBirthDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(today.year - 60, today.month, today.day),
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: 'Дата рождения',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );
    if (selected == null) return;
    setState(() {
      _birthDate = selected;
      if (_mode == PensionMode.waiting && !_customPensionDate) {
        _pensionDate = _calculatedDate;
      }
      _error = null;
    });
  }

  Future<void> _pickPensionDate() async {
    final today = DateTime.now();
    final firstDate = DateTime(1900);
    final lastDate =
        _mode == PensionMode.retired ? today : DateTime(2100, 12, 31);
    var initialDate = _displayedPensionDate ?? today;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: _mode == PensionMode.retired
          ? 'Фактическая дата выхода на пенсию'
          : 'Ожидаемая дата выхода на пенсию',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );
    if (selected == null) return;
    setState(() {
      _pensionDate = selected;
      _customPensionDate = _mode == PensionMode.waiting;
      _error = null;
    });
  }

  void _resetToCalculatedDate() {
    setState(() {
      _customPensionDate = false;
      _pensionDate = _calculatedDate;
      _error = null;
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Сначала укажите дату рождения и пол';
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.year}';
  }

  Future<void> _save() async {
    final birthDate = _birthDate;
    final gender = _gender;
    final pensionDate = _displayedPensionDate;

    if (birthDate == null || gender == null || pensionDate == null) {
      setState(() => _error = 'Укажите дату рождения и выберите пол.');
      return;
    }

    final today = DateTime.now();
    if (_mode == PensionMode.retired && pensionDate.isAfter(today)) {
      setState(() => _error = 'Дата выхода на пенсию не может быть в будущем.');
      return;
    }
    if (pensionDate.isBefore(birthDate)) {
      setState(() => _error = 'Дата пенсии не может быть раньше даты рождения.');
      return;
    }

    final profile = PensionProfile(
      mode: _mode,
      birthDate: birthDate,
      gender: gender,
      pensionDate: pensionDate,
      customPensionDate: _mode == PensionMode.waiting && _customPensionDate,
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(profile);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Не удалось сохранить данные. Попробуйте ещё раз.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialProfile != null;
    final calculatedDate = _calculatedDate;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Пенсионный профиль' : 'Настроим счётчик'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing
                    ? 'Здесь можно изменить данные для счётчика.'
                    : 'Пара простых вопросов — и вместо демонстрационного числа появится ваш счётчик.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              Text(
                'Какой у вас сейчас этап?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              RadioListTile<PensionMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Я ещё жду пенсию'),
                value: PensionMode.waiting,
                groupValue: _mode,
                onChanged: (value) {
                  if (value != null) _selectMode(value);
                },
              ),
              RadioListTile<PensionMode>(
                contentPadding: EdgeInsets.zero,
                title: const Text('Я уже на пенсии'),
                value: PensionMode.retired,
                groupValue: _mode,
                onChanged: (value) {
                  if (value != null) _selectMode(value);
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Дата рождения',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickBirthDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(_formatDate(_birthDate)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Пол для предварительного расчёта пенсионного возраста',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('Мужчина'),
                    selected: _gender == PensionGender.male,
                    onSelected: (_) {
                      setState(() {
                        _gender = PensionGender.male;
                        if (_mode == PensionMode.waiting && !_customPensionDate) {
                          _pensionDate = _calculatedDate;
                        }
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Женщина'),
                    selected: _gender == PensionGender.female,
                    onSelected: (_) {
                      setState(() {
                        _gender = PensionGender.female;
                        if (_mode == PensionMode.waiting && !_customPensionDate) {
                          _pensionDate = _calculatedDate;
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                _mode == PensionMode.retired
                    ? 'Фактическая дата выхода на пенсию'
                    : 'Предварительная дата выхода на пенсию',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _birthDate == null || _gender == null
                    ? null
                    : _pickPensionDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(_formatDate(_displayedPensionDate)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              if (_mode == PensionMode.waiting &&
                  calculatedDate != null &&
                  !_customPensionDate) ...[
                const SizedBox(height: 6),
                Text(
                  'Дата рассчитана по общему возрастному графику. Нажмите на дату, чтобы изменить её.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (_mode == PensionMode.waiting &&
                  _customPensionDate &&
                  calculatedDate != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _resetToCalculatedDate,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Вернуть расчётную дату'),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Расчёт справочный и учитывает только общий возраст выхода на страховую пенсию. Для назначения также нужны не менее 15 лет страхового стажа и 30 пенсионных коэффициентов (ИПК). Досрочные и льготные основания не учитываются. Точную дату и право на пенсию следует проверить в Социальном фонде России.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEditing ? 'Сохранить изменения' : 'Сохранить профиль'),
              ),
            ],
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
    required this.onEditProfile,
    super.key,
  });

  final PensionProfile profile;
  final AppTheme theme;
  final VoidCallback onOpenSettings;
  final VoidCallback onEditProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  Timer? _dayRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dayRefreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted) setState(() {});
      },
    );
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

  static const _jokes = [
    '— Доктор, мне кажется, что я слишком много разговариваю сам с собой.\n— И давно это у вас?\n— Простите, я сначала договорю.',
    'На даче главное — не урожай. Главное, чтобы соседи видели, как ты устал.',
    '— Дорогой, ты помнишь, какой сегодня день?\n— Конечно! Сегодня отличный день, чтобы сказать, что ты всегда права.',
    'Пенсия — это когда будильник звонит, а ты ему говоришь: «Сам вставай, я уже отработал».',
  ];

  int _jokeIndex = 0;
  final Set<int> _liked = {};
  final Set<int> _saved = {};

  bool get _isMatrix => widget.theme == AppTheme.matrix;

  void _nextJoke() {
    setState(() => _jokeIndex = (_jokeIndex + 1) % _jokes.length);
  }

  void _copyJoke() {
    Clipboard.setData(ClipboardData(text: _jokes[_jokeIndex]));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Анекдот скопирован')),
    );
  }

  void _showFullJoke() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Анекдот'),
        content: SelectableText(_jokes[_jokeIndex]),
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
                Center(
                  child: Transform.translate(
                    offset: const Offset(0, -115),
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
                  bottom: 0,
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
    final isLiked = _liked.contains(_jokeIndex);
    final isSaved = _saved.contains(_jokeIndex);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              tooltip: isLiked ? 'Убрать отметку «Нравится»' : 'Нравится',
              onPressed: () => setState(() {
                isLiked ? _liked.remove(_jokeIndex) : _liked.add(_jokeIndex);
              }),
              icon: Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                color: isLiked ? Colors.red : null,
                size: 28,
              ),
            ),
            IconButton(
              tooltip: isSaved ? 'Убрать из сохранённых' : 'Сохранить',
              onPressed: () => setState(() {
                isSaved ? _saved.remove(_jokeIndex) : _saved.add(_jokeIndex);
              }),
              icon: Icon(
                isSaved ? Icons.bookmark : Icons.bookmark_border,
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
                _jokes[_jokeIndex],
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      height: 1.45,
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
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
        final names = [
          'Понравившиеся',
          'Сохранённые',
          'История анекдотов',
          'Все анекдоты',
          'Мои достижения',
          'Поделиться приложением',
          'О приложении',
        ];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Раздел «${names[index]}» будет добавлен следующим этапом',
            ),
          ),
        );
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
          icon: Icon(Icons.bookmark_border),
          label: Text('Сохранённые'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.history),
          label: Text('История анекдотов'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.library_books_outlined),
          label: Text('Все анекдоты'),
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
