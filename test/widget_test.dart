import 'package:flutter_test/flutter_test.dart';
import 'package:days_until_life/main.dart';

void main() {
  testWidgets('shows the initial welcome screen', (tester) async {
    await tester.pumpWidget(const DaysUntilLifeApp());

    expect(find.text('Пенсия ближе!'), findsOneWidget);
    expect(find.text('Впереди — время для себя'), findsOneWidget);
  });
}
