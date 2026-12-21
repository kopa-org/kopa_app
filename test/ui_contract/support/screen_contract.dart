import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/l10n/app_localizations.dart';

import 'app_harness.dart';
import 'device_profiles.dart';
import 'fake_backend.dart';
import 'fixtures.dart';
import 'layout_baseline.dart';
import 'test_roles.dart';
import 'ui_checks.dart';

/// The app's Danish texts, for finding controls by label. Use these rather
/// than literal strings, so copy changes don't break the contracts.
final da = lookupAppLocalizations(const Locale('da'));

const allRoles = {...TestRole.values};
const fineManagers = {TestRole.fineAdmin, ...leaders};

/// Team leaders and admins, who have the same permissions for now.
const leaders = {TestRole.teamLeader, TestRole.admin};
const playerOnly = {TestRole.player};

/// One control a screen promises: who must get it, and how to find it.
///
/// Every role in [roles] must be able to see and use it; every other role
/// must not see it at all.
class UiControl {
  const UiControl(
    this.name,
    this.find, {
    required this.roles,
    this.scrollIntoView = false,
    this.tappable = true,
    this.platforms,
  });

  /// What the control is, in words, for failure messages.
  final String name;

  /// Finds the control. A function, so it runs against the pumped screen.
  final Finder Function() find;

  final Set<TestRole> roles;

  /// The control may start below the fold, e.g. on the smallest phone; it is
  /// scrolled into view before it is checked.
  final bool scrollIntoView;

  /// False for things that are shown but not tapped, like a badge or title.
  final bool tappable;

  /// Only check on these platforms, for controls that differ by platform.
  final Set<TargetPlatform>? platforms;
}

/// What one screen promises each role.
class ScreenContract {
  const ScreenContract({
    required this.name,
    required this.location,
    required this.controls,
    this.open,
    this.fixtures,
    this.roles = allRoles,
    this.devices = DeviceProfile.all,
  });

  /// Names the layout baseline files, e.g. `fine_box_overview`.
  final String name;

  /// The route the app starts on.
  final String location;

  final List<UiControl> controls;

  /// Steps from [location] to the state under test, e.g. tapping a tab.
  final Future<void> Function(WidgetTester tester, TestRole role)? open;

  /// Extra or overriding fake API routes for this screen.
  final void Function(FakeBackend backend, TestRole role)? fixtures;

  /// The roles that can reach this screen state at all.
  final Set<TestRole> roles;

  final List<DeviceProfile> devices;
}

/// Declares one test per role, each run once per device, that checks:
///
/// * the screen renders without errors, layout overflows or calls to
///   endpoints the fixtures don't know;
/// * the tappable controls on screen match the stored layout baseline
///   (nothing moved, disappeared or appeared);
/// * every control in the contract is usable by the roles that should have
///   it, and absent for the others.
void testScreenContract(ScreenContract contract) {
  group(contract.name, () {
    for (final role in contract.roles) {
      final devices = DeviceVariant(contract.devices);
      testWidgets(role.name, (tester) async {
        final device = devices.current;
        final where = '${contract.name} as ${role.name} on ${device.name}';
        final semantics = tester.ensureSemantics();
        try {
          seedDefaultFixtures(backend, role);
          contract.fixtures?.call(backend, role);
          await pumpKopaApp(
            tester,
            user: role.user,
            device: device,
            location: contract.location,
          );
          if (contract.open != null) {
            await contract.open!(tester, role);
            await settle(tester, duration: const Duration(seconds: 2));
          }

          expect(
            backend.unhandled.toSet(),
            isEmpty,
            reason: '$where called endpoints with no fake response. Add them '
                'to test/ui_contract/support/fixtures.dart, or to this '
                "contract's fixtures.",
          );

          expect(
            backend.handlerErrors,
            isEmpty,
            reason: '$where: a fake API handler threw; fix the fixture.',
          );
          // A screen showing its error state isn't the screen under test,
          // and must not end up in a baseline.
          expect(
            find.byType(ErrorMessage),
            findsNothing,
            reason: '$where is showing an error message.',
          );

          // Snapshot the layout before any check scrolls the page.
          final tappables = visibleTappables(tester);

          // Role problems are reported first: "players can give fines" says
          // more than the layout diff the same change causes.
          final problems = <String>[];

          // Controls that may scroll the page go last, so they can't move
          // the others off screen before those are checked.
          final ordered = [
            ...contract.controls.where((control) => !control.scrollIntoView),
            ...contract.controls.where((control) => control.scrollIntoView),
          ];
          for (final control in ordered) {
            final platforms = control.platforms;
            if (platforms != null && !platforms.contains(device.platform)) {
              continue;
            }
            try {
              if (control.roles.contains(role)) {
                await expectUsable(
                  tester,
                  control.find(),
                  name: control.name,
                  where: where,
                  scrollIntoView: control.scrollIntoView,
                  mustBeTappable: control.tappable,
                );
              } else {
                expectAbsent(control.find(), name: control.name, where: where);
              }
            } on TestFailure catch (failure) {
              problems.add(failure.message ?? '$failure');
            }
          }

          final layout = checkLayoutBaseline(
            tappables,
            screen: contract.name,
            role: role.name,
            device: device.name,
          );
          if (layout != null) problems.add(layout);

          if (problems.isNotEmpty) fail(problems.join('\n\n'));
        } finally {
          semantics.dispose();
        }
        // Unmount so cubits stop their timers before the test ends.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      }, variant: devices);
    }
  });
}

/// Taps [finder] and lets the result settle; for [ScreenContract.open].
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  // ensureVisible also scrolls things that are already visible to the top,
  // which would change the layout under test; only scroll when needed.
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.tap(finder);
  await settle(tester, duration: const Duration(seconds: 2));
}
