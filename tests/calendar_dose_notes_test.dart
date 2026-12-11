import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
import 'package:taricordi/ui/app.dart';

void main() {
  group('SPEC-005 Calendar Dose Notes', () {
    // Covers: SPEC-005 AC-10
    testWidgets(
        'displays saved notes on delayed and resolved dose cards and omits them when absent',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final gateway = FakeAlarmPlatformGateway();
      final medRepo = MedicineRepository(db);
      final logRepo = DoseLogRepository(db);
      final settingsRepo = SettingsRepository(db);
      final doseActions = DoseActionService(db, medRepo, logRepo, settingsRepo);

      final fixedNow = DateTime(2026, 6, 1, 10, 0);

      final medDelayed = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedDelayed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );
      final medTakenWithNote = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedTakenNote',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      final medTakenNoNote = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedNoNote',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 30, quantity: 1.0)],
      );

      await doseActions.delayDose(
        medDelayed,
        DateTime(2026, 6, 1, 9, 0),
        delay: const Duration(hours: 2),
        note: 'Took after lunch',
        now: fixedNow,
      );
      await doseActions.confirmDose(
        medTakenWithNote,
        DateTime(2026, 6, 1, 8, 0),
        note: 'Half tablet',
        now: fixedNow,
      );
      await doseActions.confirmDose(
        medTakenNoNote,
        DateTime(2026, 6, 1, 8, 30),
        note: '   ',
        now: fixedNow,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            alarmPlatformGatewayProvider.overrideWithValue(gateway),
            clockProvider.overrideWithValue(() => fixedNow),
          ],
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Delayed dose card shows its note
      expect(find.text('Took after lunch'), findsOneWidget);

      // Expand Resolved section -> shows note on MedTakenNote, nothing extra for MedNoNote
      await tester.tap(find.byKey(const Key('resolved_section_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Half tablet'), findsOneWidget);
      // Only 2 note icons total (1 for delayed, 1 for resolved with note; 0 for MedNoNote)
      expect(find.byIcon(Icons.sticky_note_2_outlined), findsNWidgets(2));
    });
  });
}
