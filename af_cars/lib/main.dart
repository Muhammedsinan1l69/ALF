import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/db/app_database.dart';
import 'screens/splash_screen.dart';
import 'services/sync_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  await db.init();
  final appState = AppState(db: db, syncService: SupabaseSyncService());
  appState.load();
  unawaited(appState.startSync());
  runApp(AlfCarsApp(state: appState));
}

class AlfCarsApp extends StatelessWidget {
  const AlfCarsApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: Builder(
        builder: (context) {
          final appState = context.watch<AppState>();
          return MaterialApp(
            title: 'ALF Cars',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: appState.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
