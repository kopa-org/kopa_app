import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/adaptive/app_action_sheet.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/team_members_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "Rediger" on a player's page: role, fine admin, playing, removing.
/// Only shown to those who may change something.
class TeamRoleButton extends StatelessWidget {
  final UserDetails player;
  const TeamRoleButton({super.key, required this.player});

  Future<void> _editRole(BuildContext context, UserDetails player) async {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.read<AuthCubit>();
    final members = context.read<TeamMembersCubit>();
    final teamId = auth.state.user?.teamDetails?.id;
    if (teamId == null) return;
    // Only leaders hand out the fine admin role; a leader editing themselves
    // may still step down to player.
    final canManageTeam = auth.state.user?.canManageTeam == true;
    final canRemove = canManageTeam && auth.state.user?.id != player.id;
    final choice = await showAppActionSheet<_RoleChoice>(
      context: context,
      title: player.name,
      message: l10n.teamRoleEdit,
      cancelLabel: l10n.onboardingCancel,
      actions: [
        AppSheetAction(
          value: _RoleChoice.leader,
          label: l10n.onboardingTeamLeader,
        ),
        AppSheetAction(
          value: _RoleChoice.player,
          label: l10n.onboardingPlayer,
        ),
        if (canManageTeam)
          AppSheetAction(
            key: const ValueKey('team-role-fine-admin'),
            value: _RoleChoice.fineAdmin,
            isDestructive: player.isFineAdmin,
            label: player.isFineAdmin
                ? l10n.teamRoleRemoveFineAdmin
                : l10n.teamRoleMakeFineAdmin,
          ),
        // Only a leader (a coach, say) can be on the team without playing.
        if (canManageTeam && player.isTeamOwner)
          AppSheetAction(
            key: const ValueKey('team-role-plays-matches'),
            value: _RoleChoice.playsMatches,
            label: player.playsMatches
                ? l10n.teamRoleStopPlaying
                : l10n.teamRoleStartPlaying,
          ),
        if (canRemove)
          AppSheetAction(
            key: const ValueKey('team-remove-member'),
            value: _RoleChoice.remove,
            isDestructive: true,
            label: l10n.teamRemoveMember,
          ),
      ],
    );
    if (choice == null || !context.mounted) return;
    if (choice == _RoleChoice.remove) {
      await _removeMember(context, members, teamId, player);
      return;
    }
    try {
      switch (choice) {
        case _RoleChoice.remove:
          return;
        case _RoleChoice.playsMatches:
          final updated = await members.changePlaysMatches(
              teamId: teamId,
              userId: player.id,
              playsMatches: !player.playsMatches);
          // Their own home and match pages follow the choice right away.
          if (updated != null && updated.id == auth.state.user?.id) {
            auth.updateUser(updated);
          }
        case _RoleChoice.fineAdmin:
          await members.changeFineAdmin(
              teamId: teamId,
              userId: player.id,
              isFineAdmin: !player.isFineAdmin);
        case _RoleChoice.leader || _RoleChoice.player:
          final isLeader = choice == _RoleChoice.leader;
          if (isLeader == player.isTeamOwner) return;
          await members.changeRole(
              teamId: teamId, userId: player.id, isTeamLeader: isLeader);
      }
    } catch (error) {
      if (!context.mounted) return;
      AppMessenger.of(context).show(
        error is LastTeamLeaderException
            ? l10n.teamRoleLastLeader
            : l10n.teamRoleSaveFailed,
        tone: AppMessageTone.error,
      );
    }
  }

  Future<void> _removeMember(
    BuildContext context,
    TeamMembersCubit members,
    int teamId,
    UserDetails player,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(l10n.teamRemoveMember),
        content: Text(l10n.teamRemoveMemberConfirm(player.name)),
        actions: [
          AppDialogAction(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.onboardingCancel),
          ),
          AppDialogAction(
            key: const ValueKey('team-remove-member-confirm'),
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.teamRemoveMemberAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final navigator = Navigator.of(context);
    final messenger = AppMessenger.of(context);
    try {
      await members.removeMember(teamId: teamId, userId: player.id);
      // The profile belongs to someone who is no longer on the team.
      navigator.maybePop();
    } catch (_) {
      messenger.show(l10n.teamRemoveMemberFailed, tone: AppMessageTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final user = context.watch<AuthCubit>().state.user;
    final state = context.watch<TeamMembersCubit>().state;
    // The page may hold a stale snapshot, so prefer the live member.
    final player = state.members.firstWhere(
      (member) => member.id == this.player.id,
      orElse: () => this.player,
    );
    if (!(user?.canManageTeam == true ||
        (user?.id == player.id && player.isTeamOwner))) {
      return const SizedBox.shrink();
    }
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    final saving = state.savingUserId == player.id;
    return Tooltip(
      message: l10n.teamRoleEdit,
      child: TextButton(
        onPressed: state.savingUserId != null
            ? null
            : () => _editRole(context, player),
        style: TextButton.styleFrom(
          backgroundColor: colors.surface,
          foregroundColor: colors.dirt,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: const StadiumBorder(),
          textStyle: styles.button.copyWith(fontSize: 14),
        ),
        child:
            saving ? const AppSpinner(radius: 9) : Text(l10n.squadEditPlayer),
      ),
    );
  }
}

enum _RoleChoice { leader, player, fineAdmin, playsMatches, remove }
