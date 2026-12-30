# Источник библиотеки анекдотов

Для подготовки русскоязычной библиотеки используется датасет CleanComedy.

Источник:
- Репозиторий: https://github.com/gorovuha/CleanComedy
- Русская выборка: https://github.com/gorovuha/CleanComedy/blob/main/russian/clean_comedy_ru.csv
- Русская выборка с человеческими оценками: https://github.com/gorovuha/CleanComedy/blob/main/russian/clean_comedy_gold_ru.csv
- Исследование: https://arxiv.org/abs/2412.09203

Авторы CleanComedy: Dmitry Vikhorev, Daria Galimzianova, Svetlana Gorovaia, Elizaveta Zhemchuzhina, Ivan P. Yamshchikov.

Лицензия исходного датасета: Creative Commons Attribution 4.0 International (CC BY 4.0).
Лицензия: https://creativecommons.org/licenses/by/4.0/

При распространении производной подборки необходимо сохранять указание авторов, источник и лицензию. Наличие фильтра токсичности в исходном датасете не означает, что каждый текст автоматически подходит для приложения: анекдоты дополнительно проверяются на соответствие редакционным правилам проекта.

Правила отбора для приложения:
- доброжелательный, интеллигентный юмор;
- без шуток про возраст и пенсию;
- без унижения людей, дискриминации, политики и грубости;
- без повторов;
- категории и тексты проверяются отдельно перед включением в релизную библиотеку.
