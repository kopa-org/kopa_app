import 'dart:math' as math;

import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/app_colors.dart';

class TeamAvatar extends StatelessWidget {
  static final Map<String, Future<ColorScheme?>> _colorSchemeCache = {};

  final String teamName;
  final int teamId;
  final String? colorSourceUrl;
  final TeamLogoDesign? logoDesign;
  final double radius;

  const TeamAvatar({
    required this.teamName,
    required this.teamId,
    this.colorSourceUrl,
    this.logoDesign,
    this.radius = 24,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final seed = _stableSeed('$teamId:$teamName');
    final palettes = AppColors.of(context).teamBadgePalettes;
    final fallbackColors = palettes[seed % palettes.length];
    final normalizedUrl = colorSourceUrl?.trim();
    final initials = teamInitials(teamName);

    return Semantics(
      image: true,
      label: AppLocalizations.of(context)!.uiTeamBadge(teamName),
      child: FutureBuilder<ColorScheme?>(
        future:
            logoDesign != null || normalizedUrl == null || normalizedUrl.isEmpty
                ? null
                : _colorSchemeCache.putIfAbsent(
                    normalizedUrl,
                    () => _extractColorScheme(normalizedUrl),
                  ),
        builder: (context, snapshot) {
          final colorScheme = snapshot.data;
          final colors = logoDesign == null && colorScheme != null
              ? (colorScheme.primary, colorScheme.tertiary)
              : (
                  logoDesign?.color ?? fallbackColors.$1,
                  fallbackColors.$2,
                );

          return CustomPaint(
            size: Size.square(radius * 2),
            painter: _TeamBadgePainter(
              white: AppColors.of(context).white,
              shade: AppColors.of(context).dirt,
              primary: colors.$1,
              secondary: colors.$2,
              pattern: seed % 4,
              shape: logoDesign?.shape ?? TeamLogoShape.circle,
              logoPattern: logoDesign?.pattern,
            ),
            child: SizedBox.square(
              dimension: radius * 2,
              child: Center(
                child: Text(
                  initials.isEmpty ? '?' : initials,
                  style: appTextStyles.buttonTiny.copyWith(
                    color: AppColors.of(context).onTeamColor(colors.$1),
                    fontSize: radius * 0.72,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static Future<ColorScheme?> _extractColorScheme(String imageUrl) async {
    try {
      return await ColorScheme.fromImageProvider(
        provider: NetworkImage(imageUrl),
        brightness: Brightness.light,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      );
    } catch (_) {
      return null;
    }
  }
}

class TeamLogoShapeBorder extends ShapeBorder {
  final TeamLogoShape shape;

  const TeamLogoShapeBorder(this.shape);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return _logoPath(rect, shape);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return _logoPath(rect, shape);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) {
    return other is TeamLogoShapeBorder && other.shape == shape;
  }

  @override
  int get hashCode => shape.hashCode;
}

class _TeamBadgePainter extends CustomPainter {
  final Color white;

  /// Darkens the second half of a designed badge.
  final Color shade;
  final Color primary;
  final Color secondary;
  final int pattern;
  final TeamLogoShape shape;
  final TeamLogoPattern? logoPattern;

  const _TeamBadgePainter({
    required this.white,
    required this.shade,
    required this.primary,
    required this.secondary,
    required this.pattern,
    required this.shape,
    required this.logoPattern,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final center = bounds.center;
    final radius = size.shortestSide / 2;
    final logoPath = TeamLogoShapeBorder(shape).getOuterPath(bounds);

    canvas.save();
    canvas.clipPath(logoPath);

    final secondaryPaint = Paint()..color = secondary;
    final stripePaint = Paint()
      ..color = white.withValues(alpha: 0.34)
      ..strokeWidth = math.max(2, size.width * 0.14);

    if (logoPattern != null) {
      canvas.drawColor(primary, BlendMode.src);
      final half = Paint()..color = shade.withValues(alpha: .38);
      switch (logoPattern!) {
        case TeamLogoPattern.solid:
          break;
        case TeamLogoPattern.verticalSplit:
          canvas.drawRect(
            Rect.fromLTRB(size.width / 2, 0, size.width, size.height),
            half,
          );
        case TeamLogoPattern.horizontalSplit:
          canvas.drawRect(
            Rect.fromLTRB(0, size.height / 2, size.width, size.height),
            half,
          );
        case TeamLogoPattern.gradient:
          canvas.drawRect(
            bounds,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  shade.withValues(alpha: 0),
                  shade.withValues(alpha: .6),
                ],
              ).createShader(bounds),
          );
      }
    } else {
      canvas.drawColor(primary, BlendMode.src);
      switch (pattern) {
        case 0:
          canvas.drawRect(
            Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height),
            secondaryPaint,
          );
          canvas.drawLine(
            Offset(size.width / 2, 0),
            Offset(size.width / 2, size.height),
            stripePaint,
          );
        case 1:
          canvas.drawPath(
            Path()
              ..moveTo(0, size.height)
              ..lineTo(size.width, 0)
              ..lineTo(size.width, size.height)
              ..close(),
            secondaryPaint,
          );
          canvas.drawLine(
            Offset(0, size.height),
            Offset(size.width, 0),
            stripePaint,
          );
        case 2:
          canvas.drawRect(
            Rect.fromLTWH(0, size.height / 2, size.width, size.height / 2),
            secondaryPaint,
          );
          canvas.drawLine(
            Offset(0, size.height / 2),
            Offset(size.width, size.height / 2),
            stripePaint,
          );
        case 3:
          canvas.drawCircle(center, radius * 0.62, secondaryPaint);
          canvas.drawCircle(
            center,
            radius * 0.69,
            Paint()
              ..color = white.withValues(alpha: 0.34)
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(2, size.width * 0.1),
          );
      }
    }

    canvas.restore();
    canvas.drawPath(
      logoPath,
      Paint()
        ..color = white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _TeamBadgePainter oldDelegate) =>
      oldDelegate.white != white ||
      oldDelegate.shade != shade ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.pattern != pattern ||
      oldDelegate.shape != shape ||
      oldDelegate.logoPattern != logoPattern;
}

/// The badge's outline, drawn on a 28 px grid.
Path _logoPath(Rect bounds, TeamLogoShape shape) {
  final path = switch (shape) {
    TeamLogoShape.circle => Path()..addOval(const Rect.fromLTWH(0, 0, 28, 28)),
    TeamLogoShape.square => Path()..addRect(const Rect.fromLTRB(1, 1, 27, 27)),
    TeamLogoShape.shield => Path()
      ..moveTo(1, 1)
      ..lineTo(27, 1)
      ..lineTo(27, 15)
      ..cubicTo(27, 22, 20, 26, 14, 28)
      ..cubicTo(8, 26, 1, 22, 1, 15)
      ..close(),
    TeamLogoShape.rounded => Path()
      ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTRB(1, 1, 27, 27),
        const Radius.circular(6),
      )),
  };
  final scale = bounds.shortestSide / 28;
  return path
      .transform(Matrix4.diagonal3Values(scale, scale, 1).storage)
      .shift(bounds.topLeft);
}

int _stableSeed(String value) {
  var hash = 0x811C9DC5;
  for (final codeUnit in value.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0x7FFFFFFF;
  }
  return hash;
}

/// First letter of the first word plus the team number when there is one
/// ("Skjold 7" and "Skjold (7)" -> "S7"); otherwise the first letters of the
/// first two words. Brackets and other symbols are ignored.
String teamInitials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .map((word) =>
          word.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), ''))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return '';

  final first = words.first[0].toUpperCase();
  final number = words.skip(1).lastWhere(
        (word) => RegExp(r'^\d+$').hasMatch(word),
        orElse: () => '',
      );
  if (number.isNotEmpty) return '$first$number';
  if (words.length == 1) return first;
  return '$first${words[1][0].toUpperCase()}';
}
