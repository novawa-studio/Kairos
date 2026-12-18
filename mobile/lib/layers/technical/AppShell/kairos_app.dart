import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/technical/AppShell/app_router.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

class KairosApp extends StatefulWidget {
  const KairosApp({super.key, required this.dependencies});

  final KairosDependencies dependencies;

  @override
  State<KairosApp> createState() => _KairosAppState();
}

class _KairosAppState extends State<KairosApp> {
  late final SessionCubit _sessionCubit = widget.dependencies.createSessionCubit()..restore();
  late final GoRouter _router = buildAppRouter(_sessionCubit);

  @override
  void dispose() {
    _router.dispose();
    _sessionCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
        providers: [
          RepositoryProvider<KairosDependencies>.value(value: widget.dependencies),
          RepositoryProvider<KairosApi>.value(value: widget.dependencies.api),
        ],
        child: BlocProvider<SessionCubit>.value(
          value: _sessionCubit,
          child: MaterialApp.router(
            title: 'Kairos',
            debugShowCheckedModeBanner: false,
            theme: buildKairosTheme(),
            darkTheme: buildKairosTheme(),
            themeMode: ThemeMode.dark,
            locale: const Locale('fr', 'FR'),
            supportedLocales: const [Locale('fr', 'FR')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            routerConfig: _router,
          ),
        ),
      );
}
