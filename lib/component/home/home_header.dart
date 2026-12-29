import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';
import 'package:kopa/theme/spacing.dart';

/// Kopa's logo, the calendar and the way to your own profile.
class HomeHeader extends StatelessWidget {
  final UserDetails user;
  final int pendingJoinRequests;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenProfile;

  const HomeHeader({
    super.key,
    required this.user,
    required this.pendingJoinRequests,
    required this.onOpenCalendar,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: Spacing.md, right: 10),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/logos/logomark_outline_foreground.svg',
            height: 32,
            colorFilter: ColorFilter.mode(colors.grass, BlendMode.srcIn),
            excludeFromSemantics: true,
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(
              'Kopa',
              textScaler: TextScaler.noScaling,
              style: sizedText(context, 26, FontWeight.w800,
                  spacing: -.8, color: colors.grass),
            ),
          ),
          IconButton(
            tooltip: l10n.uiCalendar,
            onPressed: onOpenCalendar,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: const KopaIcon(KopaIcons.calendar, size: 24),
          ),
          IconButton(
            key: const ValueKey('home-profile-button'),
            tooltip: pendingJoinRequests > 0
                ? l10n.homeProfilePendingRequests(pendingJoinRequests)
                : l10n.uiProfile,
            onPressed: onOpenProfile,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            // The tooltip says it all; the initials would only be noise.
            icon: ExcludeSemantics(
              child: Badge(
                isLabelVisible: pendingJoinRequests > 0,
                backgroundColor: colors.sunset,
                textColor: colors.dirt,
                label: Text(
                  pendingJoinRequests > 9 ? '9+' : '$pendingJoinRequests',
                  key: const ValueKey('home-profile-badge'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                child: PlayerCircle.forName(
                  user.name,
                  position: user.position,
                  size: 36,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
