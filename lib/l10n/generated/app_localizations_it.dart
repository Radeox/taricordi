// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Taricordi';

  @override
  String get unitPills => 'pillola/e';

  @override
  String get unitTablets => 'compressa/e';

  @override
  String get unitCapsules => 'capsula/e';

  @override
  String get unitMl => 'ml';

  @override
  String get unitDrops => 'goccia/e';

  @override
  String get unitApplications => 'applicazione/i';

  @override
  String get unitPuffs => 'spruzzo/i';

  @override
  String get unitMg => 'mg';

  @override
  String get unitGrams => 'g';

  @override
  String get unitSachets => 'bustina/e';

  @override
  String get unitCustom => 'Personalizzato';

  @override
  String get tabToday => 'Oggi';

  @override
  String get tabMedicines => 'Farmaci';

  @override
  String get tabSettings => 'Impostazioni';

  @override
  String get today => 'Oggi';

  @override
  String get resolvedTasks => 'Compiti risolti';

  @override
  String get noDosesForDay => 'Nessun farmaco programmato per questo giorno';

  @override
  String get noMedicinesYet => 'Nessun farmaco salvato';

  @override
  String get addMedicine => 'Aggiungi farmaco';

  @override
  String get editMedicine => 'Modifica farmaco';

  @override
  String get medicineDetails => 'Dettagli farmaco';

  @override
  String get nameLabel => 'Nome farmaco';

  @override
  String get unitLabel => 'Unità';

  @override
  String get customUnitLabel => 'Unità personalizzata';

  @override
  String get notesLabel => 'Consigli sull\'assunzione (opzionale)';

  @override
  String get recurrenceLabel => 'Frequenza';

  @override
  String get recurrenceDaily => 'Ogni giorno';

  @override
  String get recurrenceEveryXDays => 'Ogni X giorni';

  @override
  String get recurrenceWeekdays => 'Giorni specifici';

  @override
  String get recurrenceMonthly => 'Mensile';

  @override
  String get intervalDaysLabel => 'Ogni quanti giorni';

  @override
  String get dayOfMonthLabel => 'Giorno del mese (1-31)';

  @override
  String get startDateLabel => 'Data di inizio';

  @override
  String get endDateLabel => 'Data di fine (opzionale)';

  @override
  String get noEndDate => 'Senza data di fine';

  @override
  String get doseTimesLabel => 'Orari promemoria';

  @override
  String get addTimeSlot => 'Aggiungi orario';

  @override
  String get quantityLabel => 'Quantità';

  @override
  String get stockSection => 'Scorte';

  @override
  String get trackStockLabel => 'Monitora scorte rimanenti';

  @override
  String get currentStockLabel => 'Scorte attuali';

  @override
  String get lowStockThresholdLabel => 'Soglia avviso scorte basse';

  @override
  String get lowStockBannerTitle => 'Scorte in esaurimento';

  @override
  String runsOutInDays(int days) {
    return 'Finirà tra $days giorni';
  }

  @override
  String get outOfStock => 'Scorte esaurite';

  @override
  String remainingStock(String qty) {
    return '$qty rimanenti';
  }

  @override
  String get refill => 'Rifornisci';

  @override
  String get refillAmountLabel => 'Quantità da aggiungere';

  @override
  String get confirm => 'Conferma';

  @override
  String get skip => 'Salta';

  @override
  String get delay => 'Posticipa';

  @override
  String get undo => 'Annulla';

  @override
  String get cancel => 'Annulla';

  @override
  String get save => 'Salva';

  @override
  String get delete => 'Elimina';

  @override
  String get pauseReminders => 'Sospendi promemoria';

  @override
  String get resumeReminders => 'Riprendi promemoria';

  @override
  String get pausedBadge => 'Sospeso';

  @override
  String get deleteMedicineConfirmTitle => 'Eliminare il farmaco?';

  @override
  String get deleteMedicineConfirmBody =>
      'Verranno eliminati il farmaco, la programmazione e lo storico.';

  @override
  String get overdue => 'In ritardo';

  @override
  String get taken => 'Assunto';

  @override
  String get skipped => 'Saltato';

  @override
  String get delayed => 'Posticipato';

  @override
  String get reminderModeSection => 'Modalità promemoria';

  @override
  String get lockscreenPopupMode => 'Popup schermata di blocco';

  @override
  String get standardNotificationMode => 'Notifica standard';

  @override
  String get timingSection => 'Tempistiche promemoria';

  @override
  String get defaultDelayLabel => 'Posticipo predefinito (minuti)';

  @override
  String get reRemindIntervalLabel => 'Ripeti se chiuso/ignorato (minuti)';

  @override
  String get reRemindHelper =>
      'Si riattiva automaticamente finché non confermi o salti';

  @override
  String get appearanceSection => 'Aspetto';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get languageSection => 'Lingua';

  @override
  String get languageSystem => 'Sistema';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get permissionsSection => 'Permessi dispositivo';

  @override
  String get healthWarningTitle =>
      'I tuoi promemoria potrebbero non funzionare';

  @override
  String healthWarningProgress(int resolved, int total) {
    return 'Risolto: $resolved di $total';
  }

  @override
  String get permNotifications => 'Notifiche';

  @override
  String get permExactAlarms => 'Allarmi precisi';

  @override
  String get permFullScreenIntent => 'Popup schermata di blocco';

  @override
  String get permBatteryOptimization => 'Ignora ottimizzazione batteria';

  @override
  String get permGranted => 'Attivo';

  @override
  String get permFix => 'Configura';

  @override
  String lockscreenHeader(int count, String time) {
    return '$count farmaco/i per le $time';
  }

  @override
  String get openApp => 'Apri Taricordi';

  @override
  String get noteHint => 'Aggiungi nota (opzionale)';

  @override
  String delayMinutesLabel(int minutes) {
    return '$minutes minuti dopo';
  }

  @override
  String get settingsSaved => 'Impostazioni salvate';

  @override
  String get backupSection => 'Backup e Dati';

  @override
  String get importJson => 'Importa JSON';

  @override
  String get exportJson => 'Esporta JSON';

  @override
  String get backupExportSuccess => 'Backup esportato';

  @override
  String backupImportSuccess(int imported, int skipped) {
    return 'Importati $imported farmaci ($skipped saltati)';
  }

  @override
  String backupImportError(String reason) {
    return 'Impossibile importare il backup: $reason';
  }

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get sourceCode => 'Codice Sorgente';

  @override
  String get snoozeTitle => 'Posticipa';

  @override
  String get medicineSection => 'Farmaco';

  @override
  String get additionalDetailsSection => 'Dettagli aggiuntivi';

  @override
  String get recipientLabel => 'Per chi (opzionale)';

  @override
  String get recipientHint => 'es. Mamma, Papà, o inserisci un nuovo nome';
}
