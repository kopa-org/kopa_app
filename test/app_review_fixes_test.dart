import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/future_handler.dart';
import 'package:kopa/cubits/fine_types_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/l10n/app_localizations_da.dart';
import 'package:kopa/l10n/app_localizations_en.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/page/team_fines/fine_types_page.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  final da = AppLocalizationsDa();

  testWidgets('a disabled button stands out from the page', (tester) async {
    await tester.pumpWidget(_app(
      Button(buttonText: 'Gem', onPressed: () {}, enabled: false),
    ));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final fill =
        button.style!.backgroundColor!.resolve({WidgetState.disabled})!;
    final text =
        button.style!.foregroundColor!.resolve({WidgetState.disabled})!;
    expect(_contrast(fill, AppColors.light.background), greaterThan(1.2));
    expect(_contrast(fill, AppColors.light.surface), greaterThan(1.2));
    expect(_contrast(text, fill), greaterThan(4.5));
  });

  testWidgets('a failed load can be tried again', (tester) async {
    var attempts = 0;
    Future<String> load() async {
      attempts++;
      if (attempts == 1) throw Exception('offline');
      return 'Indhold';
    }

    // Late, so the failure happens once something is listening for it.
    late var future = load();
    await tester.pumpWidget(_app(
      StatefulBuilder(
        builder: (context, setState) => FutureHandler<String>(
          future: future,
          onRetry: () => setState(() {
            future = load();
          }),
          onSuccess: (_, data) => Text(data),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(da.uiSomethingWentWrongPleaseTryAgain), findsOneWidget);

    await tester.tap(find.text('Prøv igen'));
    await tester.pumpAndSettle();
    expect(find.text('Indhold'), findsOneWidget);
    expect(find.text('Prøv igen'), findsNothing);
  });

  testWidgets('a new fine type needs a name before it can be added',
      (tester) async {
    final created = <(String, String)>[];
    await tester.pumpWidget(_app(FineTypesPage(
      createCubit: (onFailure) => FineTypesCubit(
        onFailure: onFailure,
        startAdding: true,
        load: () async => const [],
        create: (title, amount) async => created.add((title, amount)),
      ),
    )));
    await tester.pumpAndSettle();
    final add = find.byKey(const ValueKey('add-fine-type'));
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(created, isEmpty);

    await tester.enterText(
        find.byKey(const ValueKey('new-fine-type-title')), ' For sent ');
    await tester.pump();
    await tester.tap(find.byTooltip(da.finePriceMore));
    await tester.pump();
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(created, [('For sent', '30')]);
    // The form is put away again.
    expect(find.byKey(const ValueKey('new-fine-type')), findsOneWidget);
  });

  test('one player in the squad is singular', () {
    final en = AppLocalizationsEn();
    expect(en.teamSquadCount(1), '1 player in the squad');
    expect(en.teamSquadCount(2), '2 players in the squad');
    expect(da.teamSquadCount(1), '1 spiller i truppen');
    expect(da.teamSquadCount(2), '2 spillere i truppen');
  });

  test('the home countdown marks hours in the app language', () {
    expect(AppLocalizationsEn().homeCountdownHourUnit, 'h');
    expect(da.homeCountdownHourUnit, 't');
  });

  test('standings headings follow the app language', () {
    String headings(AppLocalizations l10n) => [
          l10n.standingsPlayedShort,
          l10n.standingsWonShort,
          l10n.standingsDrawnShort,
          l10n.standingsLostShort,
          l10n.standingsGoalsShort,
          l10n.standingsPointsShort,
        ].join(' ');
    expect(headings(AppLocalizationsEn()), 'P W D L G Pts');
    expect(headings(da), 'K V U T M P');
  });

  test('one fine is singular', () {
    final en = AppLocalizationsEn();
    expect(da.fineBoxPlayerFineCount(1), '1 bøde');
    expect(da.fineBoxPlayerFineCount(2), '2 bøder');
    expect(da.fineBoxPlayerFineCount(0), '0 bøder');
    expect(da.fineUnpaidCount(1), '1 ubetalt bøde');
    expect(da.fineUnpaidCount(3), '3 ubetalte bøder');
    expect(en.fineBoxPlayerFineCount(1), '1 fine');
    expect(en.fineBoxPlayerFineCount(2), '2 fines');
  });

  test('positions are shown by name, never as codes', () {
    for (final position in inFormPositions) {
      expect(playerPositionLabel(position), isNot(contains('_')));
    }
    expect(playerPositionLabel(' centre_back '),
        inFormPositionLabel('centre_back'));
    expect(playerPositionLabel('Libero'), 'Libero');
    expect(playerPositionLabel('  '), isNull);
    expect(playerPositionLabel(null), isNull);
  });
}

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
}

Widget _app(Widget child) => MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    );
