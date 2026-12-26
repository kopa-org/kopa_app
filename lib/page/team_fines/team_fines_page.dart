import 'package:kopa/component/button/tab_bar_add_button.dart';
import 'dart:math' as math;

import 'package:kopa/l10n/current_l10n.dart';
import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/button/mobile_pay_button.dart';
import 'package:kopa/component/button/expandable_fab.dart';
import 'package:kopa/component/button/full_width_button.dart';
import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/future_handler.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/segment/expanding_segmented_control.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/cubits/pending_mobile_payment_cubit.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/user_fine_details.dart';
import 'package:kopa/page/in_form/in_form_ui.dart';
import 'package:kopa/page/team_fines/assign_fines_modal.dart';
import 'package:kopa/page/team_fines/create_fine_type_modal.dart';
import 'package:kopa/page/team_fines/deposit_modal.dart';
import 'package:kopa/page/team_fines/mobile_pay_setup_modal.dart';
import 'package:kopa/page/team_fines/withdraw_modal.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

part 'fine_box_overview_pages.dart';

enum TeamOwnerFinesSegments { overview, fineTypes, personal }

const _thumbMascot = 'assets/illustrations/kopa_thumb.svg';
const _heartMascot = 'assets/illustrations/kopa_heart.svg';
const _flagMascot = 'assets/illustrations/kopa_flag.svg';

class TeamFinesPage extends StatefulWidget {
  final bool showBackButton;

  const TeamFinesPage({super.key, this.showBackButton = true});

  /// Logs that the fine box was opened. As a pushed page it logs this itself;
  /// as the preloaded main tab, the tab bar calls it when the tab is selected.
  static void logOpened() {
    AppAnalytics.logScreenView('team_fines');
    AppAnalytics.logEvent('fine_box_opened');
  }

  @override
  State<TeamFinesPage> createState() => _TeamFinesPageState();
}

class _TeamFinesPageState extends State<TeamFinesPage> {
  /// Owns the fine box data and keeps it current when fines change anywhere.
  late final FineBoxCubit _fineBox;
  late Future<UserDetails> currentUserData;

  /// Null until the user picks a tab; see [_segmentsFor] for the default.
  TeamOwnerFinesSegments? _selectedSegment;

  /// Kept across rebuilds so the open "+" menu survives a refresh.
  final _addFabKey = GlobalKey<ExpandableFabState>();
  final Set<int> _selectedPersonalFineIds = {};

  @override
  void initState() {
    super.initState();
    if (widget.showBackButton) TeamFinesPage.logOpened();
    _fineBox = FineBoxCubit()..load();
    final user = context.read<AuthCubit>().state.user;
    if (user == null) {
      currentUserData = Future.error(
        Exception('Ingen bruger fundet. Log venligst ind igen.'),
      );
    } else {
      currentUserData = Future.value(user);
    }
  }

  @override
  void dispose() {
    _fineBox.close();
    super.dispose();
  }

  Future<void> _refreshFineBox() async {
    setState(_selectedPersonalFineIds.clear);
    await _fineBox.loadFineBox(showLoading: false);
  }

  Future<void> _refreshFineTypes() async {
    await _fineBox.loadFineTypes(showLoading: false);
  }

  Widget _withFineBox(
    Widget Function(BuildContext context, FineBoxDetails fineBox) builder,
  ) {
    return BlocBuilder<FineBoxCubit, FineBoxState>(
      bloc: _fineBox,
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.fineBox != current.fineBox,
      builder: (context, state) {
        final fineBox = state.fineBox;
        if (fineBox != null) return builder(context, fineBox);
        if (state.status == FineBoxStatus.failure) {
          return ErrorMessage(
            message: AppLocalizations.of(context)!
                .uiSomethingWentWrongPleaseTryAgain,
            onRetry: _fineBox.load,
          );
        }
        return LoadingIndicator();
      },
    );
  }

  Widget _withFineTypes(
    Widget Function(BuildContext context, List<FineTypeDetails> fineTypes)
        builder,
  ) {
    return BlocBuilder<FineBoxCubit, FineBoxState>(
      bloc: _fineBox,
      buildWhen: (previous, current) =>
          previous.fineTypesStatus != current.fineTypesStatus ||
          previous.fineTypes != current.fineTypes,
      builder: (context, state) => switch (state.fineTypesStatus) {
        FineBoxStatus.loaded => builder(context, state.fineTypes),
        FineBoxStatus.failure => ErrorMessage(
            message: AppLocalizations.of(context)!
                .uiSomethingWentWrongPleaseTryAgain,
            onRetry: _fineBox.loadFineTypes,
          ),
        _ => LoadingIndicator(),
      },
    );
  }

