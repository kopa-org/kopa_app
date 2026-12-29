import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/pages/start/start_controls.dart';
import 'package:kopa/pages/start/start_scaffold.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/pages/start/start_step.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StartScaffold(
      step: StartStep.welcome,
      shirt: const StartShirt.vacant(),
      title: l10n.uiBringYourTeamNtogether,
      text: l10n.uiLandingIntro,
      actions: [
        StartButton(
          label: l10n.uiCreateAccount,
          onPressed: () => context.push(AppRouter.register),
        ),
        StartButton(
          label: l10n.uiLogIn,
          kind: StartButtonKind.secondary,
          onPressed: () => context.push(AppRouter.login),
        ),
      ],
    );
  }
}
