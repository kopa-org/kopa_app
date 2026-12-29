import 'package:flutter/material.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/page/in_form/in_form_ui.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/repository/in_form_repository.dart';
import 'package:kopa/theme/spacing.dart';

/// Player-facing overview of how in-form points are earned, per position and
/// grouped into the five point categories. Values come from the backend's
/// scoring table so they always match the real calculation.
class InFormPointsSystemPage extends StatefulWidget {
  final String? initialPosition;

  const InFormPointsSystemPage({super.key, this.initialPosition});

  @override
  State<InFormPointsSystemPage> createState() => _InFormPointsSystemPageState();
}

class _InFormPointsSystemPageState extends State<InFormPointsSystemPage> {
  late Future<InFormPointsSystem> _system = InFormRepository.getPointsSystem();

  /// The player's own position first.
  late final _positions = [
    if (inFormPositions.contains(widget.initialPosition))
      widget.initialPosition!,
    for (final position in inFormPositions)
      if (position != widget.initialPosition) position,
  ];
  late String _position = _positions.first;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const gutter = EdgeInsets.symmetric(horizontal: Spacing.md);

    return PageScaffold(
      title: l10n.inFormPointsSystem,
      showTopBar: false,
      useBottomSafeArea: false,
      body: ListView(
        padding: EdgeInsets.only(
          top: Spacing.sm,
          bottom: Spacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Padding(
            padding: gutter,
            child: StatSubpageHeader(title: l10n.inFormPointsSystem),
          ),
          const SizedBox(height: Spacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              l10n.inFormPointsSystemIntro,
              style: context.text(16, height: 1.4),
            ),
          ),
          const SizedBox(height: Spacing.itemGap),
          FutureBuilder<InFormPointsSystem>(
            future: _system,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingIndicator();
              }
              final system = snapshot.data;
              if (system == null) {
                return ErrorMessage(
                  message: l10n.inFormPointsSystemLoadFailed,
                  onRetry: () => setState(
                    () => _system = InFormRepository.getPointsSystem(),
                  ),
                );
              }
              return _rules(context, system);
            },
          ),
        ],
      ),
    );
  }

  Widget _rules(BuildContext context, InFormPointsSystem system) {
    final byCategory = <String, List<InFormPointRule>>{};
    for (final rule in system.rulesByPosition[_position] ?? const []) {
      byCategory.putIfAbsent(rule.category, () => []).add(rule);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: Row(
            spacing: 6,
            children: [
              for (final position in _positions)
                InFormChoicePill(
                  label: inFormPositionLabel(position),
                  selected: position == _position,
                  onTap: () => setState(() => _position = position),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.itemGap,
            children: [
              for (final category in inFormCategories)
                if (byCategory[category] case final rules?)
                  _CategoryCard(category: category, rules: rules),
              KopaCard(
                color: inFormCategoryColor(context.colors, 'bonus'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        inFormCategoryLabel('bonus'),
                        style: context.text(
                          18,
                          weight: FontWeight.w700,
                          height: 1.2,
                          spacing: -.4,
                        ),
                      ),
                    ),
                    Text(
                      AppLocalizations.of(context)!.inFormPointsSystemExtras,
                      style: context.text(16, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String category;
  final List<InFormPointRule> rules;

  const _CategoryCard({required this.category, required this.rules});

  @override
  Widget build(BuildContext context) {
    return KopaCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        children: [
          InFormCategoryHeading(category, large: true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                for (final (i, rule) in rules.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: context.colors.background,
                    ),
                  MergeSemantics(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 46),
                      child: Row(
                        spacing: Spacing.itemGap,
                        children: [
                          Expanded(
                            child: Text(rule.label, style: context.text(16)),
                          ),
                          InFormPointsPill(rule.value),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
