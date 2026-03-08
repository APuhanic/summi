import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:local_storage/local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'routing/router.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureLocalStorage(),
    ),
  );

  await LocaleSettings.useDeviceLocale();
  runApp(TranslationProvider(child: const ProviderScope(child: FinVaultApp())));
}

class FinVaultApp extends ConsumerWidget {
  const FinVaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefsAsync = ref.watch(appPreferencesProvider);

    return switch (prefsAsync) {
      AsyncData() => _buildApp(context, ref),
      AsyncError(:final error) => MaterialApp(
          home: Scaffold(body: Center(child: Text('Failed to load: $error'))),
        ),
      _ => const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
    };
  }

  Widget _buildApp(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: t.app.name,
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
