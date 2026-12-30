import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  ThemeData get _themeData {
    final brightness = _theme == AppTheme.dark
        ? Brightness.dark
        : Brightness.light;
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
      title: 'Пенсия ближе!',
      debugShowCheckedModeBanner: false,
      theme: _themeData,
      home: HomeScreen(
        theme: _theme,
        animations: _animations,
        onOpenSettings: _showSettings,
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24, 8, 24, 24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.theme,
    required this.animations,
    required this.onOpenSettings,
    super.key,
  });

  final AppTheme theme;
  final bool animations;
  final VoidCallback onOpenSettings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
    final numberColor = _isMatrix ? const Color(0xFF00E65C) : colors.primary;

    return Scaffold(
      drawer: _buildDrawer(context),
      appBar: AppBar(
        title: const Text('Пенсия ближе!'),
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
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 42),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 8),
                      Text(
                        'Дней до пенсии',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '900',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontSize: 88,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                              color: numberColor,
                              decoration: TextDecoration.underline,
                              decorationThickness: 3,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Каждый день приближает к новому этапу жизни',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 26),
                      _buildJokeCard(context),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Предварительный макет: дата и счётчик пока демонстрационные',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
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
              child: Column(
                children: [
                  Text(
                    _jokes[_jokeIndex],
                    textAlign: TextAlign.center,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.touch_app,
                          size: 18, color: colors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Нажмите — открыть · Удерживайте — копировать',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.primary,
                            ),
                      ),
                    ],
                  ),
                ],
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
          SnackBar(content: Text('Раздел «${names[index]}» будет добавлен следующим этапом')),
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
