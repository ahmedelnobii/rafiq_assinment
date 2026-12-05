import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/di/injection.dart';
import '../features/auth/presentation/viewmodels/auth_session_cubit.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class RafiqApp extends StatefulWidget {
  const RafiqApp({super.key});

  @override
  State<RafiqApp> createState() => _RafiqAppState();
}

class _RafiqAppState extends State<RafiqApp> {
  late final AuthSessionCubit _authSessionCubit;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _authSessionCubit = getIt<AuthSessionCubit>()..checkSession();
    _appRouter = AppRouter(_authSessionCubit);
  }

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _authSessionCubit,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (_, _) {
          return MaterialApp.router(
            title: 'رفيق',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [
              Locale('ar'),
              Locale('en'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme,
            routerConfig: _appRouter.router,
          );
        },
      ),
    );
  }
}
