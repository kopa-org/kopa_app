import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/button/tab_bar_add_button.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/navigation/android_tab_bar.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_theme.dart';

/// A tab shell in miniature: a page that declares create actions, and the
/// real main tab bar underneath it.
Widget _shell(
  TargetPlatform platform, {
  required List<AddAction> actions,
  bool pageOnScreen = true,
}) =>
    MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: TabBarAddHost(
        child: Scaffold(
          body: TickerMode(
            enabled: pageOnScreen,
            child: TabBarAddActions(
              label: 'Opret',
              actions: actions,
              child: Builder(
                builder: (context) => Text(
                  usesTabBarAddButton(context) ? 'tab bar' : 'elsewhere',
                ),
              ),
            ),
          ),
          bottomNavigationBar: AppRouter.mainNavigationBar(
            featureFlags: const AppFeatureFlags(),
            selectedIndex: 0,
            onTabSelected: (_) {},
          ),
        ),
      ),
    );

Finder get addButton => find.bySemanticsLabel('Opret');

void main() {
  testWidgets('iOS shows the page\'s "+" in the tab bar', (tester) async {
    var created = 0;
    await tester.pumpWidget(_shell(
      TargetPlatform.iOS,
      actions: [
        AddAction(
          label: 'Opret opgave',
          icon: CupertinoIcons.add,
          onPressed: () => created++,
        ),
      ],
    ));
    await tester.pump();

    expect(find.text('tab bar'), findsOneWidget);
    expect(addButton, findsOneWidget);

    // A single action runs straight away.
    await tester.tap(addButton);
    await tester.pump();
    expect(created, 1);
    expect(find.byType(CupertinoActionSheet), findsNothing);
  });

  testWidgets('several actions open an action sheet', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(_shell(
      TargetPlatform.iOS,
      actions: [
        AddAction(
          label: 'Kamp',
          icon: Icons.sports_soccer,
          onPressed: () => picked.add('match'),
        ),
        AddAction(
          label: 'Træning',
          icon: Icons.fitness_center,
          onPressed: () => picked.add('training'),
        ),
      ],
    ));
    await tester.pump();

    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);

    await tester.tap(find.text('Træning'));
    await tester.pumpAndSettle();
    expect(picked, ['training']);
  });

  testWidgets('the "+" leaves when the page has nothing to create',
      (tester) async {
    await tester.pumpWidget(_shell(
      TargetPlatform.iOS,
      actions: [
        AddAction(label: 'Kamp', icon: Icons.add, onPressed: () {}),
      ],
    ));
    await tester.pump();
    expect(addButton, findsOneWidget);

    await tester.pumpWidget(_shell(TargetPlatform.iOS, actions: const []));
    await tester.pump();
    expect(addButton, findsNothing);
  });

  testWidgets('a hidden tab or covered page does not claim the "+"',
      (tester) async {
    await tester.pumpWidget(_shell(
      TargetPlatform.iOS,
      pageOnScreen: false,
      actions: [
        AddAction(label: 'Kamp', icon: Icons.add, onPressed: () {}),
      ],
    ));
    await tester.pump();

    expect(addButton, findsNothing);
  });

  testWidgets('Android keeps its FAB, so the tab bar gets no "+"',
      (tester) async {
    await tester.pumpWidget(_shell(
      TargetPlatform.android,
      actions: [
        AddAction(label: 'Kamp', icon: Icons.add, onPressed: () {}),
      ],
    ));
    await tester.pump();

    expect(find.text('elsewhere'), findsOneWidget);
    expect(addButton, findsNothing);
  });

  testWidgets('without a tab bar the page keeps "+" in its header',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme.copyWith(platform: TargetPlatform.iOS),
      home: Builder(
        builder: (context) =>
            Text(usesTabBarAddButton(context) ? 'tab bar' : 'header'),
      ),
    ));

    expect(find.text('header'), findsOneWidget);
  });

  testWidgets('the Android bar is solid, so content never shows through it',
      (tester) async {
    await tester.pumpWidget(_shell(TargetPlatform.android, actions: const []));
    await tester.pumpAndSettle();

    final fill = tester
        .widgetList<DecoratedBox>(find.descendant(
          of: find.byType(AndroidTabBar),
          matching: find.byType(DecoratedBox),
        ))
        .map((box) => box.decoration)
        .whereType<ShapeDecoration>()
        .first
        .color!;
    expect(fill, AppColors.light.surface);
    expect(fill.a, 1);
  });
}
