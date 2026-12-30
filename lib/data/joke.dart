/// Анекдот из встроенной офлайн-библиотеки.
class Joke {
  const Joke({
    required this.id,
    required this.text,
    required this.category,
  });

  final String id;
  final String text;
  final String category;

  Map<String, Object?> toMap() => {
        'id': id,
        'text': text,
        'category': category,
      };

  factory Joke.fromMap(Map<String, Object?> map) => Joke(
        id: map['id'] as String,
        text: map['text'] as String,
        category: map['category'] as String? ?? '',
      );
}
