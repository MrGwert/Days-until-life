import 'package:flutter/material.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  static const _version = '0.1.0+1';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('О приложении')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.wb_sunny_outlined, size: 56, color: colors.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Дни до пенсии',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Версия $_version', style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 20),
                  Text(
                    'Добро пожаловать в «Дни до пенсии»!',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Это небольшое приложение создано с душой, чтобы ожидание пенсии было приятнее, а жизнь на пенсии — интереснее и веселее. '
                    'Считайте дни, сохраняйте любимые шутки, выбирайте оформление по настроению и не забывайте радоваться каждому дню. '
                    'Ведь жизнь не заканчивается выходом на пенсию — она продолжается!',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Спасибо, что выбрали наше приложение! Нам важно, чтобы «Дни до пенсии» приносили вам радость и хорошее настроение. '
                    'Будем благодарны за ваши предложения, идеи и замечания. Именно благодаря вашим отзывам приложение сможет становиться лучше!',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _AboutSection(
            icon: Icons.lightbulb_outline,
            title: 'Как появилась идея',
            child: const Text(
              'Приложение появилось из простой идеи — сделать ожидание пенсии немного веселее, '
              'а каждый день наполнить хорошим настроением. И напоминать, что жизнь продолжается '
              'и после выхода на пенсию.',
            ),
          ),
          _AboutSection(
            icon: Icons.apps_outlined,
            title: 'Что умеет приложение',
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FeatureLine('Считать дни до пенсии или дни на пенсии.'),
                _FeatureLine('Показывать анекдоты и переключать их.'),
                _FeatureLine('Сохранять понравившиеся анекдоты и историю.'),
                _FeatureLine('Хранить пенсионный профиль и время напоминания.'),
                _FeatureLine('Отправлять ежедневные напоминания, если они разрешены.'),
                _FeatureLine('Предлагать несколько тем оформления и свой фон.'),
              ],
            ),
          ),
          _AboutSection(
            icon: Icons.touch_app_outlined,
            title: 'С чего начать',
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FeatureLine('Заполните пенсионный профиль — укажите необходимые даты и параметры.'),
                _FeatureLine('Откройте настройки, чтобы изменить тему или выбрать фотографию для фона.'),
                _FeatureLine('Нажмите на сердечко у анекдота, чтобы сохранить его в понравившиеся.'),
                _FeatureLine('Время ежедневного напоминания можно изменить в пенсионном профиле.'),
              ],
            ),
          ),
          _AboutSection(
            icon: Icons.lock_outline,
            title: 'Конфиденциальность',
            child: const Text(
              'Данные пенсионного профиля, настройки, история и список понравившихся анекдотов '
              'сохраняются в памяти вашего устройства. Выбранная фотография для фона также '
              'сохраняется на устройстве. Приложение использует системную службу Android для '
              'показа напоминаний. В текущей версии не предусмотрены регистрация, учётная запись '
              'или отправка этих данных на сервер.',
            ),
          ),
          _AboutSection(
            icon: Icons.menu_book_outlined,
            title: 'Благодарности',
            child: const Text(
              'Библиотека анекдотов основана на материалах проекта CleanComedy '
              '(github.com/gorovuha/CleanComedy). Материалы распространяются по лицензии '
              'Creative Commons Attribution 4.0 International (CC BY 4.0). '
              'Благодарим авторов и участников проекта за их работу.',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Пусть каждый день приносит что-нибудь хорошее!',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [child],
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2, right: 8),
            child: Icon(Icons.check_circle_outline, size: 18),
          ),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
