import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Taricordi'**
  String get appTitle;

  /// No description provided for @unitPills.
  ///
  /// In en, this message translates to:
  /// **'pill(s)'**
  String get unitPills;

  /// No description provided for @unitTablets.
  ///
  /// In en, this message translates to:
  /// **'tablet(s)'**
  String get unitTablets;

  /// No description provided for @unitCapsules.
  ///
  /// In en, this message translates to:
  /// **'capsule(s)'**
  String get unitCapsules;

  /// No description provided for @unitMl.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get unitMl;

  /// No description provided for @unitDrops.
  ///
  /// In en, this message translates to:
  /// **'drop(s)'**
  String get unitDrops;

  /// No description provided for @unitApplications.
  ///
  /// In en, this message translates to:
  /// **'application(s)'**
  String get unitApplications;

  /// No description provided for @unitPuffs.
  ///
  /// In en, this message translates to:
  /// **'puff(s)'**
  String get unitPuffs;

  /// No description provided for @unitMg.
  ///
  /// In en, this message translates to:
  /// **'mg'**
  String get unitMg;

  /// No description provided for @unitGrams.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get unitGrams;

  /// No description provided for @unitSachets.
  ///
  /// In en, this message translates to:
  /// **'sachet(s)'**
  String get unitSachets;

  /// No description provided for @unitCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get unitCustom;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabMedicines.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get tabMedicines;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @resolvedTasks.
  ///
  /// In en, this message translates to:
  /// **'Resolved tasks'**
  String get resolvedTasks;

  /// No description provided for @noDosesForDay.
  ///
  /// In en, this message translates to:
  /// **'No medications scheduled for this day'**
  String get noDosesForDay;

  /// No description provided for @noMedicinesYet.
  ///
  /// In en, this message translates to:
  /// **'No medicines yet'**
  String get noMedicinesYet;

  /// No description provided for @addMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add medicine'**
  String get addMedicine;

  /// No description provided for @editMedicine.
  ///
  /// In en, this message translates to:
  /// **'Edit medicine'**
  String get editMedicine;

  /// No description provided for @medicineDetails.
  ///
  /// In en, this message translates to:
  /// **'Medicine details'**
  String get medicineDetails;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Medicine name'**
  String get nameLabel;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// No description provided for @customUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom unit'**
  String get customUnitLabel;

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Intake notes (optional)'**
  String get notesLabel;

  /// No description provided for @recurrenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get recurrenceLabel;

  /// No description provided for @recurrenceDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get recurrenceDaily;

  /// No description provided for @recurrenceEveryXDays.
  ///
  /// In en, this message translates to:
  /// **'Every X days'**
  String get recurrenceEveryXDays;

  /// No description provided for @recurrenceWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Specific days'**
  String get recurrenceWeekdays;

  /// No description provided for @recurrenceMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get recurrenceMonthly;

  /// No description provided for @intervalDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Every how many days'**
  String get intervalDaysLabel;

  /// No description provided for @dayOfMonthLabel.
  ///
  /// In en, this message translates to:
  /// **'Day of month (1-31)'**
  String get dayOfMonthLabel;

  /// No description provided for @startDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDateLabel;

  /// No description provided for @endDateLabel.
  ///
  /// In en, this message translates to:
  /// **'End date (optional)'**
  String get endDateLabel;

  /// No description provided for @noEndDate.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get noEndDate;

  /// No description provided for @doseTimesLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder times'**
  String get doseTimesLabel;

  /// No description provided for @addTimeSlot.
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get addTimeSlot;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// No description provided for @stockSection.
  ///
  /// In en, this message translates to:
  /// **'Stock tracking'**
  String get stockSection;

  /// No description provided for @trackStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Track remaining stock'**
  String get trackStockLabel;

  /// No description provided for @currentStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Current stock'**
  String get currentStockLabel;

  /// No description provided for @lowStockThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Low stock alert threshold'**
  String get lowStockThresholdLabel;

  /// No description provided for @lowStockBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Low stock alert'**
  String get lowStockBannerTitle;

  /// No description provided for @runsOutInDays.
  ///
  /// In en, this message translates to:
  /// **'Runs out in {days} days'**
  String runsOutInDays(int days);

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @remainingStock.
  ///
  /// In en, this message translates to:
  /// **'{qty} remaining'**
  String remainingStock(String qty);

  /// No description provided for @refill.
  ///
  /// In en, this message translates to:
  /// **'Refill'**
  String get refill;

  /// No description provided for @refillAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount to add'**
  String get refillAmountLabel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @delay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get delay;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @pauseReminders.
  ///
  /// In en, this message translates to:
  /// **'Pause reminders'**
  String get pauseReminders;

  /// No description provided for @resumeReminders.
  ///
  /// In en, this message translates to:
  /// **'Resume reminders'**
  String get resumeReminders;

  /// No description provided for @pausedBadge.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pausedBadge;

  /// No description provided for @deleteMedicineConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete medicine?'**
  String get deleteMedicineConfirmTitle;

  /// No description provided for @deleteMedicineConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will remove the medicine, its schedule, and its history.'**
  String get deleteMedicineConfirmBody;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @taken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get taken;

  /// No description provided for @skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipped;

  /// No description provided for @delayed.
  ///
  /// In en, this message translates to:
  /// **'Delayed'**
  String get delayed;

  /// No description provided for @reminderModeSection.
  ///
  /// In en, this message translates to:
  /// **'Reminder delivery'**
  String get reminderModeSection;

  /// No description provided for @lockscreenPopupMode.
  ///
  /// In en, this message translates to:
  /// **'Lockscreen popup'**
  String get lockscreenPopupMode;

  /// No description provided for @standardNotificationMode.
  ///
  /// In en, this message translates to:
  /// **'Standard notification'**
  String get standardNotificationMode;

  /// No description provided for @timingSection.
  ///
  /// In en, this message translates to:
  /// **'Reminder timing'**
  String get timingSection;

  /// No description provided for @defaultDelayLabel.
  ///
  /// In en, this message translates to:
  /// **'Default delay (minutes)'**
  String get defaultDelayLabel;

  /// No description provided for @reRemindIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Re-remind on dismiss (minutes)'**
  String get reRemindIntervalLabel;

  /// No description provided for @reRemindHelper.
  ///
  /// In en, this message translates to:
  /// **'Re-arms automatically if dismissed or swiped until confirmed or skipped'**
  String get reRemindHelper;

  /// No description provided for @appearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSection;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @languageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSection;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageItalian.
  ///
  /// In en, this message translates to:
  /// **'Italiano'**
  String get languageItalian;

  /// No description provided for @permissionsSection.
  ///
  /// In en, this message translates to:
  /// **'Device readiness & permissions'**
  String get permissionsSection;

  /// No description provided for @healthWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders may not fire reliably'**
  String get healthWarningTitle;

  /// No description provided for @healthWarningProgress.
  ///
  /// In en, this message translates to:
  /// **'Resolved: {resolved} of {total}'**
  String healthWarningProgress(int resolved, int total);

  /// No description provided for @permNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permNotifications;

  /// No description provided for @permExactAlarms.
  ///
  /// In en, this message translates to:
  /// **'Exact alarms'**
  String get permExactAlarms;

  /// No description provided for @permFullScreenIntent.
  ///
  /// In en, this message translates to:
  /// **'Lockscreen popup (Full-screen intent)'**
  String get permFullScreenIntent;

  /// No description provided for @permBatteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Ignore battery optimization'**
  String get permBatteryOptimization;

  /// No description provided for @permGranted.
  ///
  /// In en, this message translates to:
  /// **'Granted'**
  String get permGranted;

  /// No description provided for @permFix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get permFix;

  /// No description provided for @lockscreenHeader.
  ///
  /// In en, this message translates to:
  /// **'{count} dose(s) for {time}'**
  String lockscreenHeader(int count, String time);

  /// No description provided for @openApp.
  ///
  /// In en, this message translates to:
  /// **'Open Taricordi'**
  String get openApp;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Add note (optional)'**
  String get noteHint;

  /// No description provided for @delayMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min later'**
  String delayMinutesLabel(int minutes);

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @backupSection.
  ///
  /// In en, this message translates to:
  /// **'Backup & Data'**
  String get backupSection;

  /// No description provided for @importJson.
  ///
  /// In en, this message translates to:
  /// **'Import JSON'**
  String get importJson;

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get exportJson;

  /// No description provided for @backupExportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup exported'**
  String get backupExportSuccess;

  /// No description provided for @backupImportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Imported {imported} medicines ({skipped} skipped)'**
  String backupImportSuccess(int imported, int skipped);

  /// No description provided for @backupImportError.
  ///
  /// In en, this message translates to:
  /// **'Could not import backup: {reason}'**
  String backupImportError(String reason);

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source Code'**
  String get sourceCode;

  /// No description provided for @snoozeTitle.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snoozeTitle;

  /// No description provided for @medicineSection.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get medicineSection;

  /// No description provided for @additionalDetailsSection.
  ///
  /// In en, this message translates to:
  /// **'Additional details'**
  String get additionalDetailsSection;

  /// No description provided for @recipientLabel.
  ///
  /// In en, this message translates to:
  /// **'For whom (optional)'**
  String get recipientLabel;

  /// No description provided for @recipientHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Mom, Dad, or enter a new name'**
  String get recipientHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
