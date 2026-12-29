import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/fines/fine_close_page.dart';
import 'package:kopa/component/future_handler.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/page/team_fines/fine_rows.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';

/// Who else gives fines and looks after the box. For team leaders only.
class FineAdminsPage extends StatefulWidget {
  final int teamId;
  final int currentUserId;
  final Future<List<UserDetails>> Function() loadSquad;
  final Future<UserDetails> Function({
    required int teamId,
    required int userId,
    required bool isFineAdmin,
  }) save;

  const FineAdminsPage({
    super.key,
    required this.teamId,
    required this.currentUserId,
    this.loadSquad = UsersRepository.getSquad,
    this.save = UsersRepository.updateFineAdmin,
  });

  @override
  State<FineAdminsPage> createState() => _FineAdminsPageState();
}

class _FineAdminsPageState extends State<FineAdminsPage> {
  late Future<List<UserDetails>> _squad = _load();

  /// Changed here, over what the squad said when it was loaded.
  final _changed = <int, bool>{};
  final _saving = <int>{};

  /// Yourself first, then by name.
  Future<List<UserDetails>> _load() async =>
      [...await widget.loadSquad()]..sort((a, b) {
          if (a.id == widget.currentUserId) return -1;
          if (b.id == widget.currentUserId) return 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });

  Future<void> _toggle(UserDetails user, bool on) async {
    if (!_saving.add(user.id)) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    setState(() => _changed[user.id] = on);
    try {
      await widget.save(
        teamId: widget.teamId,
        userId: user.id,
        isFineAdmin: on,
      );
      AppAnalytics.logEvent(
        'fine_admin_changed',
        parameters: {'enabled': on.toString()},
      );
    } catch (_) {
      _changed[user.id] = !on;
      messenger.show(l10n.fineAdminsSaveFailed, tone: AppMessageTone.error);
    }
    _saving.remove(user.id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return FineClosePage(
      title: l10n.fineAdminsTitle,
      intro: l10n.fineAdminsIntro,
      child: FutureHandler<List<UserDetails>>(
        future: _squad,
        onRetry: () => setState(() {
          _squad = _load();
        }),
        onSuccess: (context, squad) => FineListCard(
          children: [
            for (final user in squad)
              _AdminRow(
                key: ValueKey('fine-admin-${user.id}'),
                user: user,
                name: fineName(l10n, user, widget.currentUserId),
                isOn: _changed[user.id] ?? user.isFineAdmin,
                busy: _saving.contains(user.id),
                onChanged: (on) => _toggle(user, on),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdminRow extends StatelessWidget {
  final UserDetails user;
  final String name;
  final bool isOn;
  final bool busy;
  final ValueChanged<bool> onChanged;

  const _AdminRow({
    super.key,
    required this.user,
    required this.name,
    required this.isOn,
    required this.busy,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    // Leaders can always do this, so their switch cannot be turned off.
    final always = user.canManageTeam;
    final on = always || isOn;
    final onChanged = always || busy ? null : this.onChanged;

    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged(!on),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              spacing: 12,
              children: [
                ExcludeSemantics(
                  child: PlayerCircle.forName(
                    user.name,
                    position: user.position,
                    size: 40,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        name,
                        style: styles.bodyBold.copyWith(
                          fontSize: 16,
                          height: 1.25,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w600,
                          color: colors.dirt,
                        ),
                      ),
                      if (on)
                        Text(
                          user.isTeamOwner
                              ? l10n.onboardingTeamLeader
                              : l10n.fineAdminBadge,
                          style: styles.body.copyWith(
                            fontSize: 14,
                            height: 1.3,
                            letterSpacing: 0,
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: on,
                  activeTrackColor: colors.grass,
                  inactiveTrackColor: colors.switchOff,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
