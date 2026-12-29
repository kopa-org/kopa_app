import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The question a step asks, with a line of help below.
class StepHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const StepHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: styles.h3.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            subtitle,
            style: styles.body.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The white strip over the players: how far they are, and "Fortryd".
class StatusCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onUndo;

  const StatusCard({super.key, required this.child, required this.onUndo});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final undo = TextButton.icon(
      onPressed: onUndo,
      style: TextButton.styleFrom(
        backgroundColor: colors.background,
        foregroundColor: colors.dirt,
        disabledForegroundColor: colors.textSecondary,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
        textStyle: styles.bodyBold.copyWith(fontSize: 14, letterSpacing: 0),
      ),
      icon: const KopaIcon(KopaIcons.undo, size: 18),
      label: Text(AppLocalizations.of(context)!.afterMatchUndo),
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [child, undo],
              )
            : Row(
                spacing: 12,
                children: [Expanded(child: child), undo],
              ),
      ),
    );
  }
}

/// A step: its content scrolls, its buttons stay at the bottom.
class StepLayout extends StatelessWidget {
  final List<Widget> children;
  final String? error;
  final List<Widget> actions;

  const StepLayout({
    super.key,
    required this.children,
    required this.actions,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: children,
            ),
          ),
        ),
        if (error != null) StepError(error),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: actions,
          ),
        ),
      ],
    );
  }
}

class StepError extends StatelessWidget {
  final String message;

  const StepError(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: styles.body3.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.of(context).errorForeground,
          ),
        ),
      ),
    );
  }
}

/// Gives a button the 56 px the flow uses, and more when the text needs it.
class TallAction extends StatelessWidget {
  final Widget child;

  const TallAction({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: child,
      );
}
