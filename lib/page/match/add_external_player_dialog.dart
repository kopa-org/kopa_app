import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// The loan player the user wants in the match: a new one they typed in, or
/// one from the team's saved list.
class ExternalPlayerDraft {
  final String name;
  final String? phone;

  const ExternalPlayerDraft({required this.name, this.phone});
}

/// Lets the user add a loan player to a match.
///
/// Loan players the team has used before are listed first, so a regular
/// guest is one tap. A new one needs a name; the mobile number is optional
/// and is what makes it possible to text the player about the match.
///
/// [addedSavedPlayerIds] are the saved players already in this match.
Future<ExternalPlayerDraft?> showAddExternalPlayerDialog(
  BuildContext context, {
  Set<int> addedSavedPlayerIds = const {},
  Future<List<SavedExternalPlayer>> Function() loadSavedPlayers =
      MatchRepository.getSavedExternalPlayers,
  Future<void> Function(int id) deleteSavedPlayer =
      MatchRepository.deleteSavedExternalPlayer,
}) {
  return showModalBottomSheet<ExternalPlayerDraft>(
    context: context,
    backgroundColor: AppColors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddExternalPlayerSheet(
      addedSavedPlayerIds: addedSavedPlayerIds,
      loadSavedPlayers: loadSavedPlayers,
      deleteSavedPlayer: deleteSavedPlayer,
    ),
  );
}

class _AddExternalPlayerSheet extends StatefulWidget {
  final Set<int> addedSavedPlayerIds;
  final Future<List<SavedExternalPlayer>> Function() loadSavedPlayers;
  final Future<void> Function(int id) deleteSavedPlayer;

  const _AddExternalPlayerSheet({
    required this.addedSavedPlayerIds,
    required this.loadSavedPlayers,
    required this.deleteSavedPlayer,
  });

  @override
  State<_AddExternalPlayerSheet> createState() =>
      _AddExternalPlayerSheetState();
}

