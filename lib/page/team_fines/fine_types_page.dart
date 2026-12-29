import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/fines/fine_close_page.dart';
import 'package:kopa/component/fines/price_stepper.dart';
import 'package:kopa/component/fines/rise_in.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/cubits/fine_types_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

/// The team's fines and what they cost.
class FineTypesPage extends StatefulWidget {
  /// Starts with the form for a new one open.
  final bool startAdding;

  /// Only for tests.
  final FineTypesCubit Function(void Function(FineTypesError) onError)?
      createCubit;

  const FineTypesPage({
    super.key,
    this.startAdding = false,
    this.createCubit,
  });

  @override
  State<FineTypesPage> createState() => _FineTypesPageState();
}

class _FineTypesPageState extends State<FineTypesPage> {
  late final FineTypesCubit _cubit;

  /// Taken while the page is there: a price can fail to save after it closed.
  late AppMessenger _messenger;
  late AppLocalizations _l10n;

  @override
  void initState() {
    super.initState();
    _cubit = (widget.createCubit?.call(_showError) ??
        FineTypesCubit(
          onFailure: _showError,
          onAmountSaved: () => AppAnalytics.logEvent('fine_type_price_changed'),
          startAdding: widget.startAdding,
        ))
      ..load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = AppMessenger.of(context);
    _l10n = AppLocalizations.of(context)!;
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _showError(FineTypesError error) => _messenger.show(
        switch (error) {
          FineTypesError.price => _l10n.fineTypePriceFailed,
          FineTypesError.inUse => _l10n.fineTypeDeleteInUseMessage,
          FineTypesError.delete => _l10n.fineTypeDeleteFailureTitle,
          FineTypesError.create => _l10n.fineTypeCreateFailed,
          FineTypesError.exists => _l10n.fineTypeExists,
        },
        tone: AppMessageTone.error,
      );

  Future<void> _delete(FineTypeDetails type) async {
    if (await _cubit.delete(type)) AppAnalytics.logEvent('fine_type_deleted');
  }

  Future<bool> _add(String title, int amount) async {
    final added = await _cubit.add(title, amount);
    if (added) AppAnalytics.logEvent('fine_type_created');
    return added;
  }

  void _toggle(FineTypeDetails type) {
    FocusManager.instance.primaryFocus?.unfocus();
    _cubit.toggle(type.id);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<FineTypesCubit, FineTypesState>(
        bloc: _cubit,
        builder: (context, state) {
          final deleted = state.deleted;
          return FineClosePage(
            title: _l10n.fineTypesTitle,
            intro: _l10n.fineTypesIntro,
            bottom: deleted == null
                ? null
                : _DeletedBar(
                    key: ValueKey(deleted.id),
                    title: deleted.title,
                    onUndo: state.saving ? null : _cubit.undoDelete,
                  ),
            child: switch (state.status) {
              FineTypesStatus.loading => const LoadingIndicator(),
              FineTypesStatus.failure => ErrorMessage(
                  message: _l10n.uiSomethingWentWrongPleaseTryAgain,
                  onRetry: _cubit.load,
                ),
              FineTypesStatus.loaded => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final type in state.types)
                      _TypeCard(
                        key: ValueKey('fine-type-${type.id}'),
                        type: type,
                        open: state.openId == type.id,
                        busy: state.saving,
                        onTap: () => _toggle(type),
                        onAmount: (amount) => _cubit.setAmount(type.id, amount),
                        onDelete: () => _delete(type),
                      ),
                    if (state.adding)
                      _NewType(saving: state.saving, onAdd: _add)
                    else
                      _AddButton(onPressed: _cubit.startAdding),
                  ],
                ),
            },
          );
        },
      );
}

class _TypeCard extends StatelessWidget {
  final FineTypeDetails type;
  final bool open;
  final bool busy;
  final VoidCallback onTap;
  final ValueChanged<int> onAmount;
  final VoidCallback onDelete;

