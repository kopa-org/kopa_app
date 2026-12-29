import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/page/match/after_match/after_match_cubit.dart';
import 'package:kopa/page/match/after_match/after_match_page.dart';

/// Enters or corrects the result of [match] and goes on to the scorers and
/// the player of the match. Completes with the score when anything was
/// saved, and with null when nothing was.
///
/// Without [match] it only asks for the score.
Future<(int, int)?> showMatchScoreSheet({
  required BuildContext context,
  required String? homeTeam,
  required String? awayTeam,
  int? homeScore,
  int? awayScore,
  required Future<void> Function(int home, int away) onSave,
  MatchDetails? match,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  final user = context.read<AuthCubit?>()?.state.user;
  // On top of the tab bar: the steps have their own buttons at the bottom.
  return Navigator.of(context, rootNavigator: true).push<(int, int)>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BlocProvider(
        create: (_) => AfterMatchCubit(
          match: match,
          user: user,
          homeScore: homeScore,
          awayScore: awayScore,
          saveScore: onSave,
        ),
        child: AfterMatchPage(homeTeam: homeTeam, awayTeam: awayTeam),
      ),
    ),
  );
}
