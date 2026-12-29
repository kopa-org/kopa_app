import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/adaptive/platform.dart';
import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/button/round_icon_button.dart';
import 'package:kopa/component/button/tab_bar_add_button.dart';
import 'package:kopa/component/fines/fine_close_page.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/cubits/pending_mobile_payment_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/team_fines/deposit_modal.dart';
import 'package:kopa/page/team_fines/fine_admins_page.dart';
import 'package:kopa/page/team_fines/fine_box_menu.dart';
import 'package:kopa/page/team_fines/fine_box_sections.dart';
import 'package:kopa/page/team_fines/fine_box_view.dart';
import 'package:kopa/page/team_fines/fine_format.dart';
import 'package:kopa/page/team_fines/fine_history_page.dart';
import 'package:kopa/page/team_fines/fine_pay_sheet.dart';
import 'package:kopa/page/team_fines/fine_types_page.dart';
import 'package:kopa/page/team_fines/give_fines_page.dart';
import 'package:kopa/page/team_fines/mobile_pay_link_page.dart';
import 'package:kopa/page/team_fines/withdraw_modal.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

/// The team's fine box. Everybody sees what they owe and what is in the box;
/// fine managers also collect, give fines and look after the settings.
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
  final _cubit = FineBoxCubit()..load();
  final _menuKey = GlobalKey();

  /// The names behind "Bødeadmins" in the menu, once they are known.
  List<UserDetails>? _admins;

  @override
  void initState() {
    super.initState();
    if (widget.showBackButton) TeamFinesPage.logOpened();
    _loadAdmins();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _loadAdmins() async {
    final user = context.read<AuthCubit>().state.user;
    if (user == null || !user.canManageTeam) return;
    try {
      final squad = await UsersRepository.getSquad();
      if (!mounted) return;
      setState(() {
        final admins = squad.where((member) => member.canManageFines);
        _admins = [
          ...admins.where((member) => member.id == user.id),
          ...admins.where((member) => member.id != user.id),
        ];
      });
    } catch (_) {
      // The menu then says what the page is for instead of who they are.
    }
  }

  Future<void> _openMenu(UserDetails user) async {
    final l10n = AppLocalizations.of(context)!;
    final button = _menuKey.currentContext?.findRenderObject() as RenderBox?;
    if (button == null) return;
    final types = _cubit.state.fineTypes;
    final prices = [for (final type in types) type.defaultAmount]..sort();
    final admins = _admins;

    final action = await showFineBoxMenu(
      context,
      anchor: button.localToGlobal(Offset.zero) & button.size,
      items: [
        FineBoxMenuItem(
          action: FineBoxMenuAction.link,
          icon: KopaIcons.link,
          title: l10n.fineLinkTitle,
          subtitle: l10n.fineLinkSubtitle,
        ),
        FineBoxMenuItem(
          action: FineBoxMenuAction.types,
          icon: KopaIcons.list,
          title: l10n.fineTypesTitle,
          subtitle: types.isEmpty
              ? l10n.fineTypesNone
              : l10n.fineTypesCount(
                  types.length,
                  prices.first == prices.last
                      ? l10n.amountKroner(prices.first)
                      : l10n.fineTypesPriceRange(prices.first, prices.last),
                ),
        ),
        if (user.canManageTeam)
          FineBoxMenuItem(
            action: FineBoxMenuAction.admins,
            icon: KopaIcons.addPlayer,
            title: l10n.fineAdminsTitle,
            subtitle: admins == null
                ? l10n.fineAdminsSubtitle
                : fineNames(l10n, [
                    for (final admin in admins) fineName(l10n, admin, user.id),
                  ]),
          ),
        FineBoxMenuItem(
          action: FineBoxMenuAction.deposit,
          icon: KopaIcons.plus,
          title: l10n.fineBoxDeposit,
          subtitle: l10n.fineDepositSubtitle,
        ),
        FineBoxMenuItem(
          action: FineBoxMenuAction.withdraw,
          icon: KopaIcons.minus,
          title: l10n.fineBoxWithdraw,
          subtitle: l10n.fineWithdrawSubtitle,
        ),
        FineBoxMenuItem(
          action: FineBoxMenuAction.spending,
          icon: KopaIcons.coin,
          title: l10n.fineSpendingTitle,
          subtitle: l10n.fineSpendingSubtitle,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case FineBoxMenuAction.link:
        await _openLink();
      case FineBoxMenuAction.types:
        await openFinePage<void>(context, const FineTypesPage());
      case FineBoxMenuAction.admins:
        await _openAdmins(user);
      case FineBoxMenuAction.deposit:
        await _openDeposit();
      case FineBoxMenuAction.withdraw:
        await _openWithdraw();
      case FineBoxMenuAction.spending:
        await _openSpending();
    }
  }

  Future<void> _openLink() => openFinePage<bool>(
        context,
        MobilePayLinkPage(initialValue: _cubit.state.fineBox?.mobilePayBoxId),
      );

  Future<void> _openAdmins(UserDetails user) async {
    final teamId = user.teamDetails?.id;
    if (!user.canManageTeam || teamId == null) return;
    await openFinePage<void>(
      context,
      FineAdminsPage(teamId: teamId, currentUserId: user.id),
    );
    if (mounted) await _loadAdmins();
  }

  Future<void> _openDeposit() async {
    final fineBox = _cubit.state.fineBox;
    if (fineBox == null) return;
    AppAnalytics.logEvent('fine_deposit_started');
    await showCupertinoModalBottomSheet<String>(
      expand: true,
      context: context,
      useRootNavigator: true,
      builder: (context) => DepositModal(
        fineBoxId: fineBox.id,
        mobilePayBoxId: fineBox.mobilePayBoxId,
        outstanding: AppLocalizations.of(context)!
            .amountKroner(fineBox.totalOwedAmount.round()),
      ),
    );
  }

  Future<void> _openWithdraw() async {
    final fineBox = _cubit.state.fineBox;
    if (fineBox == null) return;
    AppAnalytics.logEvent('fine_withdraw_started');
    await showCupertinoModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      builder: (context) => WithdrawModal(currentAmount: fineBox.currentAmount),
    );
  }

  Future<void> _openSpending() => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => FineSpendingPage(cubit: _cubit)),
      );

  Future<void> _pay(UserDetails user, List<FineDetails> unpaid) async {
    final fineBox = _cubit.state.fineBox;
    if (fineBox == null) return;
    final setLink = await showFinePaySheet(
      context,
      fineBoxId: fineBox.id,
      fines: unpaid,
      userName: user.name,
      mobilePayBoxId: fineBox.mobilePayBoxId,
      canSetLink: user.canManageFines,
      pendingPayment: context.read<PendingMobilePaymentCubit>(),
    );
    if (setLink == true && mounted) await _openLink();
  }

  Future<void> _openHistory(
    UserDetails user, {
    required String title,
    int? userId,
    bool othersOnly = false,
  }) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FineHistoryPage(
            cubit: _cubit,
            title: title,
            userId: userId,
            othersOnly: othersOnly,
            currentUserId: user.id,
            canManage: user.canManageFines,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final user = context.select((AuthCubit cubit) => cubit.state.user);
    if (user == null) return const SizedBox.shrink();

    final giveFine = AddAction(
      label: l10n.fineBoxGiveFine,
      icon: CupertinoIcons.add,
      onPressed: () => openGiveFines(context),
    );
    final actions = user.canManageFines ? [giveFine] : const <AddAction>[];
    final onIos = usesNavBarAddButton(context);
    // iOS's "+" sits in the tab bar, or in the header when this page is
    // opened without one. Android gets the floating button instead.
    final fab = onIos || actions.isEmpty
        ? null
        : FloatingActionButton(
            key: const ValueKey('fine-box-add'),
            heroTag: 'fine-box-add',
            tooltip: giveFine.label,
            onPressed: giveFine.onPressed,
            child: KopaIcon(KopaIcons.plus, size: 26, color: colors.white),
          );

    final body = TabBarAddActions(
      buttonKey: const ValueKey('fine-box-add'),
      label: giveFine.label,
      actions: actions,
      child: RefreshIndicator.adaptive(
        color: colors.grass,
        onRefresh: () => _cubit.load(showLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            mainTabBottomContentPadding(context) +
                24 +
                (fab == null ? 0 : floatingButtonClearance),
          ),
          children: [
            _Header(
              showBackButton: widget.showBackButton,
              trailing: [
                if (actions.isNotEmpty &&
                    onIos &&
                    !usesTabBarAddButton(context))
                  RoundIconButton(
                    key: const ValueKey('fine-box-add'),
                    icon: KopaIcons.plus,
                    label: giveFine.label,
                    onPressed: giveFine.onPressed,
                  ),
                if (user.canManageFines)
                  RoundIconButton(
                    key: _menuKey,
                    icon: KopaIcons.more,
                    label: l10n.fineAdministration,
                    onPressed: () => _openMenu(user),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            FineBoxView(
              cubit: _cubit,
              builder: (context, state, fineBox) => FineBoxSections(
                cubit: _cubit,
                state: state,
                fineBox: fineBox,
                user: user,
                onPay: (unpaid) => _pay(user, unpaid),
                onSpending: _openSpending,
                onSeeOwn: () => _openHistory(
                  user,
                  title: l10n.fineYours,
                  userId: user.id,
                ),
                onSeePlayer: (player) => _openHistory(
                  user,
                  title: player.name,
                  userId: player.id,
                ),
                onSeeAll: () => _openHistory(
                  user,
                  title: user.canManageFines
                      ? l10n.fineBoxAllFinesTitle
                      : l10n.fineOthers,
                  othersOnly: !user.canManageFines,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // As a main tab the button must clear the bottom navigation bar, which
    // the tab scaffold handles.
    if (!widget.showBackButton) {
      return PageScaffold.tab(
        title: l10n.fineBoxTitle,
        showTopBar: false,
        backgroundColor: colors.background,
        floatingActionButton: fab,
        body: body,
      );
    }
    return PageScaffold(
      title: l10n.fineBoxTitle,
      showBackButton: true,
      showTopBar: false,
      useBottomSafeArea: false,
      backgroundColor: colors.background,
      floatingActionButton: fab,
      body: body,
    );
  }
}

class _Header extends StatelessWidget {
  final bool showBackButton;
  final List<Widget> trailing;

  const _Header({required this.showBackButton, required this.trailing});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        spacing: 8,
        children: [
          if (showBackButton)
            IconButton(
              tooltip: AppLocalizations.of(context)!.uiBack,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(appBackIcon(context)),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Semantics(
                header: true,
                // One long word: large text shrinks to fit rather than
                // breaking in the middle of it.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    AppLocalizations.of(context)!.fineBoxTitle,
                    style: styles.pageTitle,
                  ),
                ),
              ),
            ),
          ),
          ...trailing,
        ],
      ),
    );
  }
}
