import 'package:flutter/material.dart';
import 'package:kopa/model/player_line.dart';

class AppColors extends ThemeExtension<AppColors> {
  static const transparent = Colors.transparent;
  static const defaultTeamLogoColor = Color(0xFF1B8B4B);
  // Primary Kopa green (Græs), the same value as AppColors.primary.
  static const matchDetailsHeader = Color(0xFF00943C);

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  final Color pitch;
  final Color pitchStripe;
  final Color background;
  final Color surface;
  final Color primary;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;

  // Figma / brand colors
  final Color lightGrass;
  final Color offWhite;
  final Color white;
  final Color black;
  final Color grass;
  final Color dirt;
  final Color sky;
  final Color lightSky;
  final Color sunset;
  final Color sun;

  // Figma support colors and tints
  final Color grey2;
  final Color grey3;
  final Color grey4;
  final Color grey5;
  final Color grey7;
  final Color lightSky55;
  final Color lightSky65;
  final Color lightSky95;
  final Color lightGrass55;
  final Color lightGrass65;
  final Color lightGrass75;
  final Color lightGrass95;

  // Semantic colors
  final Color success;
  final Color warning;
  final Color error;

  const AppColors({
    this.pitch = const Color(0xFF106E35),
    this.pitchStripe = const Color(0xFF167E44),
    required this.background,
    required this.surface,
    required this.primary,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.lightGrass,
    required this.offWhite,
    required this.white,
    required this.black,
    required this.grass,
    required this.dirt,
    required this.sky,
    required this.lightSky,
    required this.sunset,
    required this.sun,
    required this.grey2,
    required this.grey3,
    required this.grey4,
    required this.grey5,
    required this.grey7,
    required this.lightSky55,
    required this.lightSky65,
    required this.lightSky95,
    required this.lightGrass55,
    required this.lightGrass65,
    required this.lightGrass75,
    required this.lightGrass95,
    required this.success,
    required this.warning,
    required this.error,
  });

  static const AppColors light = AppColors(
    background: Color(0xFFF1F3F2), // Neutral off-white page canvas
    surface: Color(0xFFFDFDFD), // Figma White
    primary: Color(0xFF00943C), // Græs / Grass
    divider: Color(0xFFB7B7B7), // Grey 3
    textPrimary: Color(0xFF140A05), // Ink
    textSecondary: Color(0xFF454B45), // Readable on white and off-white
    lightGrass: Color(0xFF9FFDCC),
    offWhite: Color(0xFFF1F3F2),
    white: Color(0xFFFDFDFD),
    // Kept for legacy overlays not present as a Figma token.
    black: Color(0xFF101010),
    grass: Color(0xFF00943C),
    dirt: Color(0xFF140A05),
    sky: Color(0xFF1975F2),
    lightSky: Color(0xFFA0EAFF),
    sunset: Color(0xFFFF9F1A),
    sun: Color(0xFFFFFF00),
    grey2: Color(0xFFECF8F0),
    grey3: Color(0xFFB7B7B7),
    grey4: Color(0xFF94A099),
    grey5: Color(0xFF6D7B77),
    grey7: Color(0xFF454B45),
    lightSky55: Color(0xFFEEFBFF),
    lightSky65: Color(0xFFD1F5FF),
    lightSky95: Color(0xFFA9ECFF),
    lightGrass55: Color(0xFFE7FFF2),
    lightGrass65: Color(0xFFE7FFF2),
    lightGrass75: Color(0xFFD9FEEB),
    lightGrass95: Color(0xFFBCFEDB),
    success: Color(0xFF00BF65),
    warning: Color(0xFFFF9F1A), // Figma has no warning token; use Solnedgang
    error: Color(0xFFED2415),
  );

  List<Color> get teamLogoPalette => const [
        defaultTeamLogoColor,
        Color(0xFF1257B5),
        Color(0xFFB51B10),
        Color(0xFFFF9F1A),
        Color(0xFFFFFF00),
        Color(0xFF140A05),
      ];

  /// The edge of a white shirt on the light page.
  Color get shirtEdge => const Color(0xFFC4CCC8);

  /// Text on a team's own colour: ink on yellow and orange, white on the rest.
  Color onTeamColor(Color color) =>
      color.computeLuminance() > .4 ? dirt : white;

