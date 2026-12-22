import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/match/task_name_dialog.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_task.dart';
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

  const MatchTasksSection({
    super.key,
    required this.matchId,
    required this.currentUserId,
    required this.canManage,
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

    return Padding(
      key: const ValueKey('match-tasks-section'),
      // The same gap as between the other sections of the overview. It sits
      // here because the section is empty for players without tasks.
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.matchTasksTitle,
                  style: styles.h5.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (widget.canManage)
                TextButton.icon(
                  key: const ValueKey('match-tasks-manage'),
                  onPressed: _openTeamTasks,
                  icon:
                      const Icon(CupertinoIcons.slider_horizontal_3, size: 16),
                  label: Text(l10n.matchTasksManage),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textSecondary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Spacing.sm),
          Material(
            color: colors.surface,
            borderRadius:
                BorderRadius.circular(Spacing.borderRadiusLargeIncreased),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(Spacing.md),
                    child: Text(
                      l10n.matchTasksEmptyLeader,
                      style: styles.body3.copyWith(color: colors.grey5),
                    ),
                  ),
                for (var i = 0; i < tasks.length; i++) ...[
                  if (i > 0) _divider(colors),
                  _TaskRow(
                    task: tasks[i],
                    onOpen: () => _openTask(tasks[i]),
                    isMine: tasks[i].assigneeId == widget.currentUserId,
                  ),
                ],
                if (tasks.isNotEmpty && widget.canManage) _divider(colors),
                if (widget.canManage)
                  InkWell(
                    key: const ValueKey('match-tasks-add-one-off'),
                    onTap: _isBusy ? null : _addOneOff,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.md,
                        vertical: Spacing.itemGap + 2,
                      ),
                      child: Row(
                        children: [
                          Icon(CupertinoIcons.plus,
                              size: 18, color: colors.successForeground),
                          const SizedBox(width: Spacing.itemGap),
                          Text(
                            l10n.matchTasksAddOneOff,
                            style: styles.bodyBold.copyWith(
                              color: colors.successForeground,
                            ),
                          ),
                        ],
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

  Widget _divider(AppColors colors) => Divider(
        height: 1,
        thickness: 1,
        indent: Spacing.md,
        endIndent: Spacing.md,
        color: colors.grey4.withValues(alpha: 0.2),
      );
}

void _showError(BuildContext context) {
  AppMessenger.of(context).show(AppLocalizations.of(context)!.matchTasksError);
}

/// One task, laid out like the rows of the practical information card: what
/// it is on the left, who has it on the right. Tapping opens the queue.
class _TaskRow extends StatelessWidget {
  final MatchTask task;
  final VoidCallback onOpen;
  final bool isMine;

  const _TaskRow({
    required this.task,
    required this.onOpen,
    required this.isMine,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    final assignee = task.assigneeName;
    final detail = !task.isRecurring
        ? l10n.matchTasksOneOffBadge
        : task.upNext.isEmpty
            ? null
            : l10n.matchTasksUpNext(
                task.upNext.map((player) => _firstName(player.name)).join(', '),
              );

    return Semantics(
      button: true,
      child: InkWell(
        key: ValueKey('match-task-${task.id}'),
        onTap: onOpen,
        child: ColoredBox(
          color: isMine
              ? colors.successSurface.withValues(alpha: 0.45)
              : AppColors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                Spacing.md, Spacing.itemGap, Spacing.sm, Spacing.itemGap),
            child: Row(
              children: [
                _TaskIcon(task: task),
                const SizedBox(width: Spacing.itemGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.bodyBold,
                      ),
                      if (detail != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: styles.caption1
                              .copyWith(color: colors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: isMine
                      ? _Tag(
                          key: ValueKey('match-task-mine-${task.id}'),
                          label: l10n.matchTasksYours,
                          color: colors.successForeground,
                          background: colors.successSurface,
                          large: true,
                        )
                      : Text(
                          assignee ?? l10n.matchTasksNoAssignee,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: styles.body3.copyWith(
                            fontWeight: assignee == null
                                ? FontWeight.w500
                                : FontWeight.w700,
                            color: assignee == null
                                ? colors.textSecondary
                                : colors.textPrimary,
                          ),
                        ),
                ),
                const SizedBox(width: 2),
                Icon(CupertinoIcons.chevron_right,
                    size: 16, color: colors.grey4),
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

  /// Body-sized, for a tag that stands in for a value rather than
  /// annotating one.
  final bool large;

  const _Tag({
    super.key,
    required this.label,
    this.color,
    this.background,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      padding: large
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 4)
          : const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background ?? colors.grey4.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: styles.body3.copyWith(
          fontSize: large ? 12 : 10,
          height: large ? 16 / 12 : 14 / 10,
          fontWeight: FontWeight.w700,
          color: color ?? colors.textSecondary,
        ),
      ),
    );
  }
}

String _firstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty || parts.first.isEmpty ? name : parts.first;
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
