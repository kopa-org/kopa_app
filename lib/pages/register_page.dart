import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/auth_state.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/pages/start/start_controls.dart';
import 'package:kopa/pages/start/start_scaffold.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/pages/start/start_step.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The new player's name, then email and password. Coming from an invitation
/// link, the team's welcome is shown first.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late StartStep _step;

  bool get _nameReady => _nameController.text.trim().isNotEmpty;
  bool get _passwordReady => _passwordController.text.trim().length >= 6;
  bool get _accountReady =>
      _passwordReady &&
      RegExp(r'^\S+@\S+\.\S+$').hasMatch(_emailController.text.trim());

  static bool _hasInvitation(OnboardingState state) =>
      state.inviteToken != null &&
      state.teamTitle?.trim().isNotEmpty == true &&
      state.status != OnboardingStatus.failure;

  @override
  void initState() {
    super.initState();
    final invitation = context.read<OnboardingCubit>().state;
    _step = _hasInvitation(invitation) ? StartStep.invited : StartStep.name;
    _fillIn(invitation);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _fillIn(OnboardingState invitation) {
    if (invitation.email != null) _emailController.text = invitation.email!;
    if (invitation.name != null) _nameController.text = invitation.name!;
  }

  void _toAccount() {
    if (_nameReady) setState(() => _step = StartStep.account);
  }

  void _register() {
    final auth = context.read<AuthCubit>();
    if (!_accountReady || auth.state.status == AuthStatus.loading) return;
    auth.register(
      _nameController.text.trim(),
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );
  }

  /// The step before this one, or null when this is the first.
  StartStep? get _previous => switch (_step) {
        StartStep.account => StartStep.name,
        StartStep.name
            when _hasInvitation(context.read<OnboardingCubit>().state) =>
          StartStep.invited,
        _ => null,
      };

  void _back() {
    if (context.read<AuthCubit>().state.status == AuthStatus.loading) return;
    final previous = _previous;
    if (previous != null) {
      setState(() => _step = previous);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.welcome);
    }
  }

  void _onInvitationChanged(OnboardingState state) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (state.status == OnboardingStatus.validated) {
      setState(() {
        _fillIn(state);
        // The link was checked before anything was typed.
        if (_step == StartStep.name && _hasInvitation(state)) {
          _step = StartStep.invited;
        }
      });
    } else if (state.status == OnboardingStatus.failure) {
      setState(() {
        if (_step == StartStep.invited) _step = StartStep.name;
      });
      AppMessenger.of(context).show(
        state.errorMessage ??
            AppLocalizations.of(context)!.uiCouldNotJoinTheTeam,
        tone: AppMessageTone.error,
      );
    }
  }

  void _onAuthChanged(AuthState state) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (state.status == AuthStatus.failure) {
      AppMessenger.of(context).show(
        state.errorMessage ??
            AppLocalizations.of(context)!.uiRegistrationFailed,
        tone: AppMessageTone.error,
      );
    } else if (state.status == AuthStatus.authenticated) {
      // Not a push: with the register page underneath, the router would send
      // a player who gets a team home before the welcome is shown.
      context.go(AppRouter.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listener: (_, state) => _onAuthChanged(state),
        ),
        BlocListener<OnboardingCubit, OnboardingState>(
          listener: (_, state) => _onInvitationChanged(state),
        ),
      ],
      child: Builder(builder: (context) {
        final loading = context.select(
          (AuthCubit auth) => auth.state.status == AuthStatus.loading,
        );
        final invitation = context.watch<OnboardingCubit>().state;
        final invited = _hasInvitation(invitation);

        return PopScope(
          canPop: _previous == null && !loading,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: switch (_step) {
            StartStep.invited => StartScaffold(
                step: StartStep.invited,
                shirt: const StartShirt.vacant(),
                title: l10n.startInvitedTitle(invitation.teamTitle ?? ''),
                text: l10n.startInvitedText,
                actions: [
                  StartButton(
                    label: l10n.startTakePlace,
                    onPressed: () => setState(() => _step = StartStep.name),
                  ),
                  StartButton(
                    label: l10n.startHaveAccount,
                    kind: StartButtonKind.secondary,
                    onPressed: () => context.push(AppRouter.login),
                  ),
                ],
              ),
            StartStep.account => StartScaffold(
                step: StartStep.account,
                shirt: StartShirt(name: _nameController.text),
                title: l10n.startAccountTitle(
                  firstNameOf(_nameController.text.trim()),
                ),
                progress: invited ? .40 : .28,
                onBack: _back,
                children: [
                  AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StartField(
                          key: const ValueKey('register-email'),
                          label: l10n.forgotPasswordEmail,
                          controller: _emailController,
                          hint: l10n.startEmailHint,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [
                            AutofillHints.username,
                            AutofillHints.email,
                          ],
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 16),
                        StartPasswordField(
                          key: const ValueKey('register-password'),
                          label: l10n.uiPassword,
                          controller: _passwordController,
                          autofillHints: const [AutofillHints.newPassword],
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _register(),
                        ),
                        const SizedBox(height: 12),
                        PasswordRule(
                          text: l10n.startPasswordRule,
                          met: _passwordReady,
                        ),
                      ],
                    ),
                  ),
                ],
                actions: [
                  StartButton(
                    label: l10n.uiCreateAccount,
                    loading: loading,
                    onPressed: _accountReady ? _register : null,
                  ),
                ],
              ),
            _ => StartScaffold(
                step: StartStep.name,
                shirt: StartShirt(name: _nameController.text),
                title: l10n.startNameTitle,
                progress: invited ? .20 : .14,
                onBack: _back,
                children: [
                  StartField(
                    key: const ValueKey('register-name'),
                    label: l10n.uiName,
                    controller: _nameController,
                    hint: l10n.startNameHint,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _toAccount(),
                  ),
                ],
                actions: [
                  StartButton(
                    label: l10n.onboardingContinue,
                    onPressed: _nameReady ? _toAccount : null,
                  ),
                ],
              ),
          },
        );
      }),
    );
  }
}

/// A demand to the password, with a tick that turns green when it is met.
class PasswordRule extends StatelessWidget {
  final String text;
  final bool met;

  const PasswordRule({super.key, required this.text, required this.met});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Semantics(
      checked: met,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          spacing: 8,
          children: [
            AnimatedContainer(
              duration: StartStage.motion(context, 200),
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: met ? colors.grass : colors.grey4,
              ),
              child: KopaIcon(
                KopaIcons.check,
                size: 13,
                strokeWidth: 3.4,
                color: colors.surface,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: styles.bodyBold.copyWith(
                  fontSize: 14,
                  height: 1.3,
                  letterSpacing: 0,
                  color: met ? colors.successForeground : colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
