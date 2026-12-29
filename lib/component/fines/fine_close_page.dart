import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Opens [page] over the whole app, tab bar included.
Future<T?> openFinePage<T>(BuildContext context, Widget page) =>
    Navigator.of(context, rootNavigator: true).push<T>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => page),
    );

/// A page with a close button, a big title and, at the bottom, the button
/// that finishes it. The fine box's own pages all look like this.
class FineClosePage extends StatelessWidget {
  final String title;
  final String? intro;

  /// Next to the close button, e.g. "Ny bødetype".
  final Widget? trailing;
  final Widget child;

  /// Stays at the bottom, above the keyboard.
  final Widget? bottom;

  /// Keeps the title in place while the content scrolls under it.
  final bool pinTitle;
  final double titleGap;
  final ScrollController? controller;

  const FineClosePage({
    super.key,
    required this.title,
    required this.child,
    this.intro,
    this.trailing,
    this.bottom,
    this.pinTitle = false,
    this.titleGap = 24,
    this.controller,
  });

  /// Room the bottom button takes, for scrolling content clear of it.
  static const bottomClearance = 116.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final intro = this.intro;
    final bottom = this.bottom;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RoundIconButton(
              key: const ValueKey('fine-page-close'),
              icon: KopaIcons.close,
              label: AppLocalizations.of(context)!.fineDetailClose,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            if (trailing != null) Flexible(child: trailing!),
          ],
        ),
        SizedBox(height: pinTitle ? 20 : titleGap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: styles.h2.copyWith(
                fontSize: 32,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: colors.dirt,
              ),
            ),
          ),
        ),
        if (intro != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              intro,
              style: styles.body.copyWith(
                fontSize: 16,
                height: 1.45,
                letterSpacing: 0,
                color: colors.textSecondary,
              ),
            ),
          ),
        SizedBox(height: pinTitle ? 20 : titleGap),
      ],
    );

    return PageScaffold(
      title: title,
      showTopBar: false,
      useBottomSafeArea: false,
      backgroundColor: colors.background,
      body: Builder(builder: (context) {
        final safeBottom = MediaQuery.paddingOf(context).bottom;
        final scroll = SingleChildScrollView(
          controller: controller,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            16,
            pinTitle ? 0 : 5,
            16,
            bottom == null ? safeBottom + 32 : bottomClearance + safeBottom,
          ),
          child: pinTitle
              ? child
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, child],
                ),
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            if (pinTitle)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 5, 16, 0),
                    child: header,
                  ),
                  Expanded(child: scroll),
                ],
              )
            else
              scroll,
            if (bottom != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, .34],
                      colors: [
                        colors.background.withValues(alpha: 0),
                        colors.background,
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      28,
                      16,
                      safeBottom > 16 ? safeBottom : 16,
                    ),
                    child: bottom,
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

/// The 56 px button at the bottom of a [FineClosePage].
class FinePageButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool loading;

  /// White instead of green, for the way back.
  final bool secondary;

  const FinePageButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.loading = false,
    this.secondary = false,
  });

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Button(
          buttonText: text,
          onPressed: onPressed ?? () {},
          enabled: onPressed != null,
          loading: loading,
          width: double.infinity,
          variant: secondary ? ButtonVariant.secondary : ButtonVariant.primary,
        ),
      );
}
