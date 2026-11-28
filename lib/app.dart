import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/models/app_settings.dart';
import 'features/home/home_screen.dart';
import 'l10n/app_strings.dart';
import 'shared/providers/app_providers.dart';
import 'shared/theme/app_theme.dart';

class ChessApp extends ConsumerWidget {
  const ChessApp({super.key, this.locale});

  /// Optional explicit locale override (used by tests).
  /// When `null` (production), follows the device system locale automatically.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themePref = ref.watch(
      settingsProvider.select((s) => s.themePreference),
    );
    final themeMode = switch (themePref) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };

    return MaterialApp(
      onGenerateTitle: (context) => AppStrings.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localeResolutionCallback: AppStrings.resolveLocale,
      localizationsDelegates: const [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const HomeScreen(),
    );
  }
}
