import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/navigation/main_tab_back_scope.dart';

void main() {
  Widget app({required bool isHomeTab, required VoidCallback onReturnHome}) =>
      MaterialApp(
        home: MainTabBackScope(
          isHomeTab: isHomeTab,
          onReturnHome: onReturnHome,
          child: const Scaffold(body: Text('tab')),
        ),
      );

  testWidgets('back on another tab returns to Home instead of closing',
      (tester) async {
    var returnedHome = 0;
    await tester.pumpWidget(
      app(isHomeTab: false, onReturnHome: () => returnedHome++),
    );

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(returnedHome, 1);
    expect(find.text('tab'), findsOneWidget);
  });

  testWidgets('inside the tab shell, back walks other tab -> Home -> exit',
      (tester) async {
    // Wired the same way as the app's router.
    const paths = ['/', '/matches'];
    final router = GoRouter(
      initialLocation: '/matches',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(body: shell),
          branches: [
            for (var i = 0; i < paths.length; i++)
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: paths[i],
                    builder: (context, state) => MainTabBackScope(
                      isHomeTab: i == 0,
                      onReturnHome: () =>
                          StatefulNavigationShell.of(context).goBranch(0),
                      child: Text('tab ${paths[i]}'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('tab /matches'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('tab /'), findsOneWidget);
    expect(find.text('tab /matches'), findsNothing);

    // Nothing in the app handles back on Home, so the system closes it.
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('back on Home is left to the system, which closes the app',
      (tester) async {
    var returnedHome = 0;
    await tester.pumpWidget(
      app(isHomeTab: true, onReturnHome: () => returnedHome++),
    );

    final scope = tester.widget<PopScope<Object?>>(
      find.descendant(
        of: find.byType(MainTabBackScope),
        matching: find.byWidgetPredicate((widget) => widget is PopScope),
      ),
    );
    expect(scope.canPop, isTrue);
    expect(returnedHome, 0);
  });
}
