import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/fines/rise_in.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// One fine on "Giv bøder". Closed it shows who gets it; open, the squad to
/// pick from.
class GiveFineCard extends StatelessWidget {
  final FineTypeDetails type;
  final List<UserDetails> squad;
  final List<UserDetails> chosen;
  final bool open;
  final String note;

  /// The match the fines are linked to; null when there is none to pick.
  final String? matchLabel;
  final VoidCallback onTap;
  final ValueChanged<UserDetails> onPlayer;
  final ValueChanged<String> onNote;
  final VoidCallback onMatch;

  const GiveFineCard({
    super.key,
    required this.type,
    required this.squad,
    required this.chosen,
    required this.open,
    required this.note,
    required this.matchLabel,
    required this.onTap,
    required this.onPlayer,
    required this.onNote,
    required this.onMatch,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final chosenIds = {for (final user in chosen) user.id};
    final price = l10n.amountKroner(type.defaultAmount);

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
            label: [
              type.title,
              price,
              for (final user in chosen) firstNameOf(user.name),
            ].join(', '),
            onTap: onTap,
            excludeSemantics: true,
            child: InkWell(
              key: ValueKey('give-fine-type-${type.id}'),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 14, 8),
                  child: Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: Text(
                          type.title,
                          style: styles.bodyBold.copyWith(
                            fontSize: 16,
                            height: 1.25,
                            letterSpacing: 0,
                            fontWeight:
                                open ? FontWeight.w700 : FontWeight.w600,
                            color: colors.dirt,
                          ),
                        ),
                      ),
                      if (!open && chosen.isNotEmpty)
                        PlayerStack(
                          players: [
                            for (final user in chosen)
                              (name: user.name, position: user.position),
                          ],
                          max: 2,
                          size: 28,
                          overlap: 2,
                        ),
                      Text(
                        unbroken(price),
                        style: styles.bodyBold.copyWith(
                          fontSize: 18,
                          height: 1,
                          letterSpacing: -.5,
                          fontWeight: FontWeight.w800,
                          color: colors.dirt,
                        ),
                      ),
                      AnimatedRotation(
                        turns: open ? .5 : 0,
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 250),
                        child: KopaIcon(
                          KopaIcons.chevronDown,
                          size: 18,
                          strokeWidth: 2.4,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            RiseIn(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      container: true,
                      explicitChildNodes: true,
                      label: l10n.fineGiveWho,
                      child: PlayerGrid(
                        showCheck: true,
                        players: [
                          for (final user in squad)
                            PlayerGridItem(
                              key: ValueKey('give-${type.id}-${user.id}'),
                              name: user.name,
                              position: user.position,
                              selected: chosenIds.contains(user.id),
                              onTap: () => onPlayer(user),
                            ),
                        ],
                      ),
                    ),
                    if (chosen.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _Extras(
                        note: note,
                        matchLabel: matchLabel,
                        onNote: onNote,
                        onMatch: onMatch,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The match and a note, both optional.
class _Extras extends StatefulWidget {
  final String note;
  final String? matchLabel;
  final ValueChanged<String> onNote;
  final VoidCallback onMatch;

  const _Extras({
    required this.note,
    required this.matchLabel,
    required this.onNote,
    required this.onMatch,
  });

  @override
  State<_Extras> createState() => _ExtrasState();
}

class _ExtrasState extends State<_Extras> {
  late final _controller = TextEditingController(text: widget.note);
  late bool _writing = widget.note.isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final matchLabel = widget.matchLabel;
    final style = styles.body.copyWith(
      fontSize: 14,
      height: 1.3,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
      color: colors.textSecondary,
    );

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: side,
        );
    Widget choice(Key key, KopaIcons icon, String text, VoidCallback onTap) =>
        TextButton(
          key: key,
          onPressed: onTap,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            foregroundColor: colors.textSecondary,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              KopaIcon(icon, size: 18, color: colors.textSecondary),
              Flexible(child: Text(text, style: style)),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            if (matchLabel != null)
              choice(
                const ValueKey('give-fines-match'),
                KopaIcons.matches,
                matchLabel,
                widget.onMatch,
              ),
            if (!_writing)
              choice(
                const ValueKey('give-fines-note'),
                KopaIcons.edit,
                l10n.fineGiveAddNote,
                () => setState(() => _writing = true),
              ),
          ],
        ),
        if (_writing)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextField(
              key: const ValueKey('give-fines-note-text'),
              controller: _controller,
              autofocus: widget.note.isEmpty,
              minLines: 1,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onChanged: widget.onNote,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              style: style.copyWith(fontSize: 16, color: colors.dirt),
              decoration: InputDecoration(
                counterText: '',
                hintText: l10n.uiAddNoteOptional,
                hintStyle: style.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
                filled: true,
                fillColor: colors.background,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: border(),
                enabledBorder: border(),
                focusedBorder: border(BorderSide(color: colors.dirt, width: 2)),
              ),
            ),
          ),
      ],
    );
  }
}
