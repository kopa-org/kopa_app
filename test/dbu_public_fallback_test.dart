import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/profile/dbu_calendar_import_flow.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Mit DBU data as the scraper sent it for the Skjold player whose team had
/// no current pool, while a U16 pool of the same club was suggested.
const _scraped = <String, dynamic>{
  'publicFallback': true,
  'publicClubName': 'Boldklubben Skjold',
  'publicTeamLabel': '11M - Alexander Hay',
  'publicLeaderLabel': 'Alexander Brix Hay',
};

/// The pools the backend's resolve_team returns; empty = no current pool.
/// (ApiClient.shared keeps the first mock client, so tests vary this instead.)
var _resolvedTeams = <Map<String, dynamic>>[];

void main() {
  setUp(() {
    _resolvedTeams = [_u16Pool];
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://api.example.test/api');
    FlutterSecureStorage.setMockInitialValues({'token': 'test-session'});
  });

  final client = MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('/dbu/public/resolve_team')) {
      return _json({'clubId': 1581, 'teams': _resolvedTeams});
    }
    if (path.endsWith('/dbu/public/clubs')) {
      return _json({
        'clubs': [
          {'clubId': 1581, 'name': 'Boldklubben Skjold'},
        ],
      });
    }
    if (path.endsWith('/dbu/public/clubs/1581/pools')) {
      return _json({
        'pools': [
          {
            'dbuTeamId': 310929,
            'dbuPoolId': 530001,
            'seriesName': 'Serie 3, P2/5 Forår',
            'poolLabel': 'Pulje 3',
          },
        ],
      });
    }
    if (path.endsWith('/dbu/public/teams/310929/pools/530001')) {
      return _json({
        'teamName': 'Skjold',
        'leaderNames': ['Alexander Brix Hay'],
      });
    }
    return http.Response('{"error":"unexpected ${request.url}"}', 404);
  });

  testWidgets('a single suggestion is shown for confirmation, not imported',
      (tester) async {
    await http.runWithClient(() async {
      final result = await _resolve(tester, (tester) async {
        expect(find.text('Er det jeres hold?'), findsOneWidget);
        expect(
          find.textContaining('U16 Drenge 3-4 (11) VinterBOLD · Pulje 2'),
          findsOneWidget,
        );
        await tester.tap(find.text('Ja, importér'));
      });

      expect(result['dbuTeamId'], 822480);
      expect(result['dbuPoolId'], 515884);
    }, () => client);
  });

  testWidgets('rejecting the suggestion imports the pool picked by hand',
      (tester) async {
    await http.runWithClient(() async {
      final result = await _resolve(tester, (tester) async {
        await tester.tap(find.text('Nej, find holdet selv'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Serie 3, P2/5 Forår'));
        await tester.pumpAndSettle();
        expect(find.text('Holdleder: Alexander Brix Hay'), findsOneWidget);
        await tester.tap(find.text('Ja, importér'));
      });

      expect(result['dbuTeamId'], 310929);
      expect(result['dbuPoolId'], 530001);
      expect(result['seriesName'], 'Serie 3, P2/5 Forår');
      expect(result['publicManuallySelected'], isTrue);
      expect(result['publicClubName'], 'Boldklubben Skjold');
    }, () => client);
  });

  testWidgets('no current pool says so and offers the manual search',
      (tester) async {
    _resolvedTeams = [];
    await http.runWithClient(() async {
      final result = await _resolve(tester, (tester) async {
        expect(find.text('Intet kampprogram fundet'), findsOneWidget);
        expect(find.text('Find holdet selv'), findsOneWidget);
        await tester.tap(find.text('OK'));
      });

      expect(result, isEmpty);
    }, () => client);
  });
}

const _u16Pool = <String, dynamic>{
  'dbuTeamId': 822480,
  'dbuPoolId': 515884,
  'seriesName': 'U16 Drenge 3-4 (11) VinterBOLD',
  'poolLabel': 'Pulje 2',
  'leaderNames': ['Johan Ørskov Petersen'],
  'matchScore': 3,
  'leaderMatchScore': 0,
};

/// Runs [DbuCalendarImportFlow.resolvePublicFallback] from a button and lets
/// [interact] answer the dialogs it shows.
Future<Map<String, dynamic>> _resolve(
  WidgetTester tester,
  Future<void> Function(WidgetTester tester) interact,
) async {
  Map<String, dynamic>? result;
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await DbuCalendarImportFlow.resolvePublicFallback(
              context,
              Map<String, dynamic>.of(_scraped),
            );
          },
          child: const Text('import'),
        ),
      ),
    ),
  );

  await tester.tap(find.text('import'));
  await tester.pumpAndSettle();
  await interact(tester);
  await tester.pumpAndSettle();

  expect(result, isNotNull);
  return result!;
}

http.Response _json(Map<String, dynamic> body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('da'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData(
      extensions: <ThemeExtension<dynamic>>[
        AppColors.light,
        AppTextStyles.light,
      ],
    ),
    home: Scaffold(body: Center(child: child)),
  );
}
