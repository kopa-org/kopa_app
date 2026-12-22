# Native-feel checklist (iOS and Android)

Audit of `lib/` on 2026-12-21, and the fixes made the same day. Checked items
are done in code and covered by `flutter test`; none of it has been tried on a
phone or simulator yet (see "Still to check on a device").

The rule the app follows: **shared brand design (colours, cards, the
segmented control, icons inside content) is the same on both platforms;
system-level controls follow the platform.** System-level means alerts,
spinners, pull-to-refresh, pickers, switches, menus, back navigation, share
and the keyboard.

## How to keep it that way

Use the helpers in `lib/component/adaptive/`; each picks the platform's
control in one place.

| Need | Use |
| --- | --- |
| Alert | `showAdaptiveDialog` + `AlertDialog.adaptive` + `AppDialogAction` |
| Pick one of a few options in an alert | `showAppChoiceDialog` |
| Action sheet / menu of actions | `showAppActionSheet` |
| Spinner | `AppSpinner` / `AppSpinner.large` |
| "Saved" / "Could not save" message | `AppMessenger.of(context).show(...)` |
| Date and time | `showAppDateTimePicker` |
| Switch, pull-to-refresh | `Switch.adaptive`, `RefreshIndicator.adaptive` |
| Back icon in a custom header | `appBackIcon(context)` |
| Share | pass `sharePositionOrigin: shareOriginOf(context)` |
| A tab page's "+" | wrap in `TabBarAddActions` (see below) |

`test/native_controls_test.dart` fails when a platform-fixed alert, spinner,
snackbar, refresh indicator or switch is used outside these helpers.

## Decisions made

1. **Back at the root (B8).** The "Close Kopa?" prompt is gone. On Android,
   back on any other tab goes to Home; back on Home closes the app, with the
   system's predictive-back preview. `navigation/main_tab_back_scope.dart`.
2. **iOS-style screens on Android (B5).** The screens keep their design; only
   their system controls (alerts, pickers, switches, spinners, back icons)
   now follow the platform. They still open in the iOS-style stacked sheet.
3. **Snackbars (A6).** One helper. Android keeps the snackbar; iPhone shows a
   banner that drops in from the top, above every page and sheet, so it can
   no longer be hidden under a page.
4. **Where "+" lives.** iPhone: at the trailing end of the tab bar, as iOS 26
   apps do, for pages under the tab bar (Matches, Fine box, and inviting players on Squad). A page opened
   without the tab bar keeps "+" in its header. Android: floating button, as
   before. A page declares its actions with `TabBarAddActions`
   (`component/button/tab_bar_add_button.dart`).

## Already platform-correct before the audit

- [x] Page transitions and iOS swipe-back.
- [x] Top bar: `PageScaffold` uses `CupertinoNavigationBar` on iOS and `AppBar`
      on Android.
- [x] Tab bar: Liquid Glass bar on iOS, pill bar on Android. Tapping the active
      tab pops to its root.
- [x] Match details: pull-to-refresh and scroll physics per platform.
- [x] Scroll bounce (iOS) and stretch (Android): Flutter default.
- [x] Settings switches use `Switch.adaptive`.

## A. Android behaviour that showed on iPhone

- [x] **A1. Material alerts (11)** now adaptive.
- [x] **A2. Material pull-to-refresh (8)** now `RefreshIndicator.adaptive`.
- [x] **A3. Material spinner (15)** now `AppSpinner`.
- [x] **A4. Popup menus (2)** are action sheets on iPhone
      (`match_actions_menu.dart`, `team_tasks_page.dart`).
- [x] **A5. Ink ripple** is off on iPhone (`theme/app_theme.dart`); a press
      still dims the control.
- [x] **A6. Snackbars** (all call sites) go through `AppMessenger`.
- [x] **A7. Sign-in and onboarding.** Titles in a Material `AppBar` are centred
      on iPhone again (the theme no longer forces left), and the onboarding
      back arrow follows the platform.
- [x] **A8. Swipe-back on the create-poll page** (iOS page route on iPhone;
      Android keeps the custom transition).
- [x] **A9. Password AutoFill** on sign-in and sign-up, plus Next/Done keys.
- [ ] **A10. Number pad has no Done key on iPhone.** A tap outside now closes
      the keyboard in the deposit, withdraw, give-fine, score and
      reset-code fields. Left: the amount field in
      `create_fine_type_modal.dart:105` (`CupertinoTextFormFieldRow` has no
      tap-outside hook).
- [x] **A11. Share sheet anchor on iPad** (3 call sites).
- [ ] **A12. Haptics (optional).** Not done. Only one call in the app
      (`season_wrapped_page.dart`). Add light feedback on RSVP, toggles and
      successful saves.

## B. iPhone behaviour that showed on Android

- [x] **B1. iOS alerts (21)** now adaptive.
- [x] **B2. iOS spinner (24)** now `AppSpinner`.
- [x] **B3. iOS action sheets (3)** are Material bottom sheets on Android.
- [ ] **B4. iOS wheel pickers and switches.** Create match/training now uses
      the Material date and time pickers on Android, and `Switch.adaptive`.
      Left: the minute wheel in `page/match/add_match_event_modal.dart`.
- [ ] **B5. Screens built from iOS widgets, in an iOS-style stacked sheet**
      (`showCupertinoModalBottomSheet`, 10 call sites). System controls
      fixed (decision 2); the sheet presentation and the inset grouped lists
      are unchanged on Android.
- [x] **B6. iOS back chevron on Android** (`match_detail_template.dart`,
      `match_polls_page.dart`).
- [x] **B7. iOS slide transition on Android** (lineup editor).
- [x] **B8. "Exit app?" prompt** removed (decision 1).
- [x] **B9. iOS share icon on Android** now `Icons.adaptive.share`.

## Still to check on a device

Tests cover behaviour and layout, not how it looks and feels.

- iPhone: the "+" in the tab bar on Matches and Fine box. The tab pill
  narrows when "+" appears and widens when it leaves; the bar does not
  animate that change. With all five tabs on a small iPhone (375 pt wide)
  the labels are tight (they drop to 10 pt when there are five tabs).
- iPhone: the top banner (position under the notch/Dynamic Island, on top of
  an open sheet, swipe up to dismiss).
- iPhone: password AutoFill offers to fill and to save.
- Android: back from each tab, and the predictive-back preview on Home.
- Android: the date and time pickers in create match/training.
- Both: VoiceOver/TalkBack on the new action sheets and menu buttons.
