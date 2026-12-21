import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/platform.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

enum AppDateTimePickerMode { date, time, dateAndTime }

/// Asks for a date, a time or both and returns the choice, or null when
/// cancelled.
///
/// iOS shows the wheel picker in a bottom panel with cancel and confirm
/// buttons. Android shows the Material calendar and clock dialogs, one
/// after the other for [AppDateTimePickerMode.dateAndTime]. Times use the
/// 24-hour clock on both.
Future<DateTime?> showAppDateTimePicker({
  required BuildContext context,
  required String title,
  required DateTime initial,
  required String cancelLabel,
  required String confirmLabel,
  AppDateTimePickerMode mode = AppDateTimePickerMode.dateAndTime,
  DateTime? minimumDate,
}) {
  if (minimumDate != null && initial.isBefore(minimumDate)) {
    initial = minimumDate;
  }

  return usesCupertinoControls(context)
      ? _showCupertinoPicker(
          context: context,
          title: title,
          initial: initial,
          cancelLabel: cancelLabel,
          confirmLabel: confirmLabel,
          mode: mode,
          minimumDate: minimumDate,
        )
      : _showMaterialPicker(
          context: context,
          title: title,
          initial: initial,
          mode: mode,
          minimumDate: minimumDate,
        );
}

Future<DateTime?> _showCupertinoPicker({
  required BuildContext context,
  required String title,
  required DateTime initial,
  required String cancelLabel,
  required String confirmLabel,
  required AppDateTimePickerMode mode,
  required DateTime? minimumDate,
}) {
  final theme = Theme.of(context);
  final colors = theme.extension<AppColors>() ?? AppColors.light;
  final styles = theme.extension<AppTextStyles>() ?? AppTextStyles.light;
  var picked = initial;

  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (popupContext) => Container(
      height: mode == AppDateTimePickerMode.time ? 270 : 300,
      color: colors.surface,
      child: Column(
        children: [
          CupertinoNavigationBar(
            backgroundColor: colors.surface,
            automaticallyImplyLeading: false,
            middle: Text(title, style: styles.sectionHeader),
            leading: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.of(popupContext).pop(),
              child: Text(cancelLabel, style: TextStyle(color: colors.error)),
            ),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.of(popupContext).pop(picked),
              child: Text(
                confirmLabel,
                style: TextStyle(color: colors.primary),
              ),
            ),
          ),
          Expanded(
            child: CupertinoDatePicker(
              mode: switch (mode) {
                AppDateTimePickerMode.date => CupertinoDatePickerMode.date,
                AppDateTimePickerMode.time => CupertinoDatePickerMode.time,
                AppDateTimePickerMode.dateAndTime =>
                  CupertinoDatePickerMode.dateAndTime,
              },
              initialDateTime: initial,
              minimumDate: minimumDate,
              use24hFormat: true,
              onDateTimeChanged: (value) => picked = value,
            ),
          ),
        ],
      ),
    ),
  );
}

Future<DateTime?> _showMaterialPicker({
  required BuildContext context,
  required String title,
  required DateTime initial,
  required AppDateTimePickerMode mode,
  required DateTime? minimumDate,
}) async {
  var date = DateUtils.dateOnly(initial);
  var time = TimeOfDay.fromDateTime(initial);

  if (mode != AppDateTimePickerMode.time) {
    final firstDate = DateUtils.dateOnly(minimumDate ?? DateTime(2000));
    final pickedDate = await showDatePicker(
      context: context,
      helpText: title,
      initialDate: date,
      firstDate: firstDate,
      lastDate: DateTime(firstDate.year + 100),
    );
    if (pickedDate == null) return null;
    date = pickedDate;
  }

  if (mode != AppDateTimePickerMode.date) {
    if (!context.mounted) return null;
    final pickedTime = await showTimePicker(
      context: context,
      helpText: title,
      initialTime: time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (pickedTime == null) return null;
    time = pickedTime;
  }

  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
