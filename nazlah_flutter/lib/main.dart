import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/store.dart';
import 'design/tokens.dart';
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
  state.refreshLocation();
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
          home: const Shell(),
        ),
      ),
    );
  }
}
