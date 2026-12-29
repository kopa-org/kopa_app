import 'package:flutter/material.dart';
import 'package:kopa/component/fines/fine_close_page.dart';
import 'package:kopa/component/fines/rise_in.dart';
import 'package:kopa/helpers/mobile_pay_box_link.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

/// Where the players' MobilePay payments go.
class MobilePayLinkPage extends StatefulWidget {
  final String? initialValue;
  final Future<bool> Function(String boxId) saveBox;

  const MobilePayLinkPage({
    super.key,
    this.initialValue,
    this.saveBox = FinesRepository.updateMobilePayBoxId,
  });

  @override
  State<MobilePayLinkPage> createState() => _MobilePayLinkPageState();
}

class _MobilePayLinkPageState extends State<MobilePayLinkPage> {
  late final _controller = TextEditingController(
    text: MobilePayBoxLink.webUri(widget.initialValue ?? '')?.toString() ??
        widget.initialValue ??
        '',
  );
  late final _savedBoxId = MobilePayBoxLink.boxId(widget.initialValue ?? '');
  bool _saving = false;
  bool _saved = false;
  bool _failed = false;

  String get _text => _controller.text.trim();
  String? get _boxId => MobilePayBoxLink.boxId(_text);
  bool get _canSave => _boxId != null && _boxId != _savedBoxId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final boxId = _boxId;
    if (boxId == null || _saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.saveBox(boxId);
      AppAnalytics.logEvent('fine_mobile_pay_link_saved');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  /// What is wrong with the link, or null.
  String? _error(AppLocalizations l10n) {
    if (_failed) return l10n.fineLinkSaveFailed;
    if (_text.isEmpty || _boxId != null) return null;
    final host = Uri.tryParse(_text)?.host ?? '';
    // From MobilePay, but not a link to a Box, or the short Box number.
    final almost = host.endsWith('mobilepay.dk') || !_text.contains('.');
    return almost ? l10n.mobilePayBoxInvalid : l10n.fineLinkWrongHost;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final error = _error(l10n);
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: side,
        );

    return FineClosePage(
      title: l10n.fineLinkTitle,
      intro: l10n.fineLinkIntro,
      titleGap: 28,
      bottom: _saved
          ? _Saved(onDone: () => Navigator.of(context).pop(true))
          : FinePageButton(
              key: const ValueKey('save-mobile-pay-link'),
              text: l10n.fineLinkSave,
              loading: _saving,
              onPressed: _canSave ? _save : null,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.fineLinkLabel,
              style: styles.bodyBold.copyWith(
                fontSize: 14,
                height: 1.2,
                letterSpacing: 0,
                fontWeight: FontWeight.w700,
                color: colors.dirt,
              ),
            ),
          ),
          Semantics(
            label: l10n.fineLinkLabel,
            child: TextField(
              key: const ValueKey('mobile-pay-link'),
              controller: _controller,
              enabled: !_saving,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() => _saved = _failed = false),
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              style: styles.bodyBold.copyWith(
                fontSize: 16,
                letterSpacing: 0,
                fontWeight: FontWeight.w600,
                color: colors.dirt,
              ),
              decoration: InputDecoration(
                hintText: l10n.fineLinkHint,
                hintStyle: styles.body.copyWith(
                  fontSize: 16,
                  letterSpacing: 0,
                  color: colors.textSecondary,
                ),
                filled: true,
                fillColor: colors.surface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
                border: border(),
                enabledBorder: border(),
                disabledBorder: border(),
                focusedBorder: border(BorderSide(color: colors.dirt, width: 2)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              liveRegion: error != null,
              child: Text(
                error ?? l10n.fineLinkHelp,
                style: styles.body.copyWith(
                  fontSize: 14,
                  height: 1.4,
                  letterSpacing: 0,
                  color: error == null
                      ? colors.textSecondary
                      : colors.errorForeground,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Saved extends StatelessWidget {
  final VoidCallback onDone;

  const _Saved({required this.onDone});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RiseIn(
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Column(
              spacing: 6,
              children: [
                Text(l10n.fineLinkSaved, style: styles.sectionHeader),
                Text(
                  l10n.fineLinkSavedBody,
                  textAlign: TextAlign.center,
                  style: styles.body.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    letterSpacing: 0,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        FinePageButton(text: l10n.fineLinkBack, onPressed: onDone),
      ],
    );
  }
}
