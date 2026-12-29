import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/user_details.dart';

/// A fine together with the player who got it.
class FineEntry {
  final UserDetails user;
  final FineDetails fine;

  const FineEntry({required this.user, required this.fine});
}

/// What one player still owes.
class PlayerDebt {
  final UserDetails user;

  /// Their unpaid fines.
  final List<FineDetails> fines;

  const PlayerDebt({required this.user, required this.fines});

  int get amount => fines.fold(0, (sum, fine) => sum + fine.owedAmount);

  /// When they were last reminded of any of them.
  DateTime? get remindedAt {
    DateTime? latest;
    for (final fine in fines) {
      final at = fine.remindedAt;
      if (at != null && (latest == null || at.isAfter(latest))) latest = at;
    }
    return latest;
  }
}

extension FineBoxEntries on FineBoxDetails {
  /// Every fine this season, newest first.
  List<FineEntry> get entries => [
        for (final details in userFineDetails)
          for (final fine in details.fineDetailsList)
            FineEntry(user: details.userDetails, fine: fine),
      ]..sort((a, b) => b.fine.createdAt.compareTo(a.fine.createdAt));

  /// Players with unpaid fines, most owed first.
  List<PlayerDebt> get debts => [
        for (final details in userFineDetails)
          PlayerDebt(
            user: details.userDetails,
            fines: details.fineDetailsList
                .where((fine) => !fine.hasBeenPaid)
                .toList(),
          ),
      ].where((debt) => debt.fines.isNotEmpty).toList()
        ..sort((a, b) {
          final byAmount = b.amount.compareTo(a.amount);
          return byAmount != 0 ? byAmount : a.user.name.compareTo(b.user.name);
        });
}
