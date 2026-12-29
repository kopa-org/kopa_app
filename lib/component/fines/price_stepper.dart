import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The price of a fine: 5 kroner up or down, or tap the number and type it.
class PriceStepper extends StatefulWidget {
  final int amount;
  final ValueChanged<int> onChanged;

  const PriceStepper({
    super.key,
    required this.amount,
    required this.onChanged,
  });

  static const step = 5;

  /// Where the buttons stop. Typing goes from 1 to 9999.
  static const min = 5;
  static const max = 1000;

  @override
  State<PriceStepper> createState() => _PriceStepperState();
}

class _PriceStepperState extends State<PriceStepper> {
  late final _controller = TextEditingController(text: '${widget.amount}');
  late final _focus = FocusNode()..addListener(_onFocusChange);

  @override
  void didUpdateWidget(PriceStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    // While typing, the text is the player's own.
    if (int.tryParse(_controller.text) != widget.amount && !_focus.hasFocus) {
      _controller.text = '${widget.amount}';
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    // An empty or zero price goes back to the last real one.
    if (!_focus.hasFocus) _controller.text = '${widget.amount}';
  }

  void _step(int amount) {
    _focus.unfocus();
    _controller.text = '$amount';
    widget.onChanged(amount);
  }

  void _onTyped(String text) {
    final amount = int.tryParse(text);
    if (amount != null && amount > 0) widget.onChanged(amount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final amount = widget.amount;
    final style = styles.h3.copyWith(
      fontSize: 24,
      height: 1.1,
      fontWeight: FontWeight.w800,
      letterSpacing: -.8,
      color: colors.dirt,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        RoundIconButton(
          icon: KopaIcons.minus,
          label: l10n.finePriceLess,
          background: colors.background,
          onPressed: amount <= PriceStepper.min
              ? null
              : () => _step(
                    math.max(PriceStepper.min, amount - PriceStepper.step),
                  ),
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 92, minHeight: 48),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // The field inside says what it is.
              excludeFromSemantics: true,
              onTap: _focus.requestFocus,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IntrinsicWidth(
                      child: Semantics(
                        container: true,
                        label: l10n.fineTypePrice,
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          style: style,
                          textAlign: TextAlign.end,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          onTapOutside: (_) => _focus.unfocus(),
                          onChanged: _onTyped,
                          decoration: const InputDecoration(
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 11),
                          ),
                        ),
                      ),
                    ),
                    ExcludeSemantics(child: Text(' kr.', style: style)),
                  ],
                ),
              ),
            ),
          ),
        ),
        RoundIconButton(
          icon: KopaIcons.plus,
          label: l10n.finePriceMore,
          background: colors.background,
          onPressed: amount >= PriceStepper.max
              ? null
              : () => _step(
                    math.min(PriceStepper.max, amount + PriceStepper.step),
                  ),
        ),
      ],
    );
  }
}
