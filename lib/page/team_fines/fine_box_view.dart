import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_box_details.dart';

/// Builds with the fine box once it is there; until then the loader, or an
/// error with "try again".
class FineBoxView extends StatelessWidget {
  final FineBoxCubit cubit;
  final Widget Function(
    BuildContext context,
    FineBoxState state,
    FineBoxDetails fineBox,
  ) builder;

  const FineBoxView({super.key, required this.cubit, required this.builder});

  @override
  Widget build(BuildContext context) => BlocBuilder<FineBoxCubit, FineBoxState>(
        bloc: cubit,
        builder: (context, state) {
          final fineBox = state.fineBox;
          if (fineBox != null) return builder(context, state, fineBox);
          if (state.status == FineBoxStatus.failure) {
            return ErrorMessage(
              message: AppLocalizations.of(context)!
                  .uiSomethingWentWrongPleaseTryAgain,
              onRetry: cubit.load,
            );
          }
          return const LoadingIndicator();
        },
      );
}