  List<(Color, Color)> get teamBadgePalettes => [
        (sky, grass),
        (error, dirt),
        (sunset, sky),
        (const Color(0xFF7B3FB5), grass),
        (const Color(0xFF00838F), sunset),
        (const Color(0xFF455A64), error),
        (const Color(0xFF3949AB), const Color(0xFF00A86B)),
        (const Color(0xFFC2185B), sky),
      ];

  // Semantic pairs keep small labels readable without changing brand swatches.
  // The brand green is 3.9:1 on white, too light for small text; this one is
  // 6.1:1. Use `grass` for fills and `successForeground` for text.
  Color get successForeground => const Color(0xFF00702D);
  Color get successSurface => lightGrass55;
  Color get warningForeground => dirt;
  Color get warningSurface => const Color(0xFFFFE9CA);
  Color get errorForeground => const Color(0xFFB51B10);
  Color get errorSurface => const Color(0xFFFFEDEA);
  // Same 12% red as the rank chip on the In-form statistics tile.
  Color get errorTint =>
      Color.alphaBlend(error.withValues(alpha: .12), surface);
  Color get infoForeground => const Color(0xFF1257B5);
  Color get infoSurface => lightSky55;

  // Fills behind numbers and small facts, one hue per kind of fact.
  Color get tintBlue => const Color(0xFFDFE9FB);
  Color get tintGreen => const Color(0xFFD5F5E2);
  Color get tintOrange => const Color(0xFFFFE9CA);
  Color get tintPurple => const Color(0xFFECE4FB);
  Color get tintYellow => const Color(0xFFFFF8B0);
  Color get tintRed => const Color(0xFFFDE4E1);

  /// Votes in the statistics: bars, and numbers on [tintPurple].
  Color get votes => const Color(0xFF6A3FC0);
  Color get votesForeground => const Color(0xFF5A33A8);

  /// Numbers on [tintOrange].
  Color get orangeForeground => const Color(0xFF8F4700);

  /// Behind a selected filter, and the empty part of a bar.
  Color get track => const Color(0xFFE1E5E3);

  /// A switch that is off.
  Color get switchOff => const Color(0xFFC9D0CC);
  Color get cardYellow => const Color(0xFFF0D800);
  Color get cardRed => const Color(0xFFD22B2B);

  /// Goals against, and other neutral bars.
  Color get neutralBar => const Color(0xFF5B6864);

  /// The dot under a training in the week strip.
  Color get trainingDot => const Color(0xFF4A8DF0);

  /// The top card for a match and for a training.
  Color get matchSurface => lightGrass;
  Color get trainingSurface => lightSky65;

  /// Shadow under what floats above the page, such as the tab bar.
  Color get floatingShadow => const Color(0x1A101010);

  /// Shirt and circle colour of a player, with the text colour on top.
  (Color, Color) playerLine(PlayerLine line) => switch (line) {
        PlayerLine.goalkeeper => (sunset, dirt),
        PlayerLine.defence => (infoForeground, white),
        PlayerLine.midfield => (grass, white),
        PlayerLine.attack => (sun, dirt),
        PlayerLine.unknown => (track, dirt),
      };

  // Home hero card: the bright mint pitch with grass markings.
  Color get matchHeroSurface => lightGrass;
  Color get matchHeroMarking => grass.withValues(alpha: .32);

  /// Fill of a disabled button: darker than both the page and white cards, so
  /// the button keeps its shape.
  Color get disabledFill =>
      Color.alphaBlend(grey3.withValues(alpha: 0.4), background);

