import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:network_chess/main.dart';
import 'package:network_chess/state/app_settings.dart';

void main() {
  testWidgets('First launch: splash → intro → profile → home',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MyApp(settings: AppSettings(prefs)));

    // Splash.
    expect(find.text('PLAY ACROSS THE COSMOS'), findsOneWidget);

    // Auto-advance (~2.3s) to the intro.
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Play the bot'), findsOneWidget);

    // Get started → profile popup.
    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Create your profile'), findsOneWidget);

    // Save is disabled until a name is entered.
    final saveButton = find.widgetWithText(FilledButton, 'Enter the arena');
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Nova');
    await tester.pump();
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

    // Enter the arena → home; onboarding is now persisted.
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Play with Bot'), findsOneWidget);
    expect(find.text('Nova'), findsOneWidget);
    expect(prefs.getBool('onboarded'), isTrue);
    expect(prefs.getString('profileName'), 'Nova');
  });

  testWidgets('Later launches skip intro: splash → home',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'profileName': 'Vega',
      'profileIcon': '☾',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MyApp(settings: AppSettings(prefs)));

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Welcome'), findsNothing);
    expect(find.text('Play with Bot'), findsOneWidget);
    expect(find.text('Vega'), findsOneWidget);
  });
}
