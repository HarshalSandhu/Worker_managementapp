import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'routes.dart';
import '../core/theme/app_theme.dart';
import '../core/providers/theme_provider.dart';
import '../core/providers/locale_provider.dart';
import '../services/auth_service.dart';
import '../l10n/app_localizations.dart';

class WorkerManagementApp extends StatelessWidget {
  const WorkerManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: Consumer<AuthService>(
        builder: (context, authService, _) {
          return Consumer2<LocaleProvider, ThemeProvider>(
            builder: (context, localeProvider, themeProvider, _) {
              return MaterialApp.router(
                title: 'Worker Management',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.getLightTheme(themeProvider.themeType),
                darkTheme: AppTheme.getDarkTheme(themeProvider.themeType),
                themeMode: themeProvider.themeMode,
                routerConfig: AppRouter.router(authService),
                locale: localeProvider.locale,
                supportedLocales: const [
                  Locale('en'),
                  Locale('hi'),
                ],
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
              );
            },
          );
        },
      ),
    );
  }
}
