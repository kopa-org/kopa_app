# Kopa interface foundations

The source brand is `../kopa_brand/Kopa_Brandguideline.pdf`. Preserve its
Rethink Sans typography, mint/green palette, Jord text, and supplied artwork.

## Shared rules

- Off White page canvas, white content surfaces, Jord text. Ordinary cards are
  flat; shadows are reserved for floating navigation and overlays.
- Use `AppTextStyles` or the global `TextTheme`. Page titles are 28, section
  headings 20, body text 16, supporting text 14, and metadata at least 12.
  Display scores can use 32–40. Let text grow with the user's text scale.
- Use 16px page gutters and card padding, 12px item gaps, and 24px section gaps.
- Buttons, chips and tabs are pills. Cards use 20px corners, fields 16px, and
  the match card and sheets 28px. Players are circles in the colour of their
  line (`PlayerCircle`), or shirts (`PlayerShirt`) where they are the subject.
- Colour tells what something is: green for a match, blue for a training, and
  the tints (`tintBlue`, `tintGreen`, …) for numbers in `TintTile`.
- Use `Button` with primary, secondary, tertiary, or destructive roles.
  Primary is Kopa green/white; secondary is white/Jord. Loading and disabled actions
  cannot be activated. Buttons wrap long labels and have a 48px minimum height.
  `FullWidthButton` and `ButtonSmall` delegate to the same implementation.
- Use `KopaIcons` for icons and `KopaLoader` (the hand kicking its ball, as on the
  splash screen) for loading. Rows and small buttons use `AppSpinner`.
- Who is coming, and the player's own answer, follow one set of rules:
  `MatchTeam` and `matchRsvpStatusFor`. Every screen goes through them, so no
  two screens can disagree.
- `KopaCard` owns the standard content surface and tap feedback. Avoid
  adding local borders and shadows.
- Use semantic foreground/surface pairs from `AppColors` for status text.
  Brand swatches are not interchangeable with readable small-text colors.
- Keep routine statistics neutral; communicate state through labels as well as
  color. Preserve team identity, provider names, and platform navigation behavior.
- The typeface is one family (`Rethink Sans` in `pubspec.yaml`), so
  `copyWith(fontWeight:)` gives the real weight.
- Charts over matches show the latest 10 with a swipe back to older ones;
  totals always cover the whole season.
- Localize new user-facing copy through the paired ARB files.

## Review and verification

`lib/theme/design_system_preview.dart` provides an isolated Flutter widget
preview. `test/goldens/design_system.png` is its reference rendering.
`test/design_system_test.dart` covers long actions at 2x text scale, action
availability, card taps, semantic contrast, and the reference rendering.

Run `flutter analyze`, `flutter test`, and an appropriate platform build after
shared visual changes. Refresh the golden intentionally with
`flutter test --update-goldens test/design_system_test.dart` and inspect it.
Golden changes require the same Flutter/font environment for comparison.
The isolated preview is not verification of full screens on a physical device.

## Background colors

- Use the active `AppColors.background` for page canvases and headers. `offWhite` is a separate tint for inset surfaces. Disabled buttons use `disabledFill`, which stands out from the page.
- Use `surface` for standard cards, sheets, and input fills; use semantic surface tokens for status backgrounds.
- Resolve colors with `AppColors.of(context)` or the existing theme extension lookup. Define palette literals in `lib/theme/app_colors.dart`.
- Pitch fills use `pitch` and `pitchStripe`; custom painters receive colors from the active theme and repaint when those colors change.
- Team logo choices are centralized in `AppColors`; a saved team logo color remains user data.
