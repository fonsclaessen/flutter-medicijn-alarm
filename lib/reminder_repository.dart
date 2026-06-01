import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'medication_reminder.dart';

class ReminderRepository {
  static const _remindersKey = 'medication_reminders';
  static const _nextIdKey = 'next_medication_reminder_id';

  Future<List<MedicationReminder>> loadReminders() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedReminders = preferences.getStringList(_remindersKey) ?? [];
    final reminders =
        encodedReminders
            .map((value) => jsonDecode(value) as Map<String, dynamic>)
            .map(MedicationReminder.fromJson)
            .toList()
          ..sort(_compareReminders);
    return reminders;
  }

  Future<MedicationReminder> create({
    required int hour,
    required int minute,
    required String medicineType,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final id = preferences.getInt(_nextIdKey) ?? 1;
    final reminder = MedicationReminder(
      id: id,
      hour: hour,
      minute: minute,
      medicineType: medicineType,
    );
    final reminders = await loadReminders();
    reminders.add(reminder);
    await _saveAll(preferences, reminders);
    await preferences.setInt(_nextIdKey, id + 1);
    return reminder;
  }

  Future<void> update(MedicationReminder reminder) async {
    final preferences = await SharedPreferences.getInstance();
    final reminders = await loadReminders();
    final index = reminders.indexWhere(
      (candidate) => candidate.id == reminder.id,
    );
    if (index == -1) {
      reminders.add(reminder);
    } else {
      reminders[index] = reminder;
    }
    await _saveAll(preferences, reminders);
  }

  Future<void> delete(int id) async {
    final preferences = await SharedPreferences.getInstance();
    final reminders = await loadReminders();
    reminders.removeWhere((reminder) => reminder.id == id);
    await _saveAll(preferences, reminders);
  }

  Future<void> _saveAll(
    SharedPreferences preferences,
    List<MedicationReminder> reminders,
  ) async {
    reminders.sort(_compareReminders);
    final encodedReminders = reminders
        .map((reminder) => jsonEncode(reminder.toJson()))
        .toList(growable: false);
    await preferences.setStringList(_remindersKey, encodedReminders);
  }

  static int _compareReminders(MedicationReminder a, MedicationReminder b) {
    final timeComparison = (a.hour * 60 + a.minute).compareTo(
      b.hour * 60 + b.minute,
    );
    if (timeComparison != 0) {
      return timeComparison;
    }
    return a.medicineType.toLowerCase().compareTo(b.medicineType.toLowerCase());
  }
}
