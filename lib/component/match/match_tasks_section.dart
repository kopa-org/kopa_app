import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/button/add_button.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/match/task_name_dialog.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_task.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/team/team_tasks_page.dart';
import 'package:kopa/repository/match_tasks_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

/// Who is responsible for each task at this match (beer, laundry, ...).
///
/// Recurring tasks come from the team settings and rotate through a queue;
/// one-off tasks only belong to this match. Only the team leader adds and
/// removes tasks. Nobody ticks a task off: the queue moves on by itself when
/// the match is played. The leader is not always at the match, so anybody on
/// the team can change who is responsible, also afterwards when somebody
/// else ended up doing it.
class MatchTasksSection extends StatefulWidget {
  final int matchId;
  final int currentUserId;

  /// Whether the user can add, remove and set up the team's tasks.
  final bool canManage;

  /// The team is not picked, or not shown to this user, so who gets the
  /// automatic tasks is still open.
  final bool isTeamOpen;

  /// The team's players, for the colours of their lines.
  final List<UserDetails> squad;

  /// Around the section when there is one; a player sees nothing at all at
  /// a match without tasks.
  final EdgeInsets padding;

  const MatchTasksSection({
    super.key,
    required this.matchId,
    required this.currentUserId,
    required this.canManage,
    this.isTeamOpen = false,
    this.squad = const [],
    this.padding = EdgeInsets.zero,
  });

  @override
  State<MatchTasksSection> createState() => _MatchTasksSectionState();
}

