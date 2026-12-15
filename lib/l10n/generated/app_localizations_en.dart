// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Taricordi';

  @override
  String get unitPills => 'pill(s)';

  @override
  String get unitTablets => 'tablet(s)';

  @override
  String get unitCapsules => 'capsule(s)';

  @override
  String get unitMl => 'ml';

  @override
  String get unitDrops => 'drop(s)';

  @override
  String get unitApplications => 'application(s)';

  @override
  String get unitPuffs => 'puff(s)';

  @override
  String get unitMg => 'mg';

  @override
  String get unitGrams => 'g';

  @override
  String get unitSachets => 'sachet(s)';

  @override
  String get unitCustom => 'Custom';

  @override
  String get tabToday => 'Today';

  @override
  String get tabMedicines => 'Medicines';

  @override
  String get tabSettings => 'Settings';

  @override
  String get today => 'Today';

  @override
  String get resolvedTasks => 'Resolved tasks';

  @override
  String get noDosesForDay => 'No medications scheduled for this day';

  @override
  String get noMedicinesYet => 'No medicines yet';

  @override
  String get addMedicine => 'Add medicine';

  @override
  String get editMedicine => 'Edit medicine';

  @override
  String get medicineDetails => 'Medicine details';

  @override
  String get nameLabel => 'Medicine name';

  @override
  String get unitLabel => 'Unit';

  @override
  String get customUnitLabel => 'Custom unit';

  @override
  String get notesLabel => 'Intake notes (optional)';

  @override
  String get recurrenceLabel => 'Frequency';

  @override
  String get recurrenceDaily => 'Every day';

  @override
  String get recurrenceEveryXDays => 'Every X days';

  @override
  String get recurrenceWeekdays => 'Specific days';

  @override
  String get recurrenceMonthly => 'Monthly';

  @override
  String get intervalDaysLabel => 'Every how many days';

  @override
  String get dayOfMonthLabel => 'Day of month (1-31)';

  @override
  String get startDateLabel => 'Start date';

  @override
  String get endDateLabel => 'End date (optional)';

  @override
  String get noEndDate => 'No end date';

  @override
  String get doseTimesLabel => 'Reminder times';

  @override
  String get addTimeSlot => 'Add time';

  @override
  String get quantityLabel => 'Quantity';

  @override
  String get stockSection => 'Stock tracking';

  @override
  String get trackStockLabel => 'Track remaining stock';

  @override
  String get currentStockLabel => 'Current stock';

  @override
  String get lowStockThresholdLabel => 'Low stock alert threshold';

  @override
  String get lowStockBannerTitle => 'Low stock alert';

  @override
  String runsOutInDays(int days) {
    return 'Runs out in $days days';
  }

  @override
  String get outOfStock => 'Out of stock';

  @override
  String remainingStock(String qty) {
    return '$qty remaining';
  }

  @override
  String get refill => 'Refill';

  @override
  String get refillAmountLabel => 'Amount to add';

  @override
  String get confirm => 'Confirm';

  @override
  String get skip => 'Skip';

  @override
  String get delay => 'Delay';

  @override
  String get undo => 'Undo';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get pauseReminders => 'Pause reminders';

  @override
  String get resumeReminders => 'Resume reminders';

  @override
  String get pausedBadge => 'Paused';

  @override
  String get deleteMedicineConfirmTitle => 'Delete medicine?';

  @override
  String get deleteMedicineConfirmBody =>
      'This will remove the medicine, its schedule, and its history.';

  @override
  String get overdue => 'Overdue';

  @override
  String get taken => 'Taken';

  @override
  String get skipped => 'Skipped';

  @override
  String get delayed => 'Delayed';

  @override
  String get reminderModeSection => 'Reminder delivery';

  @override
  String get lockscreenPopupMode => 'Lockscreen popup';

  @override
  String get standardNotificationMode => 'Standard notification';

  @override
  String get timingSection => 'Reminder timing';

  @override
  String get defaultDelayLabel => 'Default delay (minutes)';

  @override
  String get reRemindIntervalLabel => 'Re-remind on dismiss (minutes)';

  @override
  String get reRemindHelper =>
      'Re-arms automatically if dismissed or swiped until confirmed or skipped';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageSection => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get permissionsSection => 'Device readiness & permissions';

  @override
  String get healthWarningTitle => 'Reminders may not fire reliably';

  @override
  String healthWarningProgress(int resolved, int total) {
    return 'Resolved: $resolved of $total';
  }

  @override
  String get permNotifications => 'Notifications';

  @override
  String get permExactAlarms => 'Exact alarms';

  @override
  String get permFullScreenIntent => 'Lockscreen popup (Full-screen intent)';

  @override
  String get permBatteryOptimization => 'Ignore battery optimization';

  @override
  String get permGranted => 'Granted';

  @override
  String get permFix => 'Fix';

  @override
  String lockscreenHeader(int count, String time) {
    return '$count dose(s) for $time';
  }

  @override
  String get openApp => 'Open Taricordi';

  @override
  String get noteHint => 'Add note (optional)';

  @override
  String delayMinutesLabel(int minutes) {
    return '$minutes min later';
  }

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get backupSection => 'Backup & Data';

  @override
  String get importJson => 'Import JSON';

  @override
  String get exportJson => 'Export JSON';

  @override
  String get backupExportSuccess => 'Backup exported';

  @override
  String backupImportSuccess(int imported, int skipped) {
    return 'Imported $imported medicines ($skipped skipped)';
  }

  @override
  String backupImportError(String reason) {
    return 'Could not import backup: $reason';
  }

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get sourceCode => 'Source Code';

  @override
  String get snoozeTitle => 'Snooze';

  @override
  String get medicineSection => 'Medicine';

  @override
  String get additionalDetailsSection => 'Additional details';

  @override
  String get recipientLabel => 'For whom (optional)';

  @override
  String get recipientHint => 'e.g. Mom, Dad, or enter a new name';
}
