import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/adaptive/kopa_loader.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

enum StartButtonKind { primary, secondary, plain }

/// The 56 px pill at the bottom of the start screens. While [loading] the
/// walking hand takes the place of the label.
class StartButton extends StatelessWidget {
  final String label;

  /// Greyed out when null.
  final VoidCallback? onPressed;
  final bool loading;
  final KopaIcons? icon;
  final StartButtonKind kind;

  const StartButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.kind = StartButtonKind.primary,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (fill, text) = switch (kind) {
      StartButtonKind.primary => (colors.grass, colors.white),
      StartButtonKind.secondary => (colors.surface, colors.dirt),
      StartButtonKind.plain => (AppColors.transparent, colors.dirt),
    };
    final plain = kind == StartButtonKind.plain;
    final icon = this.icon;

    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: text,
        // A working button keeps its colour; only an unusable one is grey.
        disabledBackgroundColor: loading || plain ? fill : colors.disabledFill,
        disabledForegroundColor: loading ? text : colors.textSecondary,
        minimumSize: Size.fromHeight(plain ? 48 : 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        elevation: 0,
        shape: const StadiumBorder(),
        textStyle: styles.button.copyWith(
          fontSize: plain ? 16 : 18,
          height: 1.2,
          letterSpacing: 0,
        ),
      ),
      child: loading
          ? Semantics(
              label: label,
              child: KopaLoader(height: 41, fill: fill, line: text),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                if (icon != null) KopaIcon(icon, size: 22),
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}

/// A 56 px white field with its label above it.
class StartField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool autocorrect;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final TapRegionCallback? onTapOutside;
  final List<TextInputFormatter>? formatters;
  final Widget? prefix;
  final Widget? suffix;

  /// Leaves the label to screen readers, for a search field.
  final bool hideLabel;

  const StartField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.autocorrect = true,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.onTapOutside,
    this.formatters,
    this.prefix,
    this.suffix,
    this.hideLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final text = styles.subtitle1.copyWith(
      height: 1.25,
      letterSpacing: 0,
      color: colors.dirt,
    );
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: side,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!hideLabel) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: styles.bodyBold.copyWith(
                  fontSize: 14,
                  height: 1.2,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            autofillHints: autofillHints,
            autocorrect: autocorrect,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            onTapOutside: onTapOutside,
            validator: validator,
            inputFormatters: formatters,
            style: text,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: text.copyWith(color: colors.grey5),
              errorMaxLines: 3,
              errorStyle: styles.bodyBold.copyWith(
                fontSize: 14,
                height: 1.3,
                letterSpacing: 0,
                color: colors.errorForeground,
              ),
              filled: true,
              fillColor: colors.surface,
              constraints: const BoxConstraints(minHeight: 56),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              prefixIcon: prefix == null
                  ? null
                  : Center(widthFactor: 1, heightFactor: 1, child: prefix),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 50, minHeight: 56),
              suffixIcon: suffix == null
                  ? null
                  : Center(widthFactor: 1, heightFactor: 1, child: suffix),
              suffixIconConstraints:
                  const BoxConstraints(minWidth: 52, minHeight: 56),
              border: border(),
              enabledBorder: border(),
              disabledBorder: border(),
              focusedBorder: border(BorderSide(color: colors.dirt, width: 2)),
              errorBorder:
                  border(BorderSide(color: colors.errorForeground, width: 2)),
              focusedErrorBorder:
                  border(BorderSide(color: colors.errorForeground, width: 2)),
            ),
          ),
        ),
      ],
    );
  }
}

/// A password with an eye that shows what is typed.
class StartPasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final Iterable<String> autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;

  const StartPasswordField({
    super.key,
    required this.label,
    required this.controller,
    required this.autofillHints,
    this.textInputAction = TextInputAction.done,
    this.onChanged,
    this.onSubmitted,
    this.validator,
  });

  @override
  State<StartPasswordField> createState() => _StartPasswordFieldState();
}

class _StartPasswordFieldState extends State<StartPasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    return StartField(
      label: widget.label,
      controller: widget.controller,
      obscure: !_shown,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      validator: widget.validator,
      suffix: IconButton(
        tooltip: _shown ? l10n.startHidePassword : l10n.startShowPassword,
        onPressed: () => setState(() => _shown = !_shown),
        style: IconButton.styleFrom(fixedSize: const Size.square(48)),
        icon: KopaIcon(
          KopaIcons.eye,
          size: 22,
          color: _shown ? colors.successForeground : colors.textSecondary,
        ),
      ),
    );
  }
}

/// Shakes its child sideways each time [count] grows: "that was wrong".
class Shake extends StatefulWidget {
  final int count;
  final Widget child;

  const Shake({super.key, required this.count, required this.child});

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Transform.translate(
            offset: Offset(-9 * math.sin(t * math.pi * 5) * (1 - t), 0),
            child: child,
          );
        },
        child: widget.child,
      );
}

/// A white card to tap: an optional picture, a title with a line under it and
/// an arrow.
class StartCard extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? text;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// The two big choices: more air and a bigger title.
  final bool large;
  final double titleSize;

  /// A green ring around the chosen one.
  final bool selected;

  const StartCard({
    super.key,
    this.leading,
    required this.title,
    this.text,
    this.trailing = const KopaIcon(KopaIcons.chevronRight, size: 22),
    required this.onTap,
    this.large = false,
    this.titleSize = 16,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final text = this.text;
    final size = large ? 20.0 : titleSize;

    return Semantics(
      button: true,
      selected: selected ? true : null,
      child: KopaCard(
        borderRadius: large ? 20 : 16,
        padding: large
            ? const EdgeInsets.all(20)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        borderSide: selected
            ? BorderSide(color: colors.grass, width: 2)
            : BorderSide.none,
        onTap: onTap,
        child: Row(
          spacing: large ? 12 : 14,
          children: [
            if (leading != null) leading!,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: large ? 4 : 2,
                children: [
                  Text(
                    title,
                    style: styles.sectionHeader.copyWith(
                      fontSize: size,
                      height: 1.2,
                      letterSpacing: large ? -.5 : 0,
                      color: colors.dirt,
                    ),
                  ),
                  if (text != null && text.isNotEmpty)
                    Text(
                      text,
                      style: styles.body.copyWith(
                        fontSize: large ? 16 : 14,
                        height: 1.4,
                        letterSpacing: 0,
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
