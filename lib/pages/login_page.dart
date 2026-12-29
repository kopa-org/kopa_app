import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/auth_state.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/pages/start/start_controls.dart';
import 'package:kopa/pages/start/start_scaffold.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/pages/start/start_step.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// Why the last attempt failed, until something is typed.
  String? _error;
  int _failures = 0;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _logIn() {
    if (context.read<AuthCubit>().state.status == AuthStatus.loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _error = null);
    context.read<AuthCubit>().login(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
  }

  void _clearError(String _) {
    if (_error != null) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final small = styles.bodyBold.copyWith(
      fontSize: 14,
      height: 1.3,
      letterSpacing: 0,
    );

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.status == AuthStatus.failure) {
          setState(() {
            _error = state.errorMessage ?? l10n.uiLoginFailed;
            _failures++;
          });
        } else if (state.status == AuthStatus.authenticated) {
          // On top of an invitation link the router has nothing to redirect.
          context.go(
            state.user?.teamDetails == null
                ? AppRouter.onboarding
                : AppRouter.home,
          );
        }
      },
      builder: (context, state) => StartScaffold(
        step: StartStep.login,
        shirt: const StartShirt.vacant(),
        title: l10n.startLoginTitle,
        onBack: context.canPop() ? context.pop : null,
        children: [
          AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Shake(
                    count: _failures,
                    child: Column(
                      spacing: 16,
                      children: [
                        StartField(
                          key: const ValueKey('login-email'),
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
                          onChanged: _clearError,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? l10n.uiPleaseEnterYourEmail
                                  : null,
                        ),
                        StartPasswordField(
                          key: const ValueKey('login-password'),
                          label: l10n.uiPassword,
                          controller: _passwordController,
                          autofillHints: const [AutofillHints.password],
                          onChanged: _clearError,
                          onSubmitted: (_) => _logIn(),
                          validator: (value) => value == null || value.isEmpty
                              ? l10n.uiPleaseEnterYourPassword
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _error ?? '',
                              style:
                                  small.copyWith(color: colors.errorForeground),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => context.push(
                              AppRouter.forgotPassword,
                              extra: _emailController.text.trim(),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: colors.successForeground,
                              minimumSize: const Size(48, 48),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              textStyle:
                                  small.copyWith(fontWeight: FontWeight.w700),
                            ),
                            child: Text(l10n.loginForgotPassword),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        actions: [
          StartButton(
            label: l10n.uiLogIn,
            loading: state.status == AuthStatus.loading,
            onPressed: _logIn,
          ),
          StartButton(
            label: l10n.startNewHere,
            kind: StartButtonKind.plain,
            onPressed: () => context.push(AppRouter.register),
          ),
        ],
      ),
    );
  }
}
