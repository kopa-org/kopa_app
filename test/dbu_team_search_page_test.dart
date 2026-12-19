import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/profile/dbu_team_search_page.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

void main() {
  testWidgets(
      'finds the club from Mit DBU, filters its pools and confirms one '
      'with the team name and leaders', (tester) async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://api.example.test/api');
    FlutterSecureStorage.setMockInitialValues({'token': 'test-session'});

    final client = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/dbu/public/clubs')) {
        expect(request.url.queryParameters['q'], 'Boldklubben Skjold');
        return _json({
          'clubs': [
            {'clubId': 1581, 'name': 'Boldklubben Skjold'},
            {'clubId': 965, 'name': 'IF Skjold Birkerød'},
          ],
        });
      }
      if (path.endsWith('/dbu/public/clubs/1581/pools')) {
        return _json({
          'clubId': 1581,
          'pools': [
            _pool(822480, 515884, 'U16 Drenge 3-4 (11) VinterBOLD', 'Pulje 2'),
            _pool(310929, 530001, 'Serie 3, P2/5 Forår', 'Pulje 3'),
            _pool(828196, 523666, 'Herresenior 2 7:7 VinterBOLD', 'Pulje 6'),
          ],
        });
      }
      if (path.endsWith('/dbu/public/teams/310929/pools/530001')) {
        return _json({
          'dbuTeamId': 310929,
          'dbuPoolId': 530001,
          'teamName': 'Skjold',
          'leaderNames': ['Alexander Brix Hay'],
        });
      }
      return http.Response('{"error":"unexpected ${request.url}"}', 404);
    });

    await http.runWithClient(() async {
      DbuManualTeamSelection? selection;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selection = await DbuTeamSearchPage.open(
                  context,
                  initialClubName: 'Boldklubben Skjold',
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // The exact club name from Mit DBU is selected without asking.
      expect(find.text('Boldklubben Skjold'), findsOneWidget);
      expect(find.text('IF Skjold Birkerød'), findsNothing);
      expect(find.text('U16 Drenge 3-4 (11) VinterBOLD'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'serie 3');
      await tester.pumpAndSettle();
      expect(find.text('U16 Drenge 3-4 (11) VinterBOLD'), findsNothing);
      expect(find.text('Serie 3, P2/5 Forår'), findsOneWidget);

      await tester.tap(find.text('Serie 3, P2/5 Forår'));
      await tester.pumpAndSettle();
      expect(find.text('Holdleder: Alexander Brix Hay'), findsOneWidget);

      await tester.tap(find.text('Ja, importér'));
      await tester.pumpAndSettle();

      expect(selection?.pool.dbuTeamId, 310929);
      expect(selection?.pool.dbuPoolId, 530001);
      expect(selection?.team.leaderNames, ['Alexander Brix Hay']);
    }, () => client);
  });
}

http.Response _json(Map<String, dynamic> body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Map<String, dynamic> _pool(int teamId, int poolId, String series, String pool) {
  return {
    'dbuTeamId': teamId,
    'dbuPoolId': poolId,
    'seriesName': series,
    'poolLabel': pool,
  };
}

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
