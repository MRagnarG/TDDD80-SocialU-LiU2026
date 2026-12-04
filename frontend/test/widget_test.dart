import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:socialu/main.dart';

void main() {
  testWidgets('shows the login screen', (WidgetTester tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Välkommen till SocialU'), findsOneWidget);
    expect(find.text('Användarnamn'), findsOneWidget);
    expect(find.text('Lösenord'), findsOneWidget);
    expect(find.text('Logga in'), findsOneWidget);
  });
}
