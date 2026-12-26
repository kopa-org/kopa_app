import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/user_fine_details.dart';

class FineBoxDetails {
  final int id;
  final String? mobilePayBoxId;
  final double currentAmount;
  final double totalOwedAmount;
  final List<UserFineDetails> userFineDetails;
  final List<FineBoxWithdrawal> withdrawals;
  final DateTime createdAt;
  final DateTime updatedAt;

  FineBoxDetails(
      {required this.id,
      this.mobilePayBoxId,
      required this.currentAmount,
      required this.totalOwedAmount,
      required this.userFineDetails,
      this.withdrawals = const [],
      required this.createdAt,
      required this.updatedAt});

  double get withdrawnAmount =>
      withdrawals.fold(0, (sum, withdrawal) => sum + withdrawal.amount);

  /// Everything paid in so far, which spending from the box does not reduce.
  double get collectedAmount => currentAmount + withdrawnAmount;

  double get totalAmount => collectedAmount + totalOwedAmount;

  /// The value of every fine given this season, paid or not.
  double get finesAmount => _sumFines((fine) => true);

  /// The value of the fines that have been paid.
  double get paidFinesAmount => _sumFines((fine) => fine.hasBeenPaid);

  /// How much of the fines' value has been paid, from 0 to 1. Counted from
  /// the fines themselves, so other deposits and spending from the box do
  /// not move it.
  double get paidShare {
    final total = finesAmount;
    return total <= 0 ? 0 : (paidFinesAmount / total).clamp(0.0, 1.0);
  }

  double _sumFines(bool Function(FineDetails fine) include) {
    var sum = 0.0;
    for (final user in userFineDetails) {
      for (final fine in user.fineDetailsList) {
        if (include(fine)) sum += fine.owedAmount;
      }
    }
    return sum;
  }

  bool get hasMobilePayBox =>
      mobilePayBoxId != null && mobilePayBoxId!.trim().isNotEmpty;

  factory FineBoxDetails.fromJson(Map<String, dynamic> json) {
    return FineBoxDetails(
      id: json['id'],
      mobilePayBoxId: json['mobilepay_box_id'],
      currentAmount: json['current_amount'] + .0, // Convert to double
      totalOwedAmount: json['total_owed_amount'] + .0, // Convert to double
      userFineDetails: json['user_fine_details'] != null
          ? List<UserFineDetails>.from(
              json['user_fine_details'].map((x) => UserFineDetails.fromJson(x)))
          : [],
      withdrawals: json['withdrawals'] != null
          ? List<FineBoxWithdrawal>.from(
              json['withdrawals'].map((x) => FineBoxWithdrawal.fromJson(x)))
          : [],
      createdAt: DateHelper.parseServerTimestamp(json['created_at']),
      updatedAt: DateHelper.parseServerTimestamp(json['updated_at']),
    );
  }
}

/// Money a fine admin took out of the box, newest first from the API.
class FineBoxWithdrawal {
  final int id;
  final double amount;
  final String? note;
  final String? userName;
  final DateTime createdAt;

  FineBoxWithdrawal({
    required this.id,
    required this.amount,
    this.note,
    this.userName,
    required this.createdAt,
  });

  factory FineBoxWithdrawal.fromJson(Map<String, dynamic> json) {
    return FineBoxWithdrawal(
      id: json['id'],
      amount: json['amount'] + .0,
      note: json['note'],
      userName: json['user_name'],
      createdAt: DateHelper.parseServerTimestamp(json['created_at']),
    );
  }
}
