import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SPEC-008 AC-1: Flutter 3.50.3, AGP 9+, Gradle 9.1+ & R8 config', () {
    // Covers: SPEC-008 AC-1
    test('Dockerfile and release workflow target Flutter 3.50.3', () {
      final dockerfile = File('Dockerfile').readAsStringSync();
      final workflow = File('.github/workflows/release.yml').readAsStringSync();

      expect(
        dockerfile,
        contains('3.50.3'),
        reason: 'Dockerfile must install Flutter 3.50.3',
      );
      expect(
        dockerfile,
        isNot(contains('ghcr.io/cirruslabs/flutter:3.29.3')),
        reason: 'Dockerfile must replace discontinued cirruslabs 3.29.3 image',
      );
      expect(
        workflow,
        contains("flutter-version: '3.50.3'"),
        reason: 'CI release workflow must pin Flutter 3.50.3',
      );
    });

    // Covers: SPEC-008 AC-1
    test('AGP >= 9.0.0 and Gradle >= 9.1.0 are configured', () {
      final settingsGradle = File('android/settings.gradle.kts').readAsStringSync();
      final agpMatch = RegExp(
        r'id\("com\.android\.application"\)\s+version\s+"(\d+)\.(\d+)\.(\d+)"',
      ).firstMatch(settingsGradle);
      expect(agpMatch, isNotNull, reason: 'AGP plugin declaration not found');
      final agpMajor = int.parse(agpMatch!.group(1)!);
      expect(agpMajor, greaterThanOrEqualTo(9), reason: 'AGP must be >= 9.0.0');

      final wrapperProps = File(
        'android/gradle/wrapper/gradle-wrapper.properties',
      ).readAsStringSync();
      final gradleMatch = RegExp(
        r'gradle-(\d+)\.(\d+)(?:\.(\d+))?-(?:all|bin)\.zip',
      ).firstMatch(wrapperProps);
      expect(gradleMatch, isNotNull, reason: 'Gradle distributionUrl not found');
      final gradleMajor = int.parse(gradleMatch!.group(1)!);
      final gradleMinor = int.parse(gradleMatch.group(2)!);
      expect(
        gradleMajor > 9 || (gradleMajor == 9 && gradleMinor >= 1),
        isTrue,
        reason: 'Gradle must be >= 9.1.0 for AGP 9+',
      );
    });

    // Covers: SPEC-008 AC-1
    test('Release build enables R8 minification, resource shrinking and ProGuard rules', () {
      final appGradle = File('android/app/build.gradle.kts').readAsStringSync();
      final gradleProps = File('android/gradle.properties').readAsStringSync();
      final proguardFile = File('android/app/proguard-rules.pro');

      expect(appGradle, contains('isMinifyEnabled = true'));
      expect(appGradle, contains('isShrinkResources = true'));
      expect(appGradle, contains('proguard-rules.pro'));
      expect(proguardFile.existsSync(), isTrue);
      expect(
        gradleProps,
        isNot(contains('android.enableJetifier=true')),
        reason: 'Legacy Jetifier flag should be removed',
      );
    });
  });

  group('SPEC-008 AC-2: Backward-compatible edge-to-edge & zero deprecated window APIs', () {
    // Covers: SPEC-008 AC-2
    test('MainActivity extends FlutterFragmentActivity and calls enableEdgeToEdge() before super.onCreate', () {
      final mainActivity = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt',
      ).readAsStringSync();

      expect(
        mainActivity,
        contains('import io.flutter.embedding.android.FlutterFragmentActivity'),
      );
      expect(
        mainActivity,
        contains('import androidx.activity.enableEdgeToEdge'),
      );
      expect(
        mainActivity,
        contains('class MainActivity : FlutterFragmentActivity()'),
      );

      final enableIdx = mainActivity.indexOf('enableEdgeToEdge()');
      final superOnCreateIdx = mainActivity.indexOf('super.onCreate(savedInstanceState)');
      expect(enableIdx, greaterThan(-1), reason: 'enableEdgeToEdge() must be called');
      expect(superOnCreateIdx, greaterThan(-1));
      expect(
        enableIdx,
        lessThan(superOnCreateIdx),
        reason: 'enableEdgeToEdge() must be called before super.onCreate(savedInstanceState)',
      );
    });

    // Covers: SPEC-008 AC-2
    test('lib/main.dart enables SystemUiMode.edgeToEdge at startup', () {
      final mainDart = File('lib/main.dart').readAsStringSync();

      expect(
        mainDart,
        contains('SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)'),
      );
    });

    // Covers: SPEC-008 AC-2
    test('No deprecated Android 15 window color APIs or edge-to-edge opt-outs exist in source', () {
      final forbiddenPatterns = [
        'setStatusBarColor',
        'setNavigationBarColor',
        'setNavigationBarDividerColor',
        'windowOptOutEdgeToEdgeEnforcement',
      ];

      final roots = [Directory('lib'), Directory('android/app/src/main')];
      for (final root in roots) {
        for (final entity in root.listSync(recursive: true)) {
          if (entity is! File) continue;
          final path = entity.path;
          if (!path.endsWith('.dart') &&
              !path.endsWith('.kt') &&
              !path.endsWith('.java') &&
              !path.endsWith('.xml')) {
            continue;
          }
          final content = entity.readAsStringSync();
          for (final forbidden in forbiddenPatterns) {
            expect(
              content,
              isNot(contains(forbidden)),
              reason: '$path must not use deprecated/forbidden "$forbidden"',
            );
          }
        }
      }
    });
  });
}
