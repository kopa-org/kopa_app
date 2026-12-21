import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/theme/app_theme.dart';

Widget _app(TargetPlatform platform) => MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      // A Cupertino page has no Material scaffold of its own, which is
      // where a snackbar used to get lost on iOS.
      home: CupertinoPageScaffold(
        child: Center(
          child: Builder(
            builder: (context) => CupertinoButton(
              onPressed: () => AppMessenger.of(context)
                  .show('Gemt', tone: AppMessageTone.success),
              child: const Text('save'),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('iOS shows a banner at the top that leaves by itself',
      (tester) async {
    await tester.pumpWidget(_app(TargetPlatform.iOS));

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Gemt').hitTestable(), findsOneWidget);
    expect(tester.getCenter(find.text('Gemt')).dy, lessThan(120));

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Gemt'), findsNothing);
  });

  testWidgets('a new iOS message replaces the one on screen', (tester) async {
    await tester.pumpWidget(_app(TargetPlatform.iOS));

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(find.text('Gemt'), findsOneWidget);
  });

  testWidgets('Android keeps the snackbar', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: TargetPlatform.android),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppMessenger.of(context).show('Gemt'),
            child: const Text('save'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(SnackBar, 'Gemt'), findsOneWidget);
  });
}
