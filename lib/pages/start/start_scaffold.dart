import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/motion/rise.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/pages/start/start_step.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// One screen of the start flow: a top bar, the stage with your shirt, a
/// title with [children] under it, and [actions] that stay above the
/// keyboard.
class StartScaffold extends StatelessWidget {
  final StartStep step;
  final StartShirt shirt;
  final String title;

  /// Under the title, 18 px and grey.
  final String? text;
  final List<Widget> children;

  /// Buttons at the bottom, 10 px apart. While the keyboard is up only the
  /// first one shows.
  final List<Widget> actions;

  /// 0 to 1; no bar when null.
  final double? progress;

  /// No back button when null.
  final VoidCallback? onBack;

  /// Said by screen readers instead of "Back", when it does more than that.
  final String? backLabel;

  const StartScaffold({
    super.key,
    required this.step,
    required this.shirt,
    required this.title,
    this.text,
    this.children = const [],
    this.actions = const [],
    this.progress,
    this.onBack,
    this.backLabel,
  });

  static const _maxWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final media = MediaQuery.of(context);
    final typing = media.viewInsets.bottom > 0;
    // Short phones get a smaller stage so the page fits without scrolling.
    final fit = media.size.height < 740 ? .72 : 1.0;
    final docked = step.docked || typing;
    final contentTop = docked
        ? StartStep.search.content - StartStage.topInDesign
        : (step.content - StartStage.topInDesign) * fit;
    final text = this.text;
    final shownActions = typing ? actions.take(1).toList() : actions;

    final titleSize = switch (step) {
      StartStep.welcome => (52.0, -2.0, 1.0),
      StartStep.invited => (44.0, -1.6, 1.02),
      StartStep.waiting || StartStep.joined || StartStep.share => (
          40.0,
          -1.4,
          1.04
        ),
      _ => (34.0, -1.1, 1.08),
    };
    // The hero screens let the shirts land first.
    final late = step.showsLogo;
    Duration delay(int early, int afterShirts) =>
        Duration(milliseconds: late ? afterShirts : early);

    final content = Column(
      key: ValueKey(step),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Rise(
          delay: delay(80, 260),
          child: AnimatedContainer(
            duration: StartStage.motion(context, 300),
            curve: settleCurve,
            constraints: BoxConstraints(minHeight: docked ? 74 : 0),
            // Room for the small shirt in the corner.
            padding: EdgeInsets.only(right: docked ? 104 : 0),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: styles.h2.copyWith(
                  fontSize: titleSize.$1,
                  letterSpacing: titleSize.$2,
                  height: titleSize.$3,
                  fontWeight: FontWeight.w800,
                  color: colors.dirt,
                ),
              ),
            ),
          ),
        ),
        if (text != null) ...[
          const SizedBox(height: 20),
          Rise(
            delay: delay(140, 320),
            child: Text(
              text,
              style: styles.body.copyWith(
                fontSize: 18,
                height: 1.45,
                letterSpacing: 0,
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
        for (final (index, child) in children.indexed) ...[
          const SizedBox(height: 20),
          Rise(delay: delay(140 + 60 * index, 380), child: child),
        ],
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.transparent,
        systemNavigationBarColor: colors.background,
      ),
      child: Scaffold(
        backgroundColor: colors.background,
        // The iPhone keyboard has no key that closes it, and the buttons after
        // the first are hidden until it is gone.
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: step.showsLogo
                        ? const Center(child: StartLogo())
                        : _TopBar(
                            progress: progress,
                            onBack: onBack,
                            backLabel: backLabel,
                          ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: StartStage(
                            step: step,
                            shirt: shirt,
                            fit: fit,
                            docked: docked,
                          ),
                        ),
                        AnimatedPadding(
                          duration: StartStage.motion(context, 300),
                          curve: settleCurve,
                          padding: EdgeInsets.fromLTRB(20, contentTop, 20, 16),
                          child: Center(
                            heightFactor: 1,
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: _maxWidth),
                              child: content,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (shownActions.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      // 32 px from the bottom edge, counting the home indicator.
                      typing
                          ? 12
                          : (32 - media.padding.bottom)
                              .clamp(12, 32)
                              .toDouble(),
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _maxWidth),
                        child: Rise(
                          key: ValueKey((step, 'actions')),
                          delay: delay(260, 440),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 10,
                            children: shownActions,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The hand and the word Kopa next to each other.
class StartLogo extends StatelessWidget {
  const StartLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final green =
        ColorFilter.mode(AppColors.of(context).primary, BlendMode.srcIn);
    return Semantics(
      label: 'Kopa',
      image: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          SvgPicture.asset(
            'assets/logos/logomark_outline_foreground.svg',
            height: 38,
            colorFilter: green,
          ),
          SvgPicture.asset(
            'assets/logos/Logo.svg',
            height: 30,
            colorFilter: green,
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final double? progress;
  final VoidCallback? onBack;
  final String? backLabel;

  const _TopBar({
    required this.progress,
    required this.onBack,
    required this.backLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    final progress = this.progress;

    return Row(
      spacing: 16,
      children: [
        if (onBack != null)
          RoundIconButton(
            key: const ValueKey('start-back'),
            icon: KopaIcons.chevronLeft,
            label: backLabel ?? l10n.uiBack,
            onPressed: onBack,
          )
        else
          const SizedBox(width: 48),
        if (progress != null) ...[
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: StartStage.motion(context, 600),
              curve: settleCurve,
              builder: (context, value, _) => Semantics(
                label: l10n.startProgress,
                value: '${(progress * 100).round()} %',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 6,
                    child: ColoredBox(
                      color: colors.disabledFill,
                      child: FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: value.clamp(0, 1),
                        child: ColoredBox(color: colors.grass),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ],
    );
  }
}
