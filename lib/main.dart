import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/transaction_repository.dart';
import 'state/expense_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final preferences = await SharedPreferences.getInstance();
  final controller = ExpenseController(
    SharedPreferencesTransactionRepository(preferences),
  );
  await controller.load();

  runApp(PesoTrackApp(controller: controller));
}
