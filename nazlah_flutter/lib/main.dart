import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/store.dart';
import 'data/widget_sync.dart';
import 'design/tokens.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: DColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  final state = await AppState.open();
  runApp(DalilApp(state: state));
  // Website: no app-style onboarding; the browser asks for location as usual.
  // App: only ask after onboarding has explained why.
  if (kIsWeb || state.onboarded) await state.refreshLocation();
  await state.ratings.init();
  WidgetSync.attach(state);
}

class DalilApp extends StatelessWidget {
  const DalilApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: state.isAr ? 'دليل' : 'Dalil',
          debugShowCheckedModeBanner: false,
          theme: dalilTheme(),
          themeMode: ThemeMode.dark,
          locale: Locale(state.language),
          builder: (context, child) => Directionality(
            textDirection: state.isAr ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          home: kIsWeb || state.onboarded ? const Shell() : const OnboardingScreen(),
        ),
      ),
    );
  }
}
