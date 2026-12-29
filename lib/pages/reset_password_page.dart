import 'package:kopa/component/adaptive/app_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/password_reset_request.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/pages/start/start_controls.dart';
import 'package:kopa/pages/start/start_scaffold.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/pages/start/start_step.dart';

class ResetPasswordPage extends StatefulWidget {
  final PasswordResetRequest request;

  const ResetPasswordPage({super.key, required this.request});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      await context.read<AuthCubit>().resetPassword(
            email: widget.request.email,
            code: widget.request.code,
            password: _passwordController.text,
          );
      if (mounted) context.go(AppRouter.home);
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      AppMessenger.of(context)
          .show(l10n.resetPasswordFailed, tone: AppMessageTone.error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Form(
      key: _formKey,
      child: StartScaffold(
        step: StartStep.login,
        shirt: const StartShirt.vacant(),
        title: l10n.resetPasswordTitle,
        text: widget.request.email,
        onBack: () => Navigator.of(context).maybePop(),
        actions: [
          StartButton(
            label: l10n.resetPasswordSave,
            loading: _isLoading,
            onPressed: _resetPassword,
          ),
        ],
        children: [
          AutofillGroup(
            child: Column(
              spacing: 16,
              children: [
                StartPasswordField(
                  key: const ValueKey('reset-password'),
                  label: l10n.resetPasswordNewPassword,
                  controller: _passwordController,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (value) => value == null || value.length < 8
                      ? l10n.resetPasswordMinimumLength
                      : null,
                ),
                StartPasswordField(
                  key: const ValueKey('reset-password-again'),
                  label: l10n.resetPasswordConfirm,
                  controller: _confirmPasswordController,
                  autofillHints: const [AutofillHints.newPassword],
                  onSubmitted: (_) => _resetPassword(),
                  validator: (value) => value != _passwordController.text
                      ? l10n.resetPasswordMismatch
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
