import 'dart:convert';

import 'package:kopa/helpers/api_config.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/model/create_fine_type_command.dart';
import 'package:kopa/model/create_user_fine_command.dart';
import 'package:kopa/model/create_user_fines_command.dart';
import 'package:kopa/model/deposit_amount_to_fine_box_command.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/reminder_result.dart';
import 'package:kopa/services/api_client.dart';
import 'package:kopa/state/app_data_changes.dart';

class FinesRepository {
  static final _apiClient = ApiClient.shared;

  static Future<List<FineTypeDetails>> getFineTypes() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/types');

    final response = await _apiClient.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch fine types');
    }

    Iterable json = jsonDecode(response.body)['types'];

    return List<FineTypeDetails>.from(
        json.map((content) => FineTypeDetails.fromJson(content)));
  }

  static Future<FineBoxDetails> getFineBox() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/fine_box');

    final response = await _apiClient.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch fine box');
    }

    var json = jsonDecode(response.body)['fine_box'];

    return FineBoxDetails.fromJson(json);
  }

  static Future<bool> updateMobilePayBoxId(
    String mobilePayBoxId,
  ) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/fine_box');

    final response = await _apiClient.patch(url, body: {
      'mobilepay_box_id': mobilePayBoxId,
    });

    if (response.statusCode != 200) {
      throw Exception('Failed to update MobilePay Box');
    }

    AppDataChanges.notify(AppDataChange.fines);
    return true;
  }

  static Future<List<int>> addFineForUsers(
      List<CreateUserFineCommand> createUserFineCommands) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/users');

    var createUserFinesCommand = CreateUserFinesCommand(createUserFineCommands);

    final response = await _apiClient.post(
      url,
      body: createUserFinesCommand.toJson(),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to add fine for user');
    }

    Iterable json = jsonDecode(response.body);
    AppDataChanges.notify(AppDataChange.fines);

    return json.map((content) => content as int).toList();
  }

  static Future<bool> depositAmountToFineBox(
      int fineBoxId, String amountToDeposit, List<int> userFineIds) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/fine_box/deposit');

    var depositAmountToFineBoxCommand = DepositAmountToFineBoxCommand(
        fineBoxId: fineBoxId.toString(),
        amountToDeposit: amountToDeposit,
        userFineIds: userFineIds.map((x) => x.toString()).toList());

    final response = await _apiClient.post(
      url,
      body: depositAmountToFineBoxCommand.toJson(),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to deposit amount to fine box');
    }

    AppDataChanges.notify(AppDataChange.fines);
    return true;
  }

  /// Records that the current user took [amount] kr. out of the fine box.
  static Future<void> withdrawFromFineBox(int amount, {String? note}) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/fine_box/withdraw');

    final response = await _apiClient.postJson(
      url,
      body: {'amount': amount, if (note != null) 'note': note},
    );

    if (response.statusCode == 201) {
      AppDataChanges.notify(AppDataChange.fines);
      return;
    }

    if (response.statusCode == 422 &&
        jsonDecode(response.body)['error'] == 'insufficient_funds') {
      throw InsufficientFundsException();
    }

    throw Exception('Failed to withdraw from fine box');
  }

  static Future<bool> createFineType(String title, String defaultAmount) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/type');

    var createFineTypeCommmand =
        CreateFineTypeCommand(title: title, defaultAmount: defaultAmount);

    final response = await _apiClient.post(
      url,
      body: createFineTypeCommmand.toJson(),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to create fine type');
    }

    AppDataChanges.notify(AppDataChange.fines);
    return true;
  }

  /// Changes what a fine type costs. Fines already given keep their amount.
  static Future<void> updateFineTypeAmount(int fineTypeId, int amount) async {
    final response = await _apiClient.patchJson(
      Uri.parse('${ApiConfig.baseUrl}/fine/type/$fineTypeId'),
      body: {'default_amount': amount},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update fine type');
    }

    AppDataChanges.notify(AppDataChange.fines);
  }

  static Future<void> deleteUserFine(int userFineId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/users/$userFineId');

    final response = await _apiClient.delete(url);

    // Already gone, e.g. when the answer to the first try got lost.
    if (response.statusCode != 200 && response.statusCode != 404) {
      throw Exception('Failed to delete fine');
    }
    AppDataChanges.notify(AppDataChange.fines);
  }

  /// Marks other players' fines as paid (fine admins only); the amounts go
  /// into the fine box.
  static Future<void> markUserFinesPaid(List<int> userFineIds) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/users/mark_paid');

    final response = await _apiClient.postJson(
      url,
      body: {'user_fine_ids': userFineIds},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to mark fines as paid');
    }
    AppDataChanges.notify(AppDataChange.fines);
  }

  static Future<void> deleteFineType(int fineTypeId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/fine/type/$fineTypeId');

    final response = await _apiClient.delete(url);

    if (response.statusCode == 200) {
      AppDataChanges.notify(AppDataChange.fines);
      return;
    }

    if (response.statusCode == 409) {
      throw FineTypeInUseException();
    }

    throw Exception('Failed to delete fine type');
  }

  /// "Påmind": reminds a player of what they owe. Fine admins only.
  static Future<ReminderResult> remindUser(int userId) async {
    final response = await _apiClient.postJson(
      Uri.parse('${ApiConfig.baseUrl}/fine/users/$userId/remind'),
    );
    // 409: one was sent a moment ago, and the answer says when.
    if (response.statusCode != 200 && response.statusCode != 409) {
      throw Exception('Failed to send the reminder');
    }
    final sentAt = jsonDecode(response.body)['reminded_at'] as String;
    AppDataChanges.notify(AppDataChange.fines);
    return ReminderResult(
      sentAt: DateHelper.parseServerTimestamp(sentAt),
      wasSent: response.statusCode == 200,
    );
  }
}

class FineTypeInUseException implements Exception {}

class InsufficientFundsException implements Exception {}
