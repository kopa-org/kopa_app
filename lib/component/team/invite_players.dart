import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/adaptive/platform.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:share_plus/share_plus.dart';

/// Shares the team's join link through the system share sheet. Returns what
/// to tell the user when it fails, and null otherwise.
///
/// [source] is where the invite was shared from, for analytics.
Future<String?> sharePlayerInvite(
  BuildContext context, {
  required String source,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final onboarding = context.read<OnboardingCubit>();
  final team = context.read<AuthCubit>().state.user?.teamDetails;
  if (team == null) return l10n.uiYouMustBeOnATeam;

  final shareOrigin = shareOriginOf(context);
  try {
    final token = await onboarding.fetchTeamJoinToken(team.id);
    if (token == null) return l10n.uiCouldNotFetchTheInviteLink;

    final inviteUri = Uri.https('kopa.dk', '/join', {
      'team_token': token,
      'team_id': team.id.toString(),
      'team_title': team.title,
    });
    final result = await SharePlus.instance.share(
      ShareParams(
        text: l10n.uiJoinOnKopa(team.title, inviteUri),
        sharePositionOrigin: shareOrigin,
      ),
    );
    AppAnalytics.logEvent(
      'team_invite_shared',
      parameters: {'source': source, 'status': result.status.name},
    );
    return null;
  } catch (_) {
    return l10n.uiCouldNotShareKopa;
  }
}
