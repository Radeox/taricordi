import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';

void main() {
  runApp(const ProviderScope(child: TaricordiBootstrapApp()));
}

class TaricordiBootstrapApp extends StatelessWidget {
  const TaricordiBootstrapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(
        body: Center(child: Text('Taricordi')),
      ),
    );
  }
}