  @override
  AppColors copyWith({
    Color? pitch,
    Color? pitchStripe,
    Color? background,
    Color? surface,
    Color? primary,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? lightGrass,
    Color? offWhite,
    Color? white,
    Color? black,
    Color? grass,
    Color? dirt,
    Color? sky,
    Color? lightSky,
    Color? sunset,
    Color? sun,
    Color? grey2,
    Color? grey3,
    Color? grey4,
    Color? grey5,
    Color? grey7,
    Color? lightSky55,
    Color? lightSky65,
    Color? lightSky95,
    Color? lightGrass55,
    Color? lightGrass65,
    Color? lightGrass75,
    Color? lightGrass95,
    Color? success,
    Color? warning,
    Color? error,
  }) {
    return AppColors(
      pitch: pitch ?? this.pitch,
      pitchStripe: pitchStripe ?? this.pitchStripe,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      primary: primary ?? this.primary,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      lightGrass: lightGrass ?? this.lightGrass,
      offWhite: offWhite ?? this.offWhite,
      white: white ?? this.white,
      black: black ?? this.black,
      grass: grass ?? this.grass,
      dirt: dirt ?? this.dirt,
      sky: sky ?? this.sky,
      lightSky: lightSky ?? this.lightSky,
      sunset: sunset ?? this.sunset,
      sun: sun ?? this.sun,
      grey2: grey2 ?? this.grey2,
      grey3: grey3 ?? this.grey3,
      grey4: grey4 ?? this.grey4,
      grey5: grey5 ?? this.grey5,
      grey7: grey7 ?? this.grey7,
      lightSky55: lightSky55 ?? this.lightSky55,
      lightSky65: lightSky65 ?? this.lightSky65,
      lightSky95: lightSky95 ?? this.lightSky95,
      lightGrass55: lightGrass55 ?? this.lightGrass55,
      lightGrass65: lightGrass65 ?? this.lightGrass65,
      lightGrass75: lightGrass75 ?? this.lightGrass75,
      lightGrass95: lightGrass95 ?? this.lightGrass95,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return AppColors(
      pitch: Color.lerp(pitch, other.pitch, t)!,
      pitchStripe: Color.lerp(pitchStripe, other.pitchStripe, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      lightGrass: Color.lerp(lightGrass, other.lightGrass, t)!,
      offWhite: Color.lerp(offWhite, other.offWhite, t)!,
      white: Color.lerp(white, other.white, t)!,
      black: Color.lerp(black, other.black, t)!,
      grass: Color.lerp(grass, other.grass, t)!,
      dirt: Color.lerp(dirt, other.dirt, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      lightSky: Color.lerp(lightSky, other.lightSky, t)!,
      sunset: Color.lerp(sunset, other.sunset, t)!,
      sun: Color.lerp(sun, other.sun, t)!,
      grey2: Color.lerp(grey2, other.grey2, t)!,
      grey3: Color.lerp(grey3, other.grey3, t)!,
      grey4: Color.lerp(grey4, other.grey4, t)!,
      grey5: Color.lerp(grey5, other.grey5, t)!,
      grey7: Color.lerp(grey7, other.grey7, t)!,
      lightSky55: Color.lerp(lightSky55, other.lightSky55, t)!,
      lightSky65: Color.lerp(lightSky65, other.lightSky65, t)!,
      lightSky95: Color.lerp(lightSky95, other.lightSky95, t)!,
      lightGrass55: Color.lerp(lightGrass55, other.lightGrass55, t)!,
      lightGrass65: Color.lerp(lightGrass65, other.lightGrass65, t)!,
      lightGrass75: Color.lerp(lightGrass75, other.lightGrass75, t)!,
      lightGrass95: Color.lerp(lightGrass95, other.lightGrass95, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

/// Fixed brand colours (kopa_brand) of the Season Wrapped story and its
/// entry points. The story is a branded moment, so it ignores the app theme;
/// the deeper shades keep small text readable.
abstract final class WrappedPalette {
  static const jord = Color(0xFF2D1000);
  static const graes = Color(0xFF00943C);
  static const lysGraes = Color(0xFF9FFDCC);
  static const himmel = Color(0xFF1975F2);
  static const lysHimmel = Color(0xFFA0EAFF);
  static const sol = Color(0xFFFFFF00);
  static const solnedgang = Color(0xFFFF9F1A);
  static const offWhite = Color(0xFFF1F3F2);
  static const deepHimmel = Color(0xFF1257B5);
  static const deepGraes = Color(0xFF00702D);
  static const cream = Color(0xFFFFF0DB);
  static const night = Color(0xFF1E0A00);
  static const lanternRed = Color(0xFFE5372B);

  /// Losses in the form row: the app's red (AppColors.error).
  static const loss = Color(0xFFED2415);
  static const lanternGlow = Color(0x99E5372B);
  static const lanternGlowEnd = Color(0x00E5372B);
  static const lanternLight = Color(0xFFFFD0CC);
  static const lanternLabel = Color(0xFFFF8A80);
  static const muted = Color(0xFF3F4A46);
  static const textSecondary = Color(0xFF454B45);
  static const lightSkyText = Color(0xFFD1F5FF);
  static const mintText = Color(0xFFE7FFF2);
  static const warningText = Color(0xFFA85F00);
  static const inactive = Color(0xFFC9D2CD);
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
}
