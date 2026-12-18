import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'screens/home_shell.dart';
import 'state/expense_controller.dart';
import 'state/expense_scope.dart';

/// Root widget for PesoTrack.
class PesoTrackApp extends StatelessWidget {
  const PesoTrackApp({super.key, required this.controller});

  final ExpenseController controller;

  @override
  Widget build(BuildContext context) {
    return ExpenseScope(
      controller: controller,
      child: MaterialApp(
        title: 'PesoTrack',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const HomeShell(),
      ),
    );
  }
}
