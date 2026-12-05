
import 'package:flutter_test/flutter_test.dart';
import 'package:bookclub/main.dart';

void main() {
  testWidgets('BookClub app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const BookClubApp());

    expect(find.text('BookClub'), findsOneWidget);
  });
}
