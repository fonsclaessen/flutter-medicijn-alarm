import 'package:flutter/material.dart';

import 'medication_reminder.dart';
import 'notification_service.dart';
import 'reminder_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notificationService = NotificationService();
  final repository = ReminderRepository();
  await notificationService.initialize();
  await _rescheduleSavedReminders(repository, notificationService);
  runApp(
    MedicationApp(
      notificationService: notificationService,
      repository: repository,
    ),
  );
}

Future<void> _rescheduleSavedReminders(
  ReminderRepository repository,
  ReminderScheduler notificationService,
) async {
  final reminders = await repository.loadReminders();
  for (final reminder in reminders) {
    await notificationService.cancel(reminder.id);
    await notificationService.scheduleDaily(reminder);
  }
}

class MedicationApp extends StatelessWidget {
  MedicationApp({
    required this.notificationService,
    super.key,
    ReminderRepository? repository,
  }) : repository = repository ?? ReminderRepository();

  final ReminderScheduler notificationService;
  final ReminderRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medicijn Alarm',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: ReminderListPage(
        repository: repository,
        notificationService: notificationService,
      ),
    );
  }
}

class ReminderListPage extends StatefulWidget {
  const ReminderListPage({
    required this.repository,
    required this.notificationService,
    super.key,
  });

  final ReminderRepository repository;
  final ReminderScheduler notificationService;

  @override
  State<ReminderListPage> createState() => _ReminderListPageState();
}

class _ReminderListPageState extends State<ReminderListPage> {
  late Future<List<MedicationReminder>> _remindersFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _remindersFuture = widget.repository.loadReminders();
  }

  Future<void> _openForm([MedicationReminder? reminder]) async {
    final result = await showModalBottomSheet<_ReminderFormResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => ReminderForm(reminder: reminder),
    );

    if (result == null) {
      return;
    }

    final MedicationReminder savedReminder;
    if (reminder == null) {
      savedReminder = await widget.repository.create(
        hour: result.time.hour,
        minute: result.time.minute,
        medicineType: result.medicineType,
      );
      await widget.notificationService.scheduleDaily(savedReminder);
    } else {
      final updated = reminder.copyWith(
        hour: result.time.hour,
        minute: result.time.minute,
        medicineType: result.medicineType,
      );
      await widget.notificationService.cancel(updated.id);
      await widget.repository.update(updated);
      await widget.notificationService.scheduleDaily(updated);
      savedReminder = updated;
    }

    if (mounted) {
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_scheduleMessageFor(savedReminder))),
      );
    }
  }

  Future<void> _deleteReminder(MedicationReminder reminder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Moment verwijderen?'),
        content: Text('${reminder.medicineType} om ${reminder.formattedTime}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuleren'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Verwijderen'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    await widget.notificationService.cancel(reminder.id);
    await widget.repository.delete(reminder.id);
    if (mounted) {
      setState(_reload);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Alarm verwijderd')));
    }
  }

  String _scheduleMessageFor(MedicationReminder reminder) {
    final now = TimeOfDay.now();
    final reminderMinutes = reminder.hour * 60 + reminder.minute;
    final nowMinutes = now.hour * 60 + now.minute;
    final day = reminderMinutes > nowMinutes ? 'vandaag' : 'morgen';
    return 'Alarm gepland voor $day om ${reminder.formattedTime}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicijn momenten'),
        actions: [
          IconButton(
            tooltip: 'Nieuw moment',
            icon: const Icon(Icons.add),
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: FutureBuilder<List<MedicationReminder>>(
        future: _remindersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final reminders = snapshot.data ?? [];
          if (reminders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.notifications_none, size: 56),
                    const SizedBox(height: 16),
                    Text(
                      'Nog geen medicijnmomenten',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Nieuw moment'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reminders.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final reminder = reminders[index];
              return ListTile(
                leading: SizedBox(
                  width: 64,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Text(
                        reminder.formattedTime,
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                title: Text(reminder.medicineType),
                subtitle: const Text('Dagelijks alarm'),
                onTap: () => _openForm(reminder),
                trailing: IconButton(
                  tooltip: 'Verwijderen',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteReminder(reminder),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ReminderForm extends StatefulWidget {
  const ReminderForm({this.reminder, super.key});

  final MedicationReminder? reminder;

  @override
  State<ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<ReminderForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _medicineController;
  late TimeOfDay _selectedTime;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;
    _medicineController = TextEditingController(
      text: reminder?.medicineType ?? '',
    );
    _selectedTime = reminder == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: reminder.hour, minute: reminder.minute);
  }

  @override
  void dispose() {
    _medicineController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (time != null) {
      setState(() => _selectedTime = time);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.of(context).pop(
      _ReminderFormResult(
        time: _selectedTime,
        medicineType: _medicineController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          top: 24,
          right: 24,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.reminder == null ? 'Nieuw moment' : 'Moment aanpassen',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule),
                label: Text(_selectedTime.format(context)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _medicineController,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Medicijnsoort of naam',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vul een medicijnsoort of naam in';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('Opslaan')),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderFormResult {
  const _ReminderFormResult({required this.time, required this.medicineType});

  final TimeOfDay time;
  final String medicineType;
}
