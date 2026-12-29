import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/button/mobile_pay_button.dart';
import 'package:kopa/cubits/pending_mobile_payment_cubit.dart';
import 'package:kopa/helpers/mobile_pay_box_link.dart';
import 'package:kopa/helpers/url_opener.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/l10n/app_localizations_en.dart';
import 'package:kopa/page/team_fines/mobile_pay_paid_dialog.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/page/team_fines/fine_pay_sheet.dart';
import 'package:kopa/page/team_fines/mobile_pay_link_page.dart';

final _en = AppLocalizationsEn();

const _id = '518aff76-4902-4482-ae1d-967fde993155';
const _url = 'https://qr.mobilepay.dk/box/$_id/pay-in';

Widget _app(Widget child) => MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final launches = <String>[];
  var appInstalled = true;
  var webAvailable = true;

  setUp(() {
    launches.clear();
    appInstalled = true;
    webAvailable = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'launch') return false;
      final url = (call.arguments as Map)['url'] as String;
      launches.add(url);
      if (url.startsWith('mobilepay:') && !appInstalled) {
        throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
      }
      return url.startsWith('mobilepay:') || webAvailable;
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('shared link and stored UUID identify the same Box', () {
    expect(MobilePayBoxLink.boxId(' $_url '), _id);
    expect(MobilePayBoxLink.webUri(_id).toString(), _url);
    for (final invalid in [
      '5289PN',
      'https://example.org/box/$_id/pay-in',
      'https://qr.mobilepay.dk/box/5289PN/pay-in',
      'not a link'
    ]) {
      expect(MobilePayBoxLink.boxId(invalid), isNull);
    }
  });

  test('opens the installed app directly with the Box and amount', () async {
    expect(
        await UrlOpener.openMobilePay(mobilePayBoxId: _id, amount: 25), isTrue);
    expect(launches, ['mobilepay://box/$_id/pay-in?amount=2500']);
  });

  test('falls back to the Box web link after an asynchronous app failure',
      () async {
    appInstalled = false;
    expect(await UrlOpener.openMobilePay(mobilePayBoxId: _url), isTrue);
    expect(launches, ['mobilepay://box/$_id/pay-in', _url]);
  });

  testWidgets('reports only a successful redirect', (tester) async {
    var opened = 0;
    Widget button() => _app(MobilePayButton(
          mobilePayBoxId: _id,
          onOpened: () => opened++,
        ));
    await tester.pumpWidget(button());
    await tester.tap(find.text('Go to MobilePay Box'));
    await tester.pumpAndSettle();
    expect(opened, 1);

    appInstalled = false;
    webAvailable = false;
    await tester.tap(find.text('Go to MobilePay Box'));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  for (final (answer, paid) in [('Yes', true), ('No', false)]) {
    testWidgets('paid dialog returns $paid for $answer', (tester) async {
      bool? result;
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await showMobilePayPaidDialog(context, 150);
          },
          child: const Text('Ask'),
        ),
      )));
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      expect(find.text('Have you paid 150 kr?'), findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      expect(result, paid);
      expect(find.text('Have you paid 150 kr?'), findsNothing);
    });
  }

  testWidgets('payment failure is visible instead of silently discarded',
      (tester) async {
    appInstalled = false;
    webAvailable = false;
    await tester.pumpWidget(_app(const MobilePayButton(mobilePayBoxId: _id)));
    await tester.tap(find.text('Go to MobilePay Box'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Could not open MobilePay. Check that the app is installed and try again.'),
        findsOneWidget);
  });

  testWidgets('legacy short codes explain how to repair the Box link',
      (tester) async {
    await tester
        .pumpWidget(_app(const MobilePayButton(mobilePayBoxId: '5289PN')));
    await tester.tap(find.text('Go to MobilePay Box'));
    await tester.pumpAndSettle();
    expect(launches, isEmpty);
    expect(find.textContaining('Ask the team owner to edit'), findsOneWidget);
  });

  testWidgets('paying remembers the chosen fines and opens MobilePay',
      (tester) async {
    final now = DateTime(2026, 11, 29);
    FineDetails fine(int id, int amount) => FineDetails(
          id: id,
          fineTypeDetails: FineTypeDetails(
            id: id,
            title: 'Fine $id',
            defaultAmount: amount,
            createdAt: now,
            updatedAt: now,
          ),
          owedAmount: amount,
          hasBeenPaid: false,
          createdAt: now,
          updatedAt: now,
        );
    final pending = PendingMobilePaymentCubit(
      load: () async => null,
      save: (_) async {},
      clear: () async {},
    );
    addTearDown(pending.close);
    await tester.pumpWidget(_app(Builder(
      builder: (context) => TextButton(
        onPressed: () => showFinePaySheet(
          context,
          fineBoxId: 1,
          fines: [fine(1, 25), fine(2, 50), fine(3, 100)],
          userName: 'Mads',
          mobilePayBoxId: _id,
          canSetLink: false,
          pendingPayment: pending,
        ),
        child: const Text('Open'),
      ),
    )));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pay-fine-2')));
    await tester.pump();

    // An app that does not open leaves nothing to ask about later.
    appInstalled = webAvailable = false;
    final pay = find.byType(MobilePayButton);
    await tester.tap(pay);
    await tester.pumpAndSettle();
    expect(pending.state.payment, isNull);
    expect(pay, findsOneWidget);

    launches.clear();
    appInstalled = true;
    await tester.tap(pay);
    await tester.pumpAndSettle();
    expect(launches.single, contains('amount=12500'));
    expect(pending.state.payment?.userFineIds, [1, 3]);
    expect(pending.state.payment?.amount, 125);
    expect(pay, findsNothing);
  });

  testWidgets('editing prefills existing link and saves replacement UUID',
      (tester) async {
    String? saved;
    await tester.pumpWidget(_app(MobilePayLinkPage(
      initialValue: _id,
      saveBox: (value) async {
        saved = value;
        return true;
      },
    )));
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).controller!.text, _url);
    // Nothing has changed yet, so there is nothing to save.
    await tester.tap(find.text('Save link'));
    await tester.pumpAndSettle();
    expect(saved, isNull);

    const replacement = '11111111-2222-3333-4444-555555555555';
    await tester.enterText(
        field, 'https://qr.mobilepay.dk/box/$replacement/pay-in');
    await tester.pump();
    await tester.tap(find.text('Save link'));
    await tester.pumpAndSettle();
    expect(saved, replacement);
    expect(find.text('The link is saved'), findsOneWidget);
    expect(find.text('Save link'), findsNothing);
  });

  testWidgets('invalid setup never saves and failed saves remain editable',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_app(MobilePayLinkPage(
      initialValue: '5289PN',
      saveBox: (_) async {
        calls++;
        throw Exception('network');
      },
    )));
    await tester.tap(find.text('Save link'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.textContaining('A short code such as'), findsOneWidget);

    final field = find.byType(TextField);
    await tester.enterText(field, 'https://example.com/pay');
    await tester.pump();
    expect(find.text(_en.fineLinkWrongHost), findsOneWidget);
    await tester.tap(find.text('Save link'));
    await tester.pumpAndSettle();
    expect(calls, 0);

    await tester.enterText(field, _url);
    await tester.pump();
    await tester.tap(find.text('Save link'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text(_en.fineLinkSaveFailed), findsOneWidget);
    expect(tester.widget<TextField>(field).enabled, isTrue);
  });
}
