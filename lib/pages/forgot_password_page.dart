import 'package:kopa/component/adaptive/app_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

class ForgotPasswordPage extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    if (_isLoading) return;
    if (!_codeSent && !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      await context
          .read<AuthCubit>()
          .requestPasswordResetCode(_emailController.text.trim());
      if (!mounted) return;
      setState(() => _codeSent = true);
      AppMessenger.of(context)
          .show(AppLocalizations.of(context)!.resetCodeSent);
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context)!.resetRequestFailed);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      final email = _emailController.text.trim();
      final code = _codeController.text.trim();
      final isValid =
          await context.read<AuthCubit>().verifyPasswordResetCode(email, code);
      if (!mounted) return;
      if (!isValid) {
        _showMessage(AppLocalizations.of(context)!.resetCodeInvalid);
        return;
      }
      context.push(
        AppRouter.resetPassword,
        extra: PasswordResetRequest(email: email, code: code),
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context)!.resetCodeInvalid);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    AppMessenger.of(context).show(message, tone: AppMessageTone.error);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Form(
      key: _formKey,
      child: StartScaffold(
        step: StartStep.login,
        shirt: const StartShirt.vacant(),
        title: l10n.forgotPasswordTitle,
        text: _codeSent
            ? l10n.forgotPasswordCodeInstructions
            : l10n.forgotPasswordInstructions,
        onBack: () => Navigator.of(context).maybePop(),
        actions: [
          StartButton(
            label: _codeSent
                ? l10n.forgotPasswordVerify
                : l10n.forgotPasswordSendCode,
            loading: _isLoading,
            onPressed: _codeSent ? _verifyCode : _requestCode,
          ),
          if (_codeSent)
            StartButton(
              label: l10n.forgotPasswordResend,
              kind: StartButtonKind.plain,
              onPressed: _isLoading ? null : _requestCode,
            ),
        ],
        children: [
          if (!_codeSent)
            StartField(
              key: const ValueKey('forgot-email'),
              label: l10n.forgotPasswordEmail,
              controller: _emailController,
              hint: l10n.startEmailHint,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _requestCode(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.forgotPasswordEmailRequired;
                }
                if (!value.contains('@')) {
                  return l10n.forgotPasswordEmailInvalid;
                }
                return null;
              },
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text(
                  _emailController.text.trim(),
                  style: styles.bodyBold.copyWith(color: colors.dirt),
                ),
                StartField(
                  key: const ValueKey('forgot-code'),
                  label: l10n.forgotPasswordCode,
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  onSubmitted: (_) => _verifyCode(),
                  formatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (value) => value == null || value.length != 6
                      ? l10n.forgotPasswordCodeLength
                      : null,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
