import 'package:flutter_test/flutter_test.dart';
import 'package:medicijn_alarm/main.dart';
import 'package:medicijn_alarm/medication_reminder.dart';
import 'package:medicijn_alarm/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeReminderScheduler implements ReminderScheduler {
  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> scheduleDaily(MedicationReminder reminder) async {}
}

void main() {
  testWidgets('shows empty medication reminder state', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MedicationApp(notificationService: FakeReminderScheduler()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Medicijn momenten'), findsOneWidget);
    expect(find.text('Nog geen medicijnmomenten'), findsOneWidget);
    expect(find.text('Nieuw moment'), findsOneWidget);
  });
}
