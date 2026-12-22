import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// How a response reads at a glance: green for in, red for out, amber while
/// something is still open, grey for a decision that went against the player.
enum AttendanceResponseTone { positive, waiting, neutral, negative }

/// The player's current answer as a pill; tapping it opens a sheet to change
/// the answer.
class AttendanceResponseDropdown extends StatelessWidget {
  /// Which of the sheet's two answers is the current one.
  final bool currentResponse;
  final bool isSaving;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final Key? statusKey;
  final AlignmentGeometry alignment;

  /// The pill's text. Defaults to "going" or "declined".
  final String? statusLabel;

  /// The pill's colour. Defaults to green for going and red for declined.
  final AttendanceResponseTone? tone;

  /// The coach picks the team, so the choices are being available or
  /// withdrawing, not signing up.
  final bool coachPicks;

  const AttendanceResponseDropdown({
    super.key,
    required this.currentResponse,
    required this.isSaving,
    required this.onAccept,
    required this.onDecline,
    this.statusKey,
    this.alignment = Alignment.centerLeft,
    this.statusLabel,
    this.tone,
    this.coachPicks = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final tone = this.tone ??
        (currentResponse
            ? AttendanceResponseTone.positive
            : AttendanceResponseTone.negative);
    final statusColor = switch (tone) {
      AttendanceResponseTone.positive => colors.grass,
      AttendanceResponseTone.waiting => colors.warningForeground,
      AttendanceResponseTone.neutral => colors.textSecondary,
      AttendanceResponseTone.negative => colors.error,
    };
    final statusIcon = switch (tone) {
      AttendanceResponseTone.positive => Icons.check,
      AttendanceResponseTone.waiting => Icons.schedule,
      AttendanceResponseTone.neutral => Icons.remove_circle_outline,
      AttendanceResponseTone.negative => Icons.close,
    };

    Future<void> changeResponse() async {
      if (isSaving) return;
      final response = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: AppColors.transparent,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _AttendanceResponseSheet(
          currentResponse: currentResponse,
          colors: colors,
          styles: styles,
          l10n: l10n,
          yesLabel: !coachPicks
              ? l10n.homeAttendanceYes
              : currentResponse
                  ? l10n.matchRsvpAvailableOption
                  : l10n.matchSquadUndoWithdraw,
          noLabel: coachPicks ? l10n.matchSquadWithdraw : l10n.homeAttendanceNo,
        ),
      );
      if (!context.mounted || response == null || response == currentResponse) {
        return;
      }
      response ? onAccept() : onDecline();
    }

    return Align(
      alignment: alignment,
      child: Semantics(
        button: true,
        label: l10n.homeAttendanceChange,
        child: Material(
          color: statusColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
          child: InkWell(
            key: statusKey,
            onTap: isSaving ? null : changeResponse,
            borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 18, color: statusColor),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isSaving
                          ? l10n.homeAttendanceSaving
                          : statusLabel ??
                              (currentResponse
                                  ? l10n.homeAttendanceGoing
                                  : l10n.homeAttendanceDeclined),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.body3.copyWith(
                          color: statusColor, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.keyboard_arrow_down, size: 20, color: statusColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AttendanceResponseSheet extends StatelessWidget {
  final bool currentResponse;
  final AppColors colors;
  final AppTextStyles styles;
  final AppLocalizations l10n;
  final String yesLabel;
  final String noLabel;

  const _AttendanceResponseSheet({
    required this.currentResponse,
    required this.colors,
    required this.styles,
    required this.l10n,
    required this.yesLabel,
    required this.noLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.md,
            12,
            Spacing.md,
            Spacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.grey4,
                    borderRadius: BorderRadius.circular(
                      Spacing.borderRadiusFull,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Spacing.md),
              Text(l10n.homeAttendanceChange, style: styles.sectionHeader),
              const SizedBox(height: Spacing.sm),
              _AttendanceResponseOption(
                key: const ValueKey('attendance_response_yes'),
                label: yesLabel,
                icon: Icons.how_to_reg,
                color: colors.grass,
                selected: currentResponse,
                onTap: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: Spacing.sm),
              _AttendanceResponseOption(
                key: const ValueKey('attendance_response_no'),
                label: noLabel,
                icon: Icons.close,
                color: colors.error,
                selected: !currentResponse,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceResponseOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _AttendanceResponseOption({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? color.withValues(alpha: 0.10) : colors.offWhite,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: 14,
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: Text(
                    label,
                    style: styles.bodyBold.copyWith(color: colors.dirt),
                  ),
                ),
                if (selected) Icon(Icons.check, color: color, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
