class MedicationReminder {
  const MedicationReminder({
    required this.id,
    required this.hour,
    required this.minute,
    required this.medicineType,
  });

  final int id;
  final int hour;
  final int minute;
  final String medicineType;

  MedicationReminder copyWith({
    int? id,
    int? hour,
    int? minute,
    String? medicineType,
  }) {
    return MedicationReminder(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      medicineType: medicineType ?? this.medicineType,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'medicineType': medicineType,
    };
  }

  factory MedicationReminder.fromJson(Map<String, Object?> json) {
    return MedicationReminder(
      id: json['id'] as int,
      hour: json['hour'] as int,
      minute: json['minute'] as int,
      medicineType: json['medicineType'] as String,
    );
  }

  String get formattedTime {
    final hourText = hour.toString().padLeft(2, '0');
    final minuteText = minute.toString().padLeft(2, '0');
    return '$hourText:$minuteText';
  }
}
