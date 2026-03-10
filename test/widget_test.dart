import 'package:flutter_test/flutter_test.dart';

import 'package:college_clubhub/main.dart';

void main() {
  testWidgets('login screen opens register screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ClubHubApp());

    expect(find.text('Your Campus Connection'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
  });
}
