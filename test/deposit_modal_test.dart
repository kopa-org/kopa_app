import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/team_fines/deposit_modal.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  testWidgets('deposit shows what the team still owes', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const DepositModal(
        fineBoxId: 1,
        mobilePayBoxId: null,
        outstanding: '25 kr',
      ),
    ));

    expect(find.text('25 kr'), findsOneWidget);
    expect(find.text('123'), findsNothing);
  });
}