  void _selectSegment(TeamOwnerFinesSegments value) {
    AppAnalytics.logEvent(
      'fine_box_segment_selected',
      parameters: {'segment': value.name},
    );
    setState(() {
      _selectedSegment = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final l10n = AppLocalizations.of(context)!;

    final fab = _buildAddFab();
    Widget body = FutureHandler<UserDetails>(
      future: currentUserData,
      onSuccess: (context, user) {
        final segments = _segmentsFor(user);
        final segment = _segmentFor(user);
        final addActions = _addActions(user, segment);

        return _withFineBox((context, fineBox) {
          // iOS's "+" sits in the tab bar, or in the header when this page
          // is opened without one. Android gets the FAB instead.
          return TabBarAddActions(
            buttonKey: _addButtonKey(segment),
            label: _addLabel(segment),
            actions: usesNavBarAddButton(context) ? addActions : const [],
            child: RefreshIndicator.adaptive(
              color: appColors.grass,
              onRefresh: _refreshFineBox,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _FineHeader(
                      title: segment == TeamOwnerFinesSegments.personal
                          ? l10n.fineBoxMyFines
                          : l10n.fineBoxTitle,
                      subtitle: _teamSubtitle(user),
                      showBackButton: widget.showBackButton,
                      trailing: !usesNavBarAddButton(context) ||
                              addActions.isEmpty ||
                              usesTabBarAddButton(context)
                          ? null
                          : NavBarAddButton(
                              key: _addButtonKey(segment),
                              label: _addLabel(segment),
                              actions: addActions,
                            ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _SegmentTabs(
                      segments: segments,
                      selectedSegment: segment,
                      onChanged: _selectSegment,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 160),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      // The default layout centers both children, so the
                      // shorter one jumps to the top when the other leaves.
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(segment),
                        child: switch (segment) {
                          TeamOwnerFinesSegments.overview =>
                            _buildOverview(fineBox, user),
                          TeamOwnerFinesSegments.fineTypes => _buildFineTypes(),
                          TeamOwnerFinesSegments.personal =>
                            _buildPersonal(fineBox, user),
                        },
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: mainTabBottomContentPadding(context) +
                          Spacing.lg +
                          (fab == null ? 0 : floatingButtonClearance),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );

    // Reload after a MobilePay payment is confirmed on return to the app.
    body = BlocListener<PendingMobilePaymentCubit, PendingMobilePaymentState>(
      listenWhen: (previous, current) =>
          current.confirmedCount != previous.confirmedCount,
      listener: (_, __) => _refreshFineBox(),
      child: body,
    );

    // As a main tab the FAB must clear the bottom navigation bar, which the
    // tab scaffold handles the same way as the match programme page.
    if (!widget.showBackButton) {
      return PageScaffold.tab(
        title: l10n.fineBoxTitle,
        showTopBar: false,
        backgroundColor: appColors.background,
        floatingActionButton: fab,
        body: body,
      );
    }

    return PageScaffold(
      title: l10n.fineBoxTitle,
      showBackButton: true,
      showTopBar: false,
      backgroundColor: appColors.background,
      floatingActionButtonBottomInset: 16,
      floatingActionButton: fab,
      body: body,
    );
  }

  /// Everybody sees the team overview; only fine admins manage fine types.
  List<TeamOwnerFinesSegments> _segmentsFor(UserDetails user) {
    return user.canManageFines
        ? TeamOwnerFinesSegments.values
        : const [
            TeamOwnerFinesSegments.personal,
            TeamOwnerFinesSegments.overview,
          ];
  }

  /// The tab on screen: the user's pick, or the first one they have.
  TeamOwnerFinesSegments _segmentFor(UserDetails user) {
    final segments = _segmentsFor(user);
    final selected = _selectedSegment;
    // Players land on their own fines; managers on the team overview.
    return selected != null && segments.contains(selected)
        ? selected
        : segments.first;
  }

  /// What "+" offers fine admins on [segment]: a new fine type on the fine
  /// types tab, otherwise the money entries (fine, deposit, withdrawal).
  /// Players get no "+".
  List<AddAction> _addActions(
    UserDetails user,
    TeamOwnerFinesSegments segment,
  ) {
    if (!user.canManageFines) return const [];
    final l10n = AppLocalizations.of(context)!;

    if (segment == TeamOwnerFinesSegments.fineTypes) {
      return [
        AddAction(
          label: l10n.fineBoxCreateFineType,
          icon: CupertinoIcons.add,
          onPressed: () => _openCreateFineType(_fineBox.state.fineTypes),
        ),
      ];
    }

    // Read at tap time: the fine box may have been refreshed since.
    void withFineBox(void Function(FineBoxDetails fineBox) open) {
      final fineBox = _fineBox.state.fineBox;
      if (fineBox != null) open(fineBox);
    }

    return [
      AddAction(
        label: l10n.fineBoxGiveFine,
        icon: CupertinoIcons.flag,
        onPressed: _openAssignFines,
      ),
      AddAction(
        label: l10n.fineBoxDeposit,
        icon: CupertinoIcons.arrow_down_circle,
        onPressed: () => withFineBox(_openTeamDeposit),
      ),
      AddAction(
        label: l10n.fineBoxWithdraw,
        icon: CupertinoIcons.arrow_up_circle,
        onPressed: () => withFineBox(_openWithdraw),
      ),
    ];
  }

  String _addLabel(TeamOwnerFinesSegments segment) {
    final l10n = AppLocalizations.of(context)!;
    return segment == TeamOwnerFinesSegments.fineTypes
        ? l10n.fineBoxCreateFineType
        : l10n.fineBoxAddEntry;
  }

  Key _addButtonKey(TeamOwnerFinesSegments segment) =>
      segment == TeamOwnerFinesSegments.fineTypes
          ? const ValueKey('create-fine-type-fab')
          : const ValueKey('fine-box-add');

  Widget _buildOverview(FineBoxDetails fineBox, UserDetails user) {
    final l10n = AppLocalizations.of(context)!;
    final topOffenders = _topOffenders(fineBox);
    // Fines given and money taken out, newest first.
    final activity = <({DateTime at, Widget row})>[
      for (final row in _fineRows(fineBox.userFineDetails))
        (
          at: row.fine.createdAt,
          row: _RecentFineRow(
            row: row,
            onTap: () => _showFineDetails(context, row),
          ),
        ),
      for (final withdrawal in fineBox.withdrawals)
        (
          at: withdrawal.createdAt,
          row: _WithdrawalRow(withdrawal: withdrawal),
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TeamHero(
            inBox: fineBox.currentAmount,
            collected: fineBox.collectedAmount,
            outstanding: fineBox.totalOwedAmount,
            withdrawn:
                fineBox.withdrawals.isEmpty ? null : fineBox.withdrawnAmount,
            hasFines: fineBox.finesAmount > 0,
            progress: fineBox.paidShare,
            onTap: () => _openFinePlayers(user),
          ),
          if (user.canManageFines &&
              (user.canManageTeam || !fineBox.hasMobilePayBox)) ...[
            const SizedBox(height: Spacing.itemGap),
            _MobilePaySetupPanel(
              canManageTeam: user.canManageTeam,
              onSetup: () => _openMobilePaySetup(fineBox.mobilePayBoxId),
              configuredBox: fineBox.mobilePayBoxId,
            ),
          ],
          const SizedBox(height: Spacing.lg),
          InFormSectionTitle(
            title: l10n.fineBoxPodiumTitle,
            action: fineBox.userFineDetails.isEmpty ? null : l10n.fineBoxSeeAll,
            onAction: () => _openFinePlayers(user),
          ),
          const SizedBox(height: Spacing.sm),
          if (topOffenders.isEmpty)
            _MascotMessage(
              // Everybody has paid up, or nobody has been fined yet.
              text: fineBox.userFineDetails.isEmpty
                  ? l10n.fineBoxPodiumNoFines
                  : l10n.fineBoxPodiumEmpty,
              mascot: _heartMascot,
              // The hero above is the page's one mint panel.
              color: AppColors.of(context).surface,
              mascotColor: AppColors.of(context).grass,
              // Android's "+" floats over the end of this card.
              endInset: usesNavBarAddButton(context) ? 0 : 48,
            )
          else
            _FinePodium(
              leaders: topOffenders.take(3).toList(),
              onSelect: (summary) => _openFineHistory(
                user,
                title: summary.user.name,
                userId: summary.user.id,
              ),
            ),
          const SizedBox(height: Spacing.lg),
          InFormSectionTitle(
            title: l10n.fineBoxActivityTitle,
            action: fineBox.userFineDetails.isEmpty ? null : l10n.fineBoxSeeAll,
            onAction: () =>
                _openFineHistory(user, title: l10n.fineBoxAllFinesTitle),
          ),
          const SizedBox(height: Spacing.sm),
          if (activity.isEmpty)
            _EmptyPanel(text: l10n.fineBoxActivityEmpty)
          else
            _GroupedPanel(
              key: const ValueKey('fine-box-activity'),
              children: [for (final item in activity.take(6)) item.row],
            ),
        ],
      ),
    );
  }

  List<_UserFineSummary> _topOffenders(FineBoxDetails fineBox) {
    return _userFineSummaries(fineBox.userFineDetails)
        .where((summary) => summary.unpaidAmount > 0)
        .toList()
      ..sort((a, b) => b.unpaidAmount.compareTo(a.unpaidAmount));
  }

  Widget _buildFineTypes() {
    final l10n = AppLocalizations.of(context)!;

    return _withFineTypes((context, fineTypes) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (fineTypes.isEmpty)
              _MascotMessage(
                text: l10n.fineBoxCatalogEmpty,
                mascot: _flagMascot,
                color: AppColors.of(context).lightSky65,
              )
            else
              _GroupedPanel(
                children: fineTypes
                    .map(
                      (fineType) => _FineTypeRow(
                        fineType: fineType,
                        onDeleted: _refreshFineTypes,
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildPersonal(FineBoxDetails fineBox, UserDetails user) {
    final l10n = AppLocalizations.of(context)!;
    final appColors = AppColors.of(context);
    final userFineDetails = _findUserFineDetails(fineBox, user);
    final allFines = userFineDetails?.fineDetailsList ?? [];
    final unpaidFines = allFines.where((fine) => !fine.hasBeenPaid).toList();
    final paidFines = allFines.where((fine) => fine.hasBeenPaid).toList();
    final selectedFines = unpaidFines
        .where((fine) => _selectedPersonalFineIds.contains(fine.id))
        .toList();
    final unpaidAmount = unpaidFines.fold<int>(
      0,
      (sum, fine) => sum + fine.owedAmount,
    );
    final paidAmount =
        paidFines.fold<int>(0, (sum, fine) => sum + fine.owedAmount);
    final selectedAmount = selectedFines.fold<int>(
      0,
      (sum, fine) => sum + fine.owedAmount,
    );
    final allSelected = unpaidFines.isNotEmpty &&
        _selectedPersonalFineIds.length == unpaidFines.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (unpaidAmount > 0)
            _PersonalDebtHero(
              amount: unpaidAmount,
              unpaidCount: unpaidFines.length,
            )
          else
            const _DebtFreeHero(),
          const SizedBox(height: Spacing.itemGap),
          Row(
            children: [
              InFormMetric(
                label: l10n.fineBoxStatFines,
                value: '${allFines.length}',
                color: appColors.lightSky65,
                icon: CupertinoIcons.doc_text,
              ),
              const SizedBox(width: Spacing.sm),
              InFormMetric(
                label: l10n.fineBoxOutstanding,
                value: _kr(unpaidAmount),
                color: appColors.warningSurface,
                icon: CupertinoIcons.hourglass,
              ),
              const SizedBox(width: Spacing.sm),
              InFormMetric(
                label: l10n.fineBoxStatPaid,
                value: _kr(paidAmount),
                color: appColors.lightGrass75,
                icon: CupertinoIcons.checkmark_seal,
              ),
            ],
          ),
          if (unpaidFines.isNotEmpty) ...[
            const SizedBox(height: Spacing.lg),
            InFormSectionTitle(
              title: l10n.fineBoxUnpaidTitle,
              action:
                  allSelected ? l10n.fineBoxDeselectAll : l10n.fineBoxSelectAll,
              onAction: () => _toggleAllPersonalFines(unpaidFines),
            ),
            const SizedBox(height: Spacing.sm),
            _GroupedPanel(
              children: unpaidFines
                  .map(
                    (fine) => _SelectableFineRow(
                      fine: fine,
                      selected: _selectedPersonalFineIds.contains(fine.id),
                      onTap: () => _togglePersonalFine(fine.id),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: Spacing.itemGap),
            _PaymentPanel(
              selectedCount: selectedFines.length,
              selectedAmount: selectedAmount,
              userName: user.name,
              mobilePayBoxId: fineBox.mobilePayBoxId,
              canManageTeam: user.canManageTeam,
              onSetupMobilePay: () =>
                  _openMobilePaySetup(fineBox.mobilePayBoxId),
              onBeforeMobilePay: selectedFines.isEmpty
                  ? null
                  : () => context.read<PendingMobilePaymentCubit>().start(
                        fineBoxId: fineBox.id,
                        userFineIds:
                            selectedFines.map((fine) => fine.id).toList(),
                        amount: selectedAmount,
                      ),
              onMobilePayFailed: () =>
                  context.read<PendingMobilePaymentCubit>().cancel(),
              onCashPaid: selectedFines.isEmpty
                  ? null
                  : () => _markSelectedPersonalFinesPaid(
                        fineBox.id,
                        selectedFines,
                        selectedAmount,
                      ),
            ),
          ],
          if (paidFines.isNotEmpty) ...[
            const SizedBox(height: Spacing.lg),
            InFormSectionTitle(title: l10n.fineBoxHistoryTitle),
            const SizedBox(height: Spacing.sm),
            _GroupedPanel(
              children: paidFines
                  .take(5)
                  .map((fine) => _HistoryFineRow(
                        fine: fine,
                        onTap: () => _showFineDetails(
                          context,
                          _FineRowData(user: user, fine: fine),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openFinePlayers(UserDetails user) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FineBoxPlayersPage(canDelete: user.canManageFines),
      ),
    );
    if (mounted) await _refreshFineBox();
  }

  Future<void> _openFineHistory(
    UserDetails user, {
    required String title,
    int? userId,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FineBoxHistoryPage(
          title: title,
          userId: userId,
          canDelete: user.canManageFines,
        ),
      ),
    );
    if (mounted) await _refreshFineBox();
  }

  Future<void> _openAssignFines() async {
    AppAnalytics.logEvent('fine_assign_started');
    final result = await showCupertinoModalBottomSheet(
      expand: true,
      context: context,
      builder: (context) => AssignFinesModal(),
    );
    if (result == true) {
      _refreshFineBox();
    }
  }

  Future<void> _openTeamDeposit(FineBoxDetails fineBox) async {
    AppAnalytics.logEvent('fine_deposit_started');
    final result = await showCupertinoModalBottomSheet(
      expand: true,
      context: context,
      builder: (context) => DepositModal(
        fineBoxId: fineBox.id,
        mobilePayBoxId: fineBox.mobilePayBoxId,
        outstanding: _kr(fineBox.totalOwedAmount.round()),
      ),
    );

    if (result != null) {
      _refreshFineBox();
    }
  }

  Future<void> _openWithdraw(FineBoxDetails fineBox) async {
    AppAnalytics.logEvent('fine_withdraw_started');
    final result = await showCupertinoModalBottomSheet(
      expand: false,
      context: context,
      builder: (context) => WithdrawModal(currentAmount: fineBox.currentAmount),
    );

    if (result == true) {
      await _refreshFineBox();
    }
  }

  /// Android only; iOS shows "+" in the page header instead.
  Widget? _buildAddFab() {
    if (usesNavBarAddButton(context)) return null;
    final user = context.read<AuthCubit>().state.user;
    if (user == null) return null;

    final segment = _segmentFor(user);
    final actions = _addActions(user, segment);
    if (actions.isEmpty) return null;

    final colors = AppColors.of(context);
    final isFineTypes = segment == TeamOwnerFinesSegments.fineTypes;

    // Same expandable FAB look as the match details and programme pages.
    return ExpandableFab(
      key: _addFabKey,
      distance: 64,
      expandVertically: true,
      expandedWidth: 280,
      openButtonKey: _addButtonKey(segment),
      heroTag: 'fine-box-add-fab',
      tooltip: _addLabel(segment),
      backgroundColor: AppColors.matchDetailsHeader,
      foregroundColor: colors.white,
      children: [
        for (final (index, action) in actions.indexed)
          FloatingActionButton.extended(
            key: ValueKey(
              isFineTypes
                  ? 'create-fine-type-fab-action'
                  : 'fine-box-add-action-$index',
            ),
            heroTag: 'fine-box-add-fab-action-$index',
            tooltip: action.label,
            backgroundColor: colors.surface,
            foregroundColor: colors.grass,
            onPressed: () {
              _addFabKey.currentState?.close();
              action.onPressed?.call();
            },
            icon: Icon(action.icon, size: 24),
            label: Text(action.label),
          ),
      ],
    );
  }

  Future<void> _openCreateFineType(List<FineTypeDetails> fineTypes) async {
    final result = await showCupertinoModalBottomSheet(
      expand: true,
      context: context,
      builder: (context) => CreateFineTypeModal(
        fineTypeDetailsList: fineTypes,
      ),
    );

    if (result == true) {
      _refreshFineTypes();
    }
  }

  Future<void> _openMobilePaySetup([String? initialValue]) async {
    final result = await showCupertinoModalBottomSheet(
      expand: false,
      context: context,
      builder: (context) => MobilePaySetupModal(initialValue: initialValue),
    );

    if (result == true) {
      await _refreshFineBox();
    }
  }

  void _togglePersonalFine(int fineId) {
    setState(() {
      if (_selectedPersonalFineIds.contains(fineId)) {
        _selectedPersonalFineIds.remove(fineId);
      } else {
        _selectedPersonalFineIds.add(fineId);
      }
    });
  }

  void _toggleAllPersonalFines(List<FineDetails> unpaidFines) {
    setState(() {
      if (_selectedPersonalFineIds.length == unpaidFines.length) {
        _selectedPersonalFineIds.clear();
      } else {
        _selectedPersonalFineIds
          ..clear()
          ..addAll(unpaidFines.map((fine) => fine.id));
      }
    });
  }

  Future<void> _markSelectedPersonalFinesPaid(
    int fineBoxId,
    List<FineDetails> selectedFines,
    int selectedAmount,
  ) async {
    if (selectedFines.isEmpty || selectedAmount <= 0) {
      return;
    }

    await FinesRepository.depositAmountToFineBox(
      fineBoxId,
      selectedAmount.toString(),
      selectedFines.map((fine) => fine.id).toList(),
    );
    AppAnalytics.logEvent(
      'fine_deposit_completed',
      parameters: {'fine_count': selectedFines.length},
    );
    if (mounted) {
      await _refreshFineBox();
    }
  }

  UserFineDetails? _findUserFineDetails(
    FineBoxDetails fineBox,
    UserDetails user,
  ) {
    for (final details in fineBox.userFineDetails) {
      if (details.userDetails.id == user.id) {
        return details;
      }
    }
    return null;
  }

  String _teamSubtitle(UserDetails user) {
    final teamTitle = user.teamDetails?.title;
    return teamTitle == null || teamTitle.isEmpty ? user.name : teamTitle;
  }
}

class _FineHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showBackButton;
  final Widget? trailing;

  const _FineHeader({
    required this.title,
    required this.subtitle,
    required this.showBackButton,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, Spacing.md),
      child: Row(
        children: [
          if (showBackButton) ...[
            CupertinoButton(
              minimumSize: const Size.square(32),
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.of(context).maybePop(),
              child: Icon(
                CupertinoIcons.arrow_left,
                color: appColors.dirt,
                size: 22,
              ),
            ),
            const SizedBox(width: Spacing.itemGap),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appTextStyles.pageTitle.copyWith(
                    color: appColors.dirt,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appTextStyles.body3
                      .copyWith(color: appColors.textSecondary),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// The match details tab menu, shared through [ExpandingSegmentedControl].
class _SegmentTabs extends StatelessWidget {
  final List<TeamOwnerFinesSegments> segments;
  final TeamOwnerFinesSegments selectedSegment;
  final ValueChanged<TeamOwnerFinesSegments> onChanged;

  const _SegmentTabs({
    required this.segments,
    required this.selectedSegment,
    required this.onChanged,
  });

  static IconData _icon(TeamOwnerFinesSegments segment) => switch (segment) {
        TeamOwnerFinesSegments.overview => Icons.info_outline_rounded,
        TeamOwnerFinesSegments.fineTypes => Icons.sell_outlined,
        TeamOwnerFinesSegments.personal => Icons.person_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        0,
        Spacing.md,
        Spacing.md,
      ),
      child: ExpandingSegmentedControl<TeamOwnerFinesSegments>(
        segments: [
          for (final segment in segments)
            ExpandingSegment(
              value: segment,
              keyName: 'fine-box-segment-${segment.name}',
              label: switch (segment) {
                TeamOwnerFinesSegments.overview => l10n.fineBoxSegmentOverview,
                TeamOwnerFinesSegments.fineTypes =>
                  l10n.fineBoxSegmentFineTypes,
                TeamOwnerFinesSegments.personal => l10n.fineBoxSegmentFines,
              },
              icon: _icon(segment),
            ),
        ],
        selected: selectedSegment,
        onChanged: onChanged,
      ),
    );
  }
}

/// Light grass hero: the money in the box right now with an animated
/// count-up, and below it what has come in, what is still owed and what has
/// been spent.
class _TeamHero extends StatelessWidget {
  /// What is in the box now: paid in, minus what has been taken out.
  final double inBox;

  /// Everything paid in so far, also the part that has since been spent.
  final double collected;

  /// Fines not paid yet. Not part of [inBox].
  final double outstanding;

  /// Taken out of the box; null hides the figure while nothing has been.
  final double? withdrawn;

  /// False before the first fine, when a paid percentage says nothing.
  final bool hasFines;

  /// Share of the fines' value that is paid, from 0 to 1.
  final double progress;

  /// Opens the overview of every player's fines.
  final VoidCallback onTap;

  const _TeamHero({
    required this.inBox,
    required this.collected,
    required this.outstanding,
    this.withdrawn,
    required this.hasFines,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;

    final hasActivity = hasFines || collected > 0 || withdrawn != null;
    // The unpaid part of the bar and its legend.
    final outstandingColor = Color.alphaBlend(
      appColors.divider.withValues(alpha: .55),
      appColors.surface,
    );

    final hero = _HeroShell(
      color: appColors.lightGrass,
      mascot: _thumbMascot,
      mascotColor: appColors.grass,
      header: [
        InFormEyebrow(
          label: l10n.fineBoxHeroEyebrow,
          color: appColors.surface,
        ),
        const SizedBox(height: Spacing.md),
        _CountUpAmount(
          key: const ValueKey('fine-box-in-box'),
          amount: inBox,
          color: appColors.dirt,
          unitColor: appColors.dirt,
        ),
        const SizedBox(height: Spacing.xs),
        Text(
          hasFines
              ? l10n.fineBoxPaidPercent((progress * 100).round())
              : l10n.fineBoxInBoxNow,
          style: appTextStyles.body3.copyWith(color: appColors.dirt),
        ),
      ],
      footer: [
        // A new box has nothing to break down yet.
        if (hasActivity) ...[
          _AnimatedProgressBar(
            value: progress,
            trackColor: outstandingColor,
            fillColor: appColors.grass,
          ),
          const SizedBox(height: Spacing.md),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: l10n.fineBoxCollected,
                  value: _kr(collected.round()),
                  dotColor: appColors.grass,
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: l10n.fineBoxOutstanding,
                  value: _kr(outstanding.round()),
                  dotColor: outstandingColor,
                ),
              ),
              if (withdrawn != null)
                Expanded(
                  child: _HeroStat(
                    label: l10n.fineBoxWithdrawn,
                    value: _kr(withdrawn!.round()),
                    dotColor: appColors.dirt,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Spacing.md),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.fineBoxHeroSeePlayers,
                style: appTextStyles.caption.copyWith(
                  color: appColors.dirt,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: appColors.dirt,
            ),
          ],
        ),
      ],
    );

    return _PressableTile(
      key: const ValueKey('fine-box-hero'),
      color: AppColors.transparent,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: hero,
    );
  }
}

/// Red-tinted hero for players who still owe the team.
class _PersonalDebtHero extends StatelessWidget {
  final int amount;
  final int unpaidCount;

  const _PersonalDebtHero({required this.amount, required this.unpaidCount});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;

    return _HeroShell(
      color: appColors.errorTint,
      mascot: _flagMascot,
      mascotColor: appColors.error,
      header: [
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            InFormEyebrow(
              label: l10n.fineBoxPersonalEyebrow,
              color: appColors.surface,
            ),
            InFormEyebrow(
              label: l10n.fineBoxUnpaidCount(unpaidCount),
              color: appColors.errorForeground,
              textColor: appColors.white,
            ),
          ],
        ),
        const SizedBox(height: Spacing.md),
        _CountUpAmount(
          amount: amount.toDouble(),
          color: appColors.dirt,
          unitColor: appColors.errorForeground,
        ),
        const SizedBox(height: Spacing.xs),
        Text(
          l10n.fineBoxPersonalOwed,
          style: appTextStyles.body3.copyWith(color: appColors.dirt),
        ),
      ],
    );
  }
}

class _DebtFreeHero extends StatelessWidget {
  const _DebtFreeHero();

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;

    return _HeroShell(
      color: appColors.lightGrass,
      mascot: _heartMascot,
      mascotColor: appColors.grass,
      header: [
        InFormEyebrow(
          label: l10n.fineBoxPersonalEyebrow,
          color: appColors.surface,
        ),
        const SizedBox(height: Spacing.md),
        Text(
          l10n.fineBoxDebtFreeTitle,
          style: appTextStyles.h2.copyWith(color: appColors.dirt),
        ),
        const SizedBox(height: Spacing.xs),
        Text(
          l10n.fineBoxDebtFreeBody,
          style: appTextStyles.body3.copyWith(color: appColors.dirt),
        ),
      ],
    );
  }
}

/// A panel with the main figure on [color] and any details on white below,
/// so the colour points at the figure instead of filling the screen.
class _HeroShell extends StatelessWidget {
  final Color color;
  final String mascot;
  final Color mascotColor;
  final List<Widget> header;
  final List<Widget> footer;

  const _HeroShell({
    required this.color,
    required this.mascot,
    required this.mascotColor,
    required this.header,
    this.footer = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusLargeIncreased),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: color,
            child: Stack(
              children: [
                Positioned(
                  top: 8,
                  right: -6,
                  child: _FloatingMascot(asset: mascot, color: mascotColor),
                ),
                Padding(
                  padding: const EdgeInsets.all(Spacing.lg - 4).copyWith(
                    right: Spacing.lg - 4 + 96,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: header,
                  ),
                ),
              ],
            ),
          ),
          if (footer.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.lg - 4,
                vertical: Spacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: footer,
              ),
            ),
        ],
      ),
    );
  }
}

/// Mascot that drifts gently up and down to give the hero some life.
class _FloatingMascot extends StatefulWidget {
  final String asset;
  final Color color;

  const _FloatingMascot({required this.asset, required this.color});

  @override
  State<_FloatingMascot> createState() => _FloatingMascotState();
}

class _FloatingMascotState extends State<_FloatingMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final mascot = InFormMascot(
      asset: widget.asset,
      size: 108,
      color: widget.color,
    );
    if (reduceMotion) return mascot;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -6 * t),
          child: Transform.rotate(angle: (t - .5) * .08, child: child),
        );
      },
      child: mascot,
    );
  }
}

class _CountUpAmount extends StatelessWidget {
  final double amount;
  final Color color;
  final Color unitColor;

  const _CountUpAmount({
    super.key,
    required this.amount,
    required this.color,
    required this.unitColor,
  });

  @override
  Widget build(BuildContext context) {
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: amount),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _thousands(value.round()),
                style: appTextStyles.h2.copyWith(
                  color: color,
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'kr',
                style: appTextStyles.subtitle1.copyWith(color: unitColor),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedProgressBar extends StatelessWidget {
  final double value;
  final Color trackColor;
  final Color fillColor;

  const _AnimatedProgressBar({
    required this.value,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
      child: Container(
        height: 10,
        color: trackColor,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, animated, _) => FractionallySizedBox(
            widthFactor: animated,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final Color dotColor;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: appTextStyles.caption.copyWith(color: appColors.dirt),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: appTextStyles.subtitle1.copyWith(
                  color: appColors.dirt,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PressableTile extends StatefulWidget {
  final Widget child;
  final Color color;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  const _PressableTile({
    super.key,
    required this.child,
    required this.color,
    required this.onTap,
    required this.padding,
  });

  @override
  State<_PressableTile> createState() => _PressableTileState();
}

class _PressableTileState extends State<_PressableTile> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? .96 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Classic three-step podium: second, first and third place.
class _FinePodium extends StatelessWidget {
  final List<_UserFineSummary> leaders;
  final ValueChanged<_UserFineSummary>? onSelect;

  const _FinePodium({required this.leaders, this.onSelect});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    _UserFineSummary? at(int index) =>
        index < leaders.length ? leaders[index] : null;

    return InFormPanel(
      padding: const EdgeInsets.fromLTRB(
        Spacing.itemGap,
        Spacing.lg,
        Spacing.itemGap,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _PodiumColumn(
            summary: at(1),
            onSelect: onSelect,
            place: 2,
            blockHeight: 64,
            accent: appColors.sky,
            onAccent: appColors.white,
          ),
          const SizedBox(width: Spacing.sm),
          _PodiumColumn(
            summary: at(0),
            onSelect: onSelect,
            place: 1,
            blockHeight: 92,
            accent: appColors.grass,
            onAccent: appColors.white,
          ),
          const SizedBox(width: Spacing.sm),
          _PodiumColumn(
            summary: at(2),
            onSelect: onSelect,
            place: 3,
            blockHeight: 46,
            accent: appColors.sunset,
            onAccent: appColors.dirt,
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final _UserFineSummary? summary;
  final ValueChanged<_UserFineSummary>? onSelect;
  final int place;
  final double blockHeight;
  final Color accent;
  final Color onAccent;

  const _PodiumColumn({
    required this.summary,
    required this.onSelect,
    required this.place,
    required this.blockHeight,
    required this.accent,
    required this.onAccent,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final leader = place == 1;
    final summary = this.summary;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: summary == null || onSelect == null
            ? null
            : () => onSelect!(summary),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (summary != null) ...[
              if (leader)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.xs),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: appColors.sunset,
                    size: 24,
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent, width: 2.5),
                ),
                child: InFormAvatar(
                  name: summary.user.name,
                  radius: leader ? 28 : 22,
                ),
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                _firstName(summary.user.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appTextStyles.bodyBold.copyWith(
                  color: appColors.dirt,
                  fontSize: leader ? 16 : 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _kr(summary.unpaidAmount),
                style: appTextStyles.caption.copyWith(
                  color: appColors.errorForeground,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: Spacing.sm),
            ],
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: summary == null ? 12 : blockHeight),
              duration: Duration(milliseconds: 700 + (3 - place) * 120),
              curve: Curves.easeOutBack,
              builder: (context, height, _) => Container(
                height: math.max(0, height),
                width: double.infinity,
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.only(top: Spacing.sm),
                decoration: BoxDecoration(
                  color: summary == null ? appColors.offWhite : accent,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(Spacing.borderRadiusMedium),
                  ),
                ),
                child: summary == null || height < 32
                    ? null
                    : Text(
                        '$place',
                        style: appTextStyles.h5.copyWith(
                          color: onAccent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Surface panel that stacks rows with hairline dividers between them.
class _GroupedPanel extends StatelessWidget {
  final List<Widget> children;

  const _GroupedPanel({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return InFormPanel(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Spacing.borderRadiusLarge),
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              children[index],
              if (index < children.length - 1)
                Divider(
                  height: 1,
                  indent: Spacing.md,
                  endIndent: Spacing.md,
                  color: appColors.divider.withValues(alpha: .4),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecentFineRow extends StatelessWidget {
  final _FineRowData row;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onMarkPaid;

  const _RecentFineRow({
    required this.row,
    this.onTap,
    this.onDelete,
    this.onMarkPaid,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final paid = row.fine.hasBeenPaid;

    return InkWell(
      key: ValueKey('fine-row-${row.fine.id}'),
      onTap: onTap,
      child: Padding(
        padding: Spacing.listItemPadding,
        child: Row(
          children: [
            InFormAvatar(name: row.user.name, radius: 19),
            const SizedBox(width: Spacing.itemGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appTextStyles.bodyBold.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${row.fine.fineTypeDetails.title} · ${_relativeDate(row.fine.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appTextStyles.caption
                        .copyWith(color: appColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Spacing.sm),
            _AmountPill(
              amount: row.fine.owedAmount,
              paid: paid,
              paidLabel: l10n.fineBoxPaidBadge,
            ),
            if (onMarkPaid != null)
              IconButton(
                key: ValueKey('mark-paid-fine-${row.fine.id}'),
                tooltip: l10n.fineBoxMarkPaid,
                onPressed: onMarkPaid,
                icon: Icon(
                  CupertinoIcons.checkmark_circle,
                  color: appColors.successForeground,
                  size: 22,
                ),
              ),
            if (onDelete != null)
              IconButton(
                key: ValueKey('delete-fine-${row.fine.id}'),
                tooltip: l10n.fineBoxDeleteFine,
                onPressed: onDelete,
                icon: Icon(
                  CupertinoIcons.delete,
                  color: appColors.errorForeground,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WithdrawalRow extends StatelessWidget {
  final FineBoxWithdrawal withdrawal;

  const _WithdrawalRow({required this.withdrawal});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final details = [
      withdrawal.userName ?? l10n.fineBoxWithdrawalUnknownUser,
      _relativeDate(withdrawal.createdAt),
    ].join(' · ');

    return Padding(
      padding: Spacing.listItemPadding,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: appColors.offWhite,
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.arrow_up_circle,
              color: appColors.dirt,
              size: 20,
            ),
          ),
          const SizedBox(width: Spacing.itemGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  withdrawal.note ?? l10n.fineBoxWithdrawalNoNote,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appTextStyles.bodyBold.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appTextStyles.caption
                      .copyWith(color: appColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Text(
            '-${_kr(withdrawal.amount.round())}',
            style: appTextStyles.caption.copyWith(
              color: appColors.dirt,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountPill extends StatelessWidget {
  final int amount;
  final bool paid;
  final String paidLabel;

  const _AmountPill({
    required this.amount,
    required this.paid,
    required this.paidLabel,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _kr(amount),
          style: appTextStyles.bodyBold.copyWith(
            color: paid ? appColors.textSecondary : appColors.errorForeground,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (paid) ...[
          const SizedBox(height: 3),
          Text(
            paidLabel,
            style: appTextStyles.caption.copyWith(
              color: appColors.successForeground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectableFineRow extends StatelessWidget {
  final FineDetails fine;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableFineRow({
    required this.fine,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Semantics(
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          color: selected ? appColors.lightGrass55 : AppColors.transparent,
          padding: Spacing.listItemPadding,
          child: Row(
            children: [
              _SelectionDot(selected: selected),
              const SizedBox(width: Spacing.itemGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fine.fineTypeDetails.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: appTextStyles.bodyBold.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _fineSubline(fine),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: appTextStyles.caption
                          .copyWith(color: appColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Text(
                _kr(fine.owedAmount),
                style: appTextStyles.bodyBold.copyWith(
                  color: selected
                      ? appColors.successForeground
                      : appColors.errorForeground,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionDot extends StatelessWidget {
  final bool selected;

  const _SelectionDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: selected ? appColors.grass : AppColors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? appColors.grass : appColors.grey4,
          width: 2,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Icon(CupertinoIcons.checkmark, color: appColors.white, size: 14),
      ),
    );
  }
}

class _HistoryFineRow extends StatelessWidget {
  final FineDetails fine;
  final VoidCallback? onTap;

  const _HistoryFineRow({required this.fine, this.onTap});

  @override
  Widget build(BuildContext context) {
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: Spacing.listItemPadding,
        child: Row(
          children: [
            _DateBadge(date: fine.createdAt),
            const SizedBox(width: Spacing.itemGap),
            Expanded(
              child: Text(
                fine.fineTypeDetails.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appTextStyles.bodyBold.copyWith(fontSize: 15),
              ),
            ),
            const SizedBox(width: Spacing.sm),
            _AmountPill(
              amount: fine.owedAmount,
              paid: true,
              paidLabel: l10n.fineBoxPaidBadge,
            ),
          ],
        ),
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  final DateTime date;

  const _DateBadge({required this.date});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: appColors.offWhite,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
      ),
      child: Column(
        children: [
          Text(
            date.day.toString().padLeft(2, '0'),
            style: appTextStyles.bodyBold.copyWith(
              color: appColors.dirt,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            DateHelper.getShortMonthName(date),
            style: appTextStyles.caption.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FineTypeRow extends StatefulWidget {
  final FineTypeDetails fineType;
  final VoidCallback onDeleted;

  const _FineTypeRow({
    required this.fineType,
    required this.onDeleted,
  });

  @override
  State<_FineTypeRow> createState() => _FineTypeRowState();
}

class _FineTypeRowState extends State<_FineTypeRow> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final localizations = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        Spacing.itemGap,
        Spacing.xs,
        Spacing.itemGap,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: appColors.lightGrass55,
              borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
            ),
            child: Icon(CupertinoIcons.tag, color: appColors.grass, size: 20),
          ),
          const SizedBox(width: Spacing.itemGap),
          Expanded(
            child: Text(
              widget.fineType.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: appTextStyles.bodyBold.copyWith(fontSize: 15),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: appColors.offWhite,
              borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
            ),
            child: Text(
              _kr(widget.fineType.defaultAmount),
              style: appTextStyles.caption.copyWith(
                color: appColors.dirt,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: localizations.fineTypeDeleteIconLabel,
            child: CupertinoButton(
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
              onPressed: _isDeleting ? null : _confirmDelete,
              child: _isDeleting
                  ? AppSpinner(color: appColors.error)
                  : Icon(
                      CupertinoIcons.trash,
                      color: appColors.grey5,
                      size: 20,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final localizations = AppLocalizations.of(context)!;

    final shouldDelete = await showAdaptiveDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog.adaptive(
            title: Text(localizations.fineTypeDeleteTitle),
            content: Text(
                localizations.fineTypeDeleteMessage(widget.fineType.title)),
            actions: [
              AppDialogAction(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(localizations.commonCancel),
              ),
              AppDialogAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(localizations.commonDelete),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldDelete || !mounted) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await FinesRepository.deleteFineType(widget.fineType.id);
      AppAnalytics.logEvent('fine_type_deleted');

      if (mounted) {
        widget.onDeleted();
      }
    } on FineTypeInUseException {
      if (mounted) {
        await _showDeleteFailure(localizations.fineTypeDeleteInUseMessage);
      }
    } catch (_) {
      if (mounted) {
        await _showDeleteFailure(localizations.fineTypeDeleteFailureMessage);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<void> _showDeleteFailure(String message) {
    final localizations = AppLocalizations.of(context)!;

    return showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(localizations.fineTypeDeleteFailureTitle),
        content: Text(message),
        actions: [
          AppDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(localizations.commonOk),
          ),
        ],
      ),
    );
  }
}

class _MobilePaySetupPanel extends StatelessWidget {
  final bool canManageTeam;
  final VoidCallback? onSetup;
  final bool framed;
  final String? configuredBox;

  const _MobilePaySetupPanel({
    required this.canManageTeam,
    required this.onSetup,
    this.framed = true,
    this.configuredBox,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final isConfigured = configuredBox?.trim().isNotEmpty ?? false;

    final icon = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: appColors.lightSky55,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusMedium),
      ),
      child: Icon(CupertinoIcons.creditcard, color: appColors.sky, size: 20),
    );

    // Once the Box is set up the owner only needs a compact status row.
    if (isConfigured && framed) {
      return InFormPanel(
        padding: const EdgeInsets.fromLTRB(
          Spacing.md,
          Spacing.itemGap,
          Spacing.xs,
          Spacing.itemGap,
        ),
        child: Row(
          children: [
            icon,
            const SizedBox(width: Spacing.itemGap),
            Expanded(
              child: Text(
                l10n.fineBoxMobilePayConnected,
                style: appTextStyles.bodyBold.copyWith(fontSize: 15),
              ),
            ),
            Icon(
              CupertinoIcons.checkmark_seal_fill,
              color: appColors.grass,
              size: 20,
            ),
            if (canManageTeam && onSetup != null)
              Semantics(
                button: true,
                label: l10n.mobilePayBoxEdit,
                child: CupertinoButton(
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.zero,
                  onPressed: onSetup,
                  child: Icon(
                    CupertinoIcons.pencil,
                    color: appColors.grey5,
                    size: 20,
                  ),
                ),
              )
            else
              const SizedBox(width: Spacing.itemGap),
          ],
        ),
      );
    }

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        icon,
        const SizedBox(width: Spacing.itemGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isConfigured
                    ? l10n.mobilePayBoxTitle
                    : l10n.mobilePayBoxMissing,
                style: appTextStyles.bodyBold.copyWith(fontSize: 15),
              ),
              const SizedBox(height: Spacing.xs),
              Text(
                canManageTeam
                    ? l10n.mobilePayBoxInstructions
                    : l10n.mobilePayBoxOwnerRequired,
                style: appTextStyles.body3.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
              if (canManageTeam && onSetup != null) ...[
                const SizedBox(height: Spacing.itemGap),
                InFormPill(
                  label: isConfigured
                      ? l10n.mobilePayBoxEdit
                      : l10n.mobilePayBoxAdd,
                  icon: isConfigured
                      ? CupertinoIcons.pencil
                      : CupertinoIcons.plus,
                  selected: true,
                  selectedColor: appColors.sky,
                  onTap: onSetup!,
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return framed
        ? InFormPanel(
            color: appColors.lightSky55,
            child: content,
          )
        : content;
  }
}

class _PaymentPanel extends StatelessWidget {
  final int selectedCount;
  final int selectedAmount;
  final String userName;
  final String? mobilePayBoxId;
  final bool canManageTeam;
  final VoidCallback? onSetupMobilePay;
  final Future<void> Function()? onBeforeMobilePay;
  final VoidCallback onMobilePayFailed;
  final VoidCallback? onCashPaid;

  const _PaymentPanel({
    required this.selectedCount,
    required this.selectedAmount,
    required this.userName,
    required this.mobilePayBoxId,
    required this.canManageTeam,
    required this.onSetupMobilePay,
    required this.onBeforeMobilePay,
    required this.onMobilePayFailed,
    required this.onCashPaid,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final hasBox = mobilePayBoxId?.trim().isNotEmpty ?? false;

    return InFormPanel(
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  l10n.fineBoxSelectedCount(selectedCount),
                  style: appTextStyles.body3.copyWith(
                    color: appColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: child,
                ),
                child: Text(
                  _kr(selectedAmount),
                  key: ValueKey(selectedAmount),
                  style: appTextStyles.sectionHeader.copyWith(
                    color: appColors.dirt,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.itemGap),
          if (!hasBox)
            _MobilePaySetupPanel(
              canManageTeam: canManageTeam,
              onSetup: onSetupMobilePay,
              framed: false,
            )
          else
            MobilePayButton(
              amount: selectedAmount,
              message: AppLocalizations.of(context)!.uiFines(userName),
              mobilePayBoxId: mobilePayBoxId,
              buttonText: l10n.mobilePayDeposit,
              outlined: false,
              width: double.infinity,
              onBeforeOpen: onBeforeMobilePay,
              onOpenFailed: onMobilePayFailed,
            ),
          const SizedBox(height: Spacing.sm),
          Center(
            child: CupertinoButton(
              minimumSize: const Size(0, 36),
              padding: EdgeInsets.zero,
              onPressed: onCashPaid,
              child: Text(
                l10n.fineBoxMarkCashPaid,
                style: appTextStyles.caption.copyWith(
                  color: onCashPaid == null
                      ? appColors.textSecondary.withValues(alpha: .45)
                      : appColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MascotMessage extends StatelessWidget {
  final String text;
  final String mascot;
  final Color color;

  /// Defaults to the text colour.
  final Color? mascotColor;

  /// Space kept free after the text.
  final double endInset;

  const _MascotMessage({
    required this.text,
    required this.mascot,
    required this.color,
    this.mascotColor,
    this.endInset = 0,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return InFormPanel(
      color: color,
      padding: const EdgeInsets.all(Spacing.md),
      child: Row(
        children: [
          InFormMascot(
            asset: mascot,
            size: 64,
            color: mascotColor ?? appColors.dirt,
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Text(
              text,
              style: appTextStyles.body.copyWith(color: appColors.dirt),
            ),
          ),
          SizedBox(width: endInset),
        ],
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  final String text;

  const _EmptyPanel({required this.text});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return InFormPanel(
      padding: const EdgeInsets.all(Spacing.md + 2),
      child: Text(
        text,
        style: appTextStyles.body3.copyWith(color: appColors.textSecondary),
      ),
    );
  }
}

class _UserFineSummary {
  final UserDetails user;
  final int fineCount;
  final int unpaidAmount;
  final int paidAmount;

  const _UserFineSummary({
    required this.user,
    required this.fineCount,
    required this.unpaidAmount,
    required this.paidAmount,
  });
}

class _FineRowData {
  final UserDetails user;
  final FineDetails fine;

  const _FineRowData({required this.user, required this.fine});
}

List<_UserFineSummary> _userFineSummaries(List<UserFineDetails> details) {
  return details.map((userFine) {
    final unpaid = userFine.fineDetailsList
        .where((fine) => !fine.hasBeenPaid)
        .fold<int>(0, (sum, fine) => sum + fine.owedAmount);
    final paid = userFine.fineDetailsList
        .where((fine) => fine.hasBeenPaid)
        .fold<int>(0, (sum, fine) => sum + fine.owedAmount);
    return _UserFineSummary(
      user: userFine.userDetails,
      fineCount: userFine.fineDetailsList.length,
      unpaidAmount: unpaid,
      paidAmount: paid,
    );
  }).toList();
}

List<_FineRowData> _fineRows(List<UserFineDetails> details) {
  return details
      .expand((userFine) => userFine.fineDetailsList.map(
            (fine) => _FineRowData(user: userFine.userDetails, fine: fine),
          ))
      .toList();
}

/// Danish-style thousands grouping, e.g. 12500 -> 12.500.
String _thousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String _kr(int amount) => '${_thousands(amount)} kr';

String _firstName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return currentL10n.matchEventPlayer;
  }
  return trimmed.split(RegExp(r'\s+')).first;
}

String _fineSubline(FineDetails fine) {
  final note = fine.note?.trim();
  final opponent = fine.match?.opponent;
  return [
    '${fine.createdAt.day.toString().padLeft(2, '0')}. '
        '${DateHelper.getShortMonthName(fine.createdAt)}',
    if (opponent != null && opponent.isNotEmpty)
      currentL10n.fineMatchAgainst(opponent),
    if (note != null && note.isNotEmpty) note,
  ].join(' · ');
}

String _relativeDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final fineDay = DateTime(date.year, date.month, date.day);
  final days = today.difference(fineDay).inDays;
  if (days <= 0) {
    final minutes = now.difference(date).inMinutes;
    if (minutes < 1) return currentL10n.relativeJustNow;
    if (minutes < 60) return currentL10n.relativeMinutesAgo(minutes);
    final hours = minutes ~/ 60;
    return hours == 1 ? currentL10n.ui1HourAgo : currentL10n.uiHoursAgo(hours);
  }
  if (days == 1) {
    return currentL10n.uiYesterday;
  }
  return currentL10n.uiDaysAgo(days);
}