class _AddExternalPlayerSheetState extends State<_AddExternalPlayerSheet> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  /// Null while loading. A failed load leaves the list out; a new player
  /// can still be typed in.
  List<SavedExternalPlayer>? _saved;
  final _removingIds = <int>{};

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await widget.loadSavedPlayers();
      if (mounted) setState(() => _saved = saved);
    } catch (_) {
      if (mounted) setState(() => _saved = const []);
    }
  }

  /// Set when the typed phone number cannot be one, so it is corrected here
  /// instead of failing after the sheet has closed.
  bool _phoneInvalid = false;

  void _addNew() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final phone = _phoneController.text.trim();
    if (phone.isNotEmpty && !_isPhoneNumber(phone)) {
      setState(() => _phoneInvalid = true);
      return;
    }
    Navigator.of(context).pop(
      ExternalPlayerDraft(name: name, phone: phone.isEmpty ? null : phone),
    );
  }

  static bool _isPhoneNumber(String phone) =>
      RegExp(r'^\+?[0-9]+$').hasMatch(phone.replaceAll(RegExp(r'[ ()-]'), ''));

  void _addSaved(SavedExternalPlayer player) {
    Navigator.of(context).pop(
      ExternalPlayerDraft(name: player.name, phone: player.phone),
    );
  }

  Future<void> _removeSaved(SavedExternalPlayer player) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        content: Text(l10n.externalPlayerRemoveSavedConfirm(player.name)),
        actions: [
          AppDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.externalPlayerCancel),
          ),
          AppDialogAction(
            isPrimary: true,
            isDestructiveAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.externalPlayerRemoveSaved),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _removingIds.add(player.id));
    try {
      await widget.deleteSavedPlayer(player.id);
      if (!mounted) return;
      setState(() {
        _saved = _saved?.where((saved) => saved.id != player.id).toList();
      });
    } catch (_) {
      messenger.show(l10n.uiSomethingWentWrongPleaseTryAgain);
    } finally {
      if (mounted) setState(() => _removingIds.remove(player.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final saved = _saved;
    final canAdd = _nameController.text.trim().isNotEmpty;

    InputDecoration field(String hint) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: colors.surface,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.itemGap + 2),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
            borderSide: BorderSide.none,
          ),
        );

    Widget sectionLabel(String text) => Padding(
          padding: const EdgeInsets.only(left: Spacing.xs, bottom: Spacing.sm),
          child: Text(
            text,
            style: styles.caption1.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

    return Padding(
      // Keeps the fields above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: Spacing.sm),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.grey4.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      Spacing.md, Spacing.sm, Spacing.xs, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(l10n.externalPlayerTitle, style: styles.h5),
                      ),
                      IconButton(
                        key: const ValueKey('external-player-cancel'),
                        tooltip: l10n.externalPlayerCancel,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(CupertinoIcons.xmark),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(
                        Spacing.md, Spacing.sm, Spacing.md, Spacing.md),
                    children: [
                      if (saved == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: Spacing.md),
                          child: Center(child: AppSpinner()),
                        )
                      else if (saved.isNotEmpty) ...[
                        sectionLabel(l10n.externalPlayerSavedTitle),
                        Material(
                          color: colors.surface,
                          borderRadius:
                              BorderRadius.circular(Spacing.borderRadius),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < saved.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    indent: 60,
                                    color: colors.grey4.withValues(alpha: 0.2),
                                  ),
                                _SavedPlayerRow(
                                  player: saved[i],
                                  isAdded: widget.addedSavedPlayerIds
                                      .contains(saved[i].id),
                                  isRemoving:
                                      _removingIds.contains(saved[i].id),
                                  onAdd: () => _addSaved(saved[i]),
                                  onRemove: () => _removeSaved(saved[i]),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: Spacing.lg),
                        sectionLabel(l10n.externalPlayerNewTitle),
                      ],
                      TextField(
                        key: const ValueKey('external-player-name-field'),
                        controller: _nameController,
                        // With a saved list the keyboard would hide it.
                        autofocus: saved != null && saved.isEmpty,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: field(l10n.externalPlayerNameHint),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: Spacing.sm),
                      TextField(
                        key: const ValueKey('external-player-phone-field'),
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+ ()-]')),
                          LengthLimitingTextInputFormatter(20),
                        ],
                        decoration:
                            field(l10n.externalPlayerPhoneLabel).copyWith(
                          errorText: _phoneInvalid
                              ? l10n.externalPlayerPhoneInvalid
                              : null,
                        ),
                        onChanged: (_) {
                          if (_phoneInvalid) {
                            setState(() => _phoneInvalid = false);
                          }
                        },
                        onSubmitted: (_) => _addNew(),
                      ),
                      const SizedBox(height: Spacing.sm),
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: Spacing.xs),
                        child: Text(
                          l10n.externalPlayerPhoneHint,
                          style: styles.caption1
                              .copyWith(color: colors.textSecondary),
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                      Button(
                        key: const ValueKey('external-player-add'),
                        buttonText: l10n.externalPlayerAdd,
                        width: double.infinity,
                        enabled: canAdd,
                        onPressed: _addNew,
                      ),
                    ],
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

class _SavedPlayerRow extends StatelessWidget {
  final SavedExternalPlayer player;
  final bool isAdded;
  final bool isRemoving;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _SavedPlayerRow({
    required this.player,
    required this.isAdded,
    required this.isRemoving,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final phone = player.phone;

    return InkWell(
      key: ValueKey('saved-external-player-${player.id}'),
      onTap: isAdded || isRemoving ? null : onAdd,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            Spacing.itemGap, Spacing.sm, Spacing.xs, Spacing.sm),
        child: Row(
          children: [
            Opacity(
              opacity: isAdded ? 0.5 : 1,
              child: AppAvatar.forName(player.name, radius: 18),
            ),
            const SizedBox(width: Spacing.itemGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styles.bodyBold.copyWith(
                      color:
                          isAdded ? colors.textSecondary : colors.textPrimary,
                    ),
                  ),
                  if (isAdded || phone != null)
                    Text(
                      isAdded ? l10n.externalPlayerAlreadyAdded : phone!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          styles.caption1.copyWith(color: colors.textSecondary),
                    ),
                ],
              ),
            ),
            if (isRemoving)
              const Padding(
                padding: EdgeInsets.all(Spacing.itemGap),
                child: AppSpinner(),
              )
            else ...[
              if (!isAdded)
                Icon(CupertinoIcons.plus_circle_fill,
                    size: 22, color: colors.grass),
              IconButton(
                key: ValueKey('saved-external-player-remove-${player.id}'),
                tooltip: l10n.externalPlayerRemoveSaved,
                onPressed: onRemove,
                icon: Icon(CupertinoIcons.delete,
                    size: 18, color: colors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
