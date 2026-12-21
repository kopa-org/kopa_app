import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

class AddUserToTeamPage extends StatefulWidget {
  final List<UserDetails> squad;

  const AddUserToTeamPage({super.key, required this.squad});

  @override
  State<AddUserToTeamPage> createState() => _AddUserToTeamPageState();
}

class _AddUserToTeamPageState extends State<AddUserToTeamPage> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        theme.extension<AppTextStyles>() ?? AppTextStyles.light;

    return PageScaffold(
        title: AppLocalizations.of(context)!.uiAddPlayer,
        showBackButton: false,
        backgroundColor: appColors.background,
        leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.pop(context, false),
            child: Icon(CupertinoIcons.clear, color: appColors.textPrimary)),
        trailing: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () async {
              var wasPlayerAddedToSquad = await addPlayerToSquad(context);
              if (wasPlayerAddedToSquad && context.mounted) {
                Navigator.pop(context, true);
              }
            },
            child: Text(
              AppLocalizations.of(context)!.matchTasksCreateConfirm,
              style: appTextStyles.bodyBold.copyWith(color: appColors.primary),
            ),
          ),
        ],
        body: SafeArea(
          child: Form(
              autovalidateMode: AutovalidateMode.always,
              onChanged: () {
                final context = FocusManager.instance.primaryFocus?.context;
                if (context != null) {
                  Form.maybeOf(context)?.save();
                }
              },
              child: CupertinoFormSection.insetGrouped(
                  backgroundColor: appColors.background,
                  header: const Text(''),
                  children: <Widget>[
                    CupertinoFormRow(
                      prefix: Text(AppLocalizations.of(context)!.uiName,
                          style: appTextStyles.bodyBold),
                      child: CupertinoTextFormFieldRow(
                        placeholder:
                            AppLocalizations.of(context)!.uiEGLarsLarsen,
                        validator: (String? value) =>
                            validateNameOfPlayerInput(value),
                        keyboardType: TextInputType.name,
                        controller: _nameController,
                        maxLength: 255,
                        style: appTextStyles.body,
                      ),
                    ),
                    CupertinoFormRow(
                      prefix: Text(
                          AppLocalizations.of(context)!.forgotPasswordEmail,
                          style: appTextStyles.bodyBold),
                      child: CupertinoTextFormFieldRow(
                        placeholder:
                            AppLocalizations.of(context)!.uiEGLarsExampleCom,
                        validator: (String? value) => validateEmailInput(value),
                        keyboardType: TextInputType.emailAddress,
                        controller: _emailController,
                        maxLength: 255,
                        style: appTextStyles.body,
                      ),
                    ),
                  ])),
        ));
  }

  String? validateNameOfPlayerInput(String? value) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.of(context)!.uiEnterThePlayerSName;
    }

    return null;
  }

  String? validateEmailInput(String? value) {
    if (value == null || value.isEmpty) {
      return AppLocalizations.of(context)!.uiEnterEmail;
    }

    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!emailRegex.hasMatch(value)) {
      return AppLocalizations.of(context)!.uiEnterAValidEmail;
    }

    return null;
  }

  Future<bool> addPlayerToSquad(BuildContext context) async {
    var playerName = _nameController.text;
    var playerEmail = _emailController.text;
    var doesPlayerAlreadyExistByNameOrEmail =
        widget.squad.any((x) => x.name == playerName || x.email == playerEmail);

    if (playerName.isEmpty || playerEmail.isEmpty) {
      // Show CupertinoDialog if player name or email is empty
      showAdaptiveDialog(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: Text(AppLocalizations.of(context)!.matchPollErrorTitle),
          content:
              Text(AppLocalizations.of(context)!.uiPleaseEnterNameAndEmail),
          actions: <Widget>[
            AppDialogAction(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: Text('Ok'),
            ),
          ],
        ),
      );

      return false;
    }

    if (doesPlayerAlreadyExistByNameOrEmail) {
      // Show CupertinoDialog if player already exists
      showAdaptiveDialog(
        context: context,
        builder: (context) => AlertDialog.adaptive(
          title: Text(AppLocalizations.of(context)!.matchPollErrorTitle),
          content:
              Text(AppLocalizations.of(context)!.uiThePlayerIsAlreadyInThe),
          actions: <Widget>[
            AppDialogAction(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: Text('Ok'),
            ),
          ],
        ),
      );

      return false;
    }

    await UsersRepository.createPlayer(
      playerName,
      playerEmail,
    );

    return true;
  }
}
