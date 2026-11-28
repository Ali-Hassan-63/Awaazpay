import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/app_dependencies.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/data_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/voice_provider.dart';

class AwaazPayApp extends StatefulWidget {
  const AwaazPayApp({super.key, required this.deps, this.initialLocation = '/'});
  final AppDependencies deps;
  final String initialLocation;

  @override
  State<AwaazPayApp> createState() => _AwaazPayAppState();
}

class _AwaazPayAppState extends State<AwaazPayApp> {
  late final GoRouter _router = AppRouter.create(
    auth: widget.deps.auth,
    settings: widget.deps.settings,
    initialLocation: widget.initialLocation,
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.deps;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: d.settings),
        ChangeNotifierProvider<AuthProvider>.value(value: d.auth),
        ChangeNotifierProvider<DataProvider>.value(value: d.data),
        ChangeNotifierProvider<VoiceProvider>.value(value: d.voice),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, s, _) => MaterialApp.router(
          title: 'AwaazPay',
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          theme: AppTheme.light(lang: s.language, highContrast: s.highContrast),
          locale: Locale(s.language),
          supportedLocales: const [Locale('en'), Locale('ur')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return Directionality(
              textDirection: s.isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: MediaQuery(
                data: mq.copyWith(textScaler: TextScaler.linear(s.textScale)),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        ),
      ),
    );
  }
}
