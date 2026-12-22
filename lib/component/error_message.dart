import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// Shown in place of content that could not be loaded. Pass [onRetry] so
/// people can try again without leaving the page.
class ErrorMessage extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorMessage({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final onRetry = this.onRetry;

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.md, 40, Spacing.md, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              style: styles.body.copyWith(
                color: AppColors.of(context).errorForeground,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: Spacing.md),
              Button(
                buttonText: AppLocalizations.of(context)!.uiDbuRetry,
                variant: ButtonVariant.secondary,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