  const _TypeCard({
    super.key,
    required this.type,
    required this.open,
    required this.busy,
    required this.onTap,
    required this.onAmount,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return KopaCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          type.title,
                          style: styles.bodyBold.copyWith(
                            fontSize: 16,
                            height: 1.25,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w600,
                            color: colors.dirt,
                          ),
                        ),
                      ),
                      // The price moves down to the buttons while it is open.
                      if (!open)
                        Text(
                          unbroken(l10n.amountKroner(type.defaultAmount)),
                          style: styles.bodyBold.copyWith(
                            fontSize: 20,
                            height: 1,
                            letterSpacing: -.5,
                            fontWeight: FontWeight.w800,
                            color: colors.dirt,
                          ),
                        ),
                      KopaIcon(
                        KopaIcons.edit,
                        size: 18,
                        strokeWidth: 2.2,
                        color: colors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 8, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    flex: 3,
                    child: PriceStepper(
                      amount: type.defaultAmount,
                      onChanged: onAmount,
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      key: ValueKey('delete-fine-type-${type.id}'),
                      onPressed: busy ? null : onDelete,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: colors.errorForeground,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l10n.commonDelete,
                          style: styles.bodyBold.copyWith(
                            fontSize: 16,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w700,
                            color: colors.errorForeground,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The dashed "+ Ny bødetype" under the list.
class _AddButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return CustomPaint(
      foregroundPainter: _DashedPillPainter(colors.grey5),
      child: TextButton(
        key: const ValueKey('new-fine-type'),
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          foregroundColor: colors.dirt,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            const KopaIcon(KopaIcons.plus, size: 20, strokeWidth: 2.6),
            Flexible(
              child: Text(
                AppLocalizations.of(context)!.fineTypeNew,
                style: styles.bodyBold.copyWith(
                  fontSize: 16,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w700,
                  color: colors.dirt,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedPillPainter extends CustomPainter {
  final Color color;

  const _DashedPillPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1),
        Radius.circular(size.height / 2),
      ));
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 11) {
        canvas.drawPath(metric.extractPath(at, at + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPillPainter old) => old.color != color;
}

class _NewType extends StatefulWidget {
  final bool saving;
  final Future<bool> Function(String title, int amount) onAdd;

  const _NewType({required this.saving, required this.onAdd});

  @override
  State<_NewType> createState() => _NewTypeState();
}

class _NewTypeState extends State<_NewType> {
  final _title = TextEditingController();
  int _amount = 25;

  @override
  void initState() {
    super.initState();
    // Below a long list the form would open out of sight.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(
          context,
          alignment: 1,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: side,
        );

    return RiseIn(
      child: KopaCard(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l10n.fineTypeNameLabel,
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
              label: l10n.fineTypeNameLabel,
              child: TextField(
                key: const ValueKey('new-fine-type-title'),
                controller: _title,
                enabled: !widget.saving,
                maxLength: 255,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                style: styles.bodyBold.copyWith(
                  fontSize: 16,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w600,
                  color: colors.dirt,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: l10n.fineTypeNameHint,
                  hintStyle: styles.body.copyWith(
                    fontSize: 16,
                    letterSpacing: 0,
                    color: colors.textSecondary,
                  ),
                  filled: true,
                  fillColor: colors.background,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  border: border(),
                  enabledBorder: border(),
                  disabledBorder: border(),
                  focusedBorder:
                      border(BorderSide(color: colors.dirt, width: 2)),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Flexible(
                  child: PriceStepper(
                    amount: _amount,
                    onChanged: (amount) => setState(() => _amount = amount),
                  ),
                ),
                Button(
                  key: const ValueKey('add-fine-type'),
                  buttonText: l10n.fineTypeAdd,
                  enabled: _title.text.trim().isNotEmpty,
                  loading: widget.saving,
                  onPressed: () => widget.onAdd(_title.text, _amount),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Selvmål er slettet" with "Fortryd".
class _DeletedBar extends StatelessWidget {
  final String title;
  final VoidCallback? onUndo;

  const _DeletedBar({super.key, required this.title, required this.onUndo});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return RiseIn(
      child: Semantics(
        container: true,
        liveRegion: true,
        child: KopaCard(
          color: colors.dirt,
          padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.fineTypeDeleted(title),
                  style: styles.bodyBold.copyWith(
                    fontSize: 16,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w600,
                    color: colors.white,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('undo-delete-fine-type'),
                onPressed: onUndo,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Text(
                  l10n.fineUndo,
                  style: styles.bodyBold.copyWith(
                    fontSize: 16,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w700,
                    color: colors.lightGrass,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
