# Screen contracts

Tests that pin down what each role sees and can tap on each screen, and where
it sits. They catch:

- **Role leaks and losses**: a player gets "Giv bøde", or a leader loses
  "Tilmelding & kampdag".
- **Broken controls**: a button that is off screen, under the status bar or
  tab bar, see-through, disabled, or no longer reacts to taps.
- **Layout drift**: any tappable control on a screen that moves, disappears
  or appears, compared to a stored baseline.
- **Crashes and overflows** while rendering, and screens stuck in their error
  state.

Every contract runs the real app shell (router, tab bar, gates, theme) for
each role (**player**, **fine admin**, **team leader**, **admin**) on three
phones (iPhone SE, iPhone 15, Pixel 7), against an in-memory fake API.

## Running

```sh
flutter test test/ui_contract                 # check
flutter test --update-goldens test/ui_contract # accept layout changes
```

When a layout change is intended, run with `--update-goldens` and review the
JSON diff in `baselines/` before committing; it lists exactly what moved.

## Reading a failure

```
fine_box_overview as player on iphone_15: "give fine" is shown, but this role must not have it.

Layout of fine_box_overview (role: player, device: iphone_15) changed:
  new      "Giv bøde Til en eller flere" at (16, 404) 189×72
  moved    "Se alle"  (307, 416) 70×48  →  (307, 500) 70×48
```

The role checks come first. The layout diff names each control by its
accessibility label, with digits shown as `#` and dates as `<day>` and
`<month>`, so the baselines don't change from day to day.

## Files

| File | What |
| --- | --- |
| `*_contract_test.dart` | One file per area: which controls each role must and must not have. |
| `baselines/` | Stored layouts: `<screen>.<role>.<device>.json`. Generated; review diffs. |
| `support/screen_contract.dart` | `ScreenContract`, `UiControl`, role sets, and the test runner. |
| `support/ui_checks.dart` | `expectUsable` / `expectAbsent`: the "can this really be used" checks. |
| `support/layout_baseline.dart` | Reads tappables from the accessibility tree and diffs them. |
| `support/app_harness.dart` | Pumps the app shell signed in as a role. Mirrors `KopaApp` in `lib/main.dart`. |
| `support/fixtures.dart` | The fake team: squad, matches, fines, seasons, tasks. |
| `support/fake_backend.dart` | The fake API. Unknown endpoints fail the test. |
| `support/test_roles.dart` / `device_profiles.dart` | The roles and phones. |

The permission rules themselves (`canManageTeam`, `canManageFines`) are
unit-tested in `test/role_permissions_test.dart`.

## Adding a screen

```dart
testScreenContract(ScreenContract(
  name: 'match_polls',                 // names the baseline files
  location: '/some/route',
  open: (tester, role) => tapAndSettle(tester, find.byKey(...)), // optional
  controls: [
    UiControl('create poll', () => find.byTooltip(da.pollCreate),
        roles: leaders),
    UiControl('vote', () => find.byKey(const ValueKey('poll-vote')),
        roles: allRoles, scrollIntoView: true),
  ],
));
```

- Find controls by `ValueKey` or by the Danish l10n getter (`da.…`), never
  by literal text, so copy changes don't break contracts.
- `roles` is the full set that must have the control; every other role must
  not see it. Use `allRoles`, `fineManagers`, `leaders` or `playerOnly`.
- `scrollIntoView: true` for controls below the fold on the smallest phone.
  Leave it off for controls that must be visible straight away.
- `tappable: false` for things that are shown but not tapped (badges,
  headings).
- If the screen calls an endpoint the fixtures don't know, the test fails and
  names it; add it to `support/fixtures.dart`.
- Then run with `--update-goldens` once to create the baselines.

## When the app changes

- **New provider or wrapper in `KopaApp`**: mirror it in
  `support/app_harness.dart`.
- **New API field a screen needs**: add it to `support/fixtures.dart`.
- **A role rule changes on purpose**: update the contract's `roles`, the
  matrix in `test/role_permissions_test.dart`, and the baselines.

## Role decisions

What the contracts lock in, as decided:

- **Team leaders and admins have the same permissions** for now. `leaders`
  holds both, and in the app every leader feature checks `canManageTeam`
  (leader or admin), never `isTeamOwner`; the API does the same with
  `user_can_manage_team?`. When the two roles diverge, give `TestRole.admin`
  its own role sets.
- **Fine admins** manage the fine box (give fines, deposits, withdrawals,
  fine types); otherwise they are players.
- **Every team member** may create matches and trainings, invite players,
  delete a match, and enter or overwrite a result from the match's "…" menu.
  This is intended.

## Known accessibility gaps

- On iOS the glass tab bar (`liquid_glass_widgets` 0.19.1) gives each tab a
  doubled label ("Hjem, Hjem"), no tap action of its own, and a second copy
  of the tabs near the selection, one of them wrongly marked selected; the
  bar itself is an unnamed tap target. Fixed in the package's 1.x releases,
  which this app hasn't moved to yet.
