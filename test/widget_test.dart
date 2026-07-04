import 'package:flutter_test/flutter_test.dart';

import 'package:network_chess/main.dart';

void main() {
  testWidgets('Home page smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Network Chess'), findsOneWidget);
    expect(find.text('Play Computer'), findsOneWidget);
    expect(find.text('Host Game'), findsOneWidget);
  });
}