class _MatchTasksSectionState extends State<MatchTasksSection> {
  List<MatchTask>? _tasks;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tasks = await MatchTasksRepository.getMatchTasks(widget.matchId);
      if (mounted) setState(() => _tasks = tasks);
    } catch (_) {
      if (mounted) setState(() => _tasks ??= const []);
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_isBusy) return false;
    setState(() => _isBusy = true);
    try {
      await action();
      await _load();
      return true;
    } catch (_) {
      if (mounted) _showError(context);
      return false;
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openTask(MatchTask task) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TaskSheet(
        matchId: widget.matchId,
        task: task,
        canDelete: widget.canManage,
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _addOneOff() async {
    final l10n = AppLocalizations.of(context)!;
    final name = await TaskNameDialog.show(
      context,
      title: l10n.matchTasksAddOneOff,
      confirmLabel: l10n.matchTasksCreateConfirm,
      hint: l10n.matchTasksOneOffNameHint,
    );
    if (name == null || !mounted) return;

    int? taskId;
    final created = await _run(() async {
      taskId = await MatchTasksRepository.createMatchTask(widget.matchId, name);
    });
    if (!created || !mounted) return;

    // Straight on to picking who does it, so the task never sits unassigned
    // by accident.
    final task = _tasks?.where((t) => t.id == taskId).firstOrNull;
    if (task != null) await _openTask(task);
  }

  Future<void> _openTeamTasks() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TeamTasksPage()),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _tasks;
    if (tasks == null) return const SizedBox.shrink();
    // Players cannot add tasks, so an empty list is just noise for them.
    if (tasks.isEmpty && !widget.canManage) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final positions = {
      for (final member in widget.squad) member.id: member.position,
    };

    return Padding(
      key: const ValueKey('match-tasks-section'),
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          SectionHeader(
            title: l10n.matchTasksTitle,
            actionText: widget.canManage ? l10n.matchTasksManage : null,
            onActionPressed: widget.canManage ? _openTeamTasks : null,
            showChevron: true,
          ),
          KopaCard(
            borderRadius: 20,
            padding: EdgeInsets.zero,
            clip: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (tasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      child: Text(
                        l10n.matchTasksEmptyLeader,
                        style: styles.body.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  for (final task in tasks)
                    _TaskRow(
                      task: task,
                      position: positions[task.assigneeId],
                      isMine: task.assigneeId == widget.currentUserId,
                      isOpen: widget.isTeamOpen &&
                          task.isRecurring &&
                          (task.isAutomatic || task.assigneeId == null),
                      // The list behind it says who is picked, which players
                      // may not know yet.
                      onOpen: widget.isTeamOpen && !widget.canManage
                          ? null
                          : () => _openTask(task),
                    ),
                  if (widget.canManage)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: AddButton(
                        key: const ValueKey('match-tasks-add-one-off'),
                        label: l10n.matchTasksAddOneOff,
                        onPressed: _isBusy ? null : _addOneOff,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _showError(BuildContext context) {
  AppMessenger.of(context).show(AppLocalizations.of(context)!.matchTasksError);
}

/// One task: who has it, what it is, and the name. Tapping opens the queue.
class _TaskRow extends StatelessWidget {
  final MatchTask task;
  final String? position;
  final bool isMine;

  /// Nobody has it until the team is picked.
  final bool isOpen;
  final VoidCallback? onOpen;

  const _TaskRow({
    required this.task,
    required this.position,
    required this.isMine,
    required this.isOpen,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final name = isOpen ? null : task.assigneeName;

    return Semantics(
      button: onOpen != null,
      child: InkWell(
        key: ValueKey('match-task-${task.id}'),
        onTap: onOpen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              spacing: 12,
              children: [
                ExcludeSemantics(
                  child: name == null
                      ? PlayerCircle.missing(initials: '', size: 40)
                      : PlayerCircle.forName(
                          name,
                          position: position,
                          size: 40,
                        ),
                ),
                Expanded(
                  flex: isOpen ? 1 : 3,
                  child: Text(
                    task.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: styles.bodyBold.copyWith(
                      fontSize: 16,
                      height: 1.2,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    key: name != null && isMine
                        ? ValueKey('match-task-mine-${task.id}')
                        : null,
                    isOpen
                        ? l10n.matchTasksWhenPicked
                        : name == null
                            ? l10n.matchTasksNoAssignee
                            : isMine
                                ? l10n.matchTeamYou
                                : firstNameOf(name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: styles.body3.copyWith(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: name != null && isMine
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: name != null && isMine
                          ? colors.dirt
                          : colors.textSecondary,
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

class _TaskIcon extends StatelessWidget {
  final MatchTask task;

  const _TaskIcon({required this.task});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: task.isRecurring
            ? colors.grey4.withValues(alpha: 0.12)
            : colors.infoSurface,
        shape: BoxShape.circle,
      ),
      child: Icon(
        task.isRecurring
            ? CupertinoIcons.arrow_2_circlepath
            : CupertinoIcons.flag,
        size: 17,
        color: task.isRecurring ? colors.textSecondary : colors.infoForeground,
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? background;

  const _Tag({
    required this.label,
    this.color,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background ?? colors.grey4.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: styles.body3.copyWith(
          fontSize: 10,
          height: 14 / 10,
          fontWeight: FontWeight.w700,
          color: color ?? colors.textSecondary,
        ),
      ),
    );
  }
}

/// Details of one task at this match: who is responsible and, for recurring
/// tasks, the queue. Tap a player to hand them the task.
class _TaskSheet extends StatefulWidget {
  final int matchId;
  final MatchTask task;

  /// Only the team leader removes one-off tasks.
  final bool canDelete;

  const _TaskSheet({
    required this.matchId,
    required this.task,
    required this.canDelete,
  });

  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  List<TaskQueuePlayer>? _players;
  bool _isBusy = false;

  MatchTask get _task => widget.task;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final players =
          await MatchTasksRepository.getQueue(widget.matchId, _task.id);
      if (mounted) setState(() => _players = players);
    } catch (_) {
      if (mounted) setState(() => _players ??= const []);
    }
  }

  Future<void> _assign(TaskQueuePlayer player) async {
    if (_isBusy || player.isAssigned) return;
    setState(() => _isBusy = true);
    try {
      await MatchTasksRepository.assign(
          widget.matchId, _task.id, player.userId);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        _showError(context);
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _deleteOneOff() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        content: Text(l10n.matchTasksDeleteOneOffConfirm(_task.name)),
        actions: [
          AppDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.matchTasksCancel),
          ),
          AppDialogAction(
            isPrimary: true,
            isDestructiveAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.matchTasksDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await MatchTasksRepository.deleteTask(_task.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        _showError(context);
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final players = _players;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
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
                  Spacing.md, Spacing.md, Spacing.sm, Spacing.xs),
              child: Row(
                children: [
                  _TaskIcon(task: _task),
                  const SizedBox(width: Spacing.itemGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_task.name, style: styles.h5),
                        Text(
                          _task.isRecurring
                              ? l10n.matchTasksQueueTitle
                              : l10n.matchTasksOneOffBadge,
                          style: styles.body3.copyWith(color: colors.grey5),
                        ),
                      ],
                    ),
                  ),
                  if (!_task.isRecurring && widget.canDelete)
                    IconButton(
                      key: const ValueKey('match-task-delete'),
                      tooltip: l10n.matchTasksDelete,
                      onPressed: _isBusy ? null : _deleteOneOff,
                      icon: Icon(CupertinoIcons.delete,
                          color: colors.errorForeground),
                    ),
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Spacing.md, Spacing.xs, Spacing.md, Spacing.sm),
              child: Text(
                _task.isRecurring
                    ? l10n.matchTasksHandOverHint
                    : l10n.matchTasksChangeResponsible,
                style: styles.body3.copyWith(color: colors.grey5),
              ),
            ),
            Expanded(
              child: players == null
                  ? const Center(child: AppSpinner())
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(
                          Spacing.md, Spacing.xs, Spacing.md, Spacing.lg),
                      itemCount: players.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: Spacing.xs + 2),
                      itemBuilder: (context, index) => _PlayerRow(
                        player: players[index],
                        showPosition: _task.isRecurring,
                        enabled: !_isBusy,
                        onTap: () => _assign(players[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final TaskQueuePlayer player;
  final bool showPosition;
  final bool enabled;
  final VoidCallback onTap;

  const _PlayerRow({
    required this.player,
    required this.showPosition,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Material(
      color: player.isAssigned ? colors.successSurface : colors.white,
      borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
      child: InkWell(
        key: ValueKey('task-queue-player-${player.userId}'),
        borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.itemGap, vertical: Spacing.itemGap),
          child: Row(
            children: [
              if (showPosition && player.position != null)
                SizedBox(
                  width: 28,
                  child: Text(
                    '${player.position}.',
                    style: styles.body3.copyWith(color: colors.grey5),
                  ),
                ),
              Expanded(
                child: Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.bodyBold.copyWith(
                    color:
                        player.isSelected ? colors.textPrimary : colors.grey5,
                  ),
                ),
              ),
              const SizedBox(width: Spacing.sm),
              _Tag(
                label: player.isSelected
                    ? l10n.matchTasksSelectedTag
                    : l10n.matchTasksNotSelected,
                color: player.isSelected
                    ? colors.successForeground
                    : colors.textSecondary,
                background: player.isSelected
                    ? colors.successSurface
                    : colors.grey4.withValues(alpha: 0.14),
              ),
              if (player.isAssigned) ...[
                const SizedBox(width: Spacing.sm),
                Icon(CupertinoIcons.checkmark_circle_fill,
                    size: 20, color: colors.successForeground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
