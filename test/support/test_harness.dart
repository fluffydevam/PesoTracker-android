import 'package:flutter_application_1/app.dart';
import 'package:flutter_application_1/state/expense_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

/// Fixed "now" used by widget tests: Friday, December 18, 2026 at 10:30.
final DateTime fixedTestNow = DateTime(2026, 12, 18, 10, 30);

class AppHarness {
  const AppHarness({
    required this.repository,
    required this.controller,
    required this.now,
  });

  final FakeTransactionRepository repository;
  final ExpenseController controller;
  final DateTime now;
}

/// Pumps the real app on a phone-sized surface (390 x 844 logical pixels).
Future<AppHarness> pumpPesoTrack(
  WidgetTester tester, {
  FakeTransactionRepository? repository,
  DateTime? now,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final fake = repository ?? FakeTransactionRepository();
  final clock = now ?? fixedTestNow;
  final controller = ExpenseController(fake, clock: () => clock);
  await controller.load();
  addTearDown(controller.dispose);

  await tester.pumpWidget(PesoTrackApp(controller: controller));
  await tester.pumpAndSettle();

  return AppHarness(repository: fake, controller: controller, now: clock);
}
