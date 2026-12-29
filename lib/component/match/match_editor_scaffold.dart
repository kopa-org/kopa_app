import 'package:flutter/material.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A page for changing something about a match: close in the corner, the
/// title in the middle, and saving in a panel at the bottom.
class MatchEditorScaffold extends StatelessWidget {
  final String title;
  final VoidCallback? onClose;
  final Widget body;

  /// In the panel, above each other.
  final List<Widget> panel;

  const MatchEditorScaffold({
    super.key,
    required this.title,
    required this.onClose,
    required this.body,
    required this.panel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Scaffold(
      backgroundColor: colors.background,
      // Here, and not in the body, so that a message on Android comes above
      // the buttons and does not cover them.
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: colors.floatingShadow,
              blurRadius: 18,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 20),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: panel,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 4,
              16,
              8,
            ),
            child: Row(
              children: [
                RoundIconButton(
                  key: const ValueKey('match-editor-close'),
                  icon: KopaIcons.close,
                  label: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: onClose,
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: styles.sectionHeader,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
