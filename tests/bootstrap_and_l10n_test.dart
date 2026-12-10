import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';

void main() {
  group('SPEC-001 Bootstrap & Localization', () {
    // Covers: SPEC-001 AC-1
    test('Android configuration and gitignore satisfy SPEC-001 AC-1', () {
      final gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('.sdd_test_checkpoint.json'));

      final gradleFile = File('android/app/build.gradle.kts').existsSync()
          ? File('android/app/build.gradle.kts')
          : File('android/app/build.gradle');
      expect(gradleFile.existsSync(), isTrue);
      final gradleContent = gradleFile.readAsStringSync();

      expect(gradleContent, contains('it.radeox.taricordi'));

      final minSdkMatch = RegExp(r'minSdk\s*=\s*(\d+)').firstMatch(gradleContent);
      expect(minSdkMatch, isNotNull, reason: 'minSdk must be explicitly configured');
      final minSdk = int.parse(minSdkMatch!.group(1)!);
      expect(minSdk, greaterThanOrEqualTo(26));
    });

    // Covers: SPEC-001 AC-2
    test('AppLocalizations resolves EN and IT strings for appTitle and units', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final it = await AppLocalizations.delegate.load(const Locale('it'));

      expect(en.appTitle, equals('Taricordi'));
      expect(it.appTitle, equals('Taricordi'));

      expect(en.unitPills, isNotEmpty);
      expect(en.unitTablets, isNotEmpty);
      expect(en.unitCapsules, isNotEmpty);
      expect(en.unitMl, isNotEmpty);
      expect(en.unitDrops, isNotEmpty);
      expect(en.unitApplications, isNotEmpty);
      expect(en.unitPuffs, isNotEmpty);
      expect(en.unitMg, isNotEmpty);
      expect(en.unitGrams, isNotEmpty);
      expect(en.unitSachets, isNotEmpty);
      expect(en.unitCustom, isNotEmpty);

      expect(it.unitPills, isNotEmpty);
      expect(it.unitTablets, isNotEmpty);
      expect(it.unitCapsules, isNotEmpty);
      expect(it.unitMl, isNotEmpty);
      expect(it.unitDrops, isNotEmpty);
      expect(it.unitApplications, isNotEmpty);
      expect(it.unitPuffs, isNotEmpty);
      expect(it.unitMg, isNotEmpty);
      expect(it.unitGrams, isNotEmpty);
      expect(it.unitSachets, isNotEmpty);
      expect(it.unitCustom, isNotEmpty);

      expect(it.unitPills, isNot(equals(en.unitPills)));
    });
  });
}
