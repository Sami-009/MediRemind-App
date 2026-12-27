import 'enums.dart';

class ReminderTime {
  final int? id;
  final int medicineId;
  final int hour;
  final int minute;
  const ReminderTime({this.id, required this.medicineId, required this.hour, required this.minute});
  int get minutesOfDay => hour * 60 + minute;
  Map<String, dynamic> toMap() => {'id': id, 'medicineId': medicineId, 'hour': hour, 'minute': minute};
  factory ReminderTime.fromMap(Map<String, dynamic> m) => ReminderTime(
    id: m['id'] as int?, medicineId: m['medicineId'] as int, hour: m['hour'] as int, minute: m['minute'] as int);
  ReminderTime copyWith({int? id, int? medicineId, int? hour, int? minute}) => ReminderTime(
    id: id ?? this.id, medicineId: medicineId ?? this.medicineId, hour: hour ?? this.hour, minute: minute ?? this.minute);
}

class Medicine {
  final int? id;
  final String name;
  final MedicineType type;
  final String dosage;
  final String instructions;
  final String startDate; // yyyy-MM-dd
  final String? endDate;
  final String frequency;
  final String notes;
  final bool isActive;
  final String createdAt;
  final List<ReminderTime> reminderTimes;
  const Medicine({
    this.id, required this.name, required this.type, required this.dosage,
    required this.instructions, required this.startDate, this.endDate,
    required this.frequency, required this.notes, required this.isActive,
    required this.createdAt, this.reminderTimes = const [],
  });

  Medicine copyWith({int? id, String? name, MedicineType? type, String? dosage, String? instructions,
    String? startDate, String? endDate, bool clearEndDate=false, String? frequency, String? notes,
    bool? isActive, String? createdAt, List<ReminderTime>? reminderTimes}) => Medicine(
      id: id ?? this.id, name: name ?? this.name, type: type ?? this.type, dosage: dosage ?? this.dosage,
      instructions: instructions ?? this.instructions, startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate), frequency: frequency ?? this.frequency,
      notes: notes ?? this.notes, isActive: isActive ?? this.isActive, createdAt: createdAt ?? this.createdAt,
      reminderTimes: reminderTimes ?? this.reminderTimes);

  Map<String, dynamic> toMap() => {
    'id': id, 'name': name, 'type': type.name, 'dosage': dosage, 'instructions': instructions,
    'startDate': startDate, 'endDate': endDate, 'frequency': frequency, 'notes': notes,
    'isActive': isActive ? 1 : 0, 'createdAt': createdAt,
  };

  factory Medicine.fromMap(Map<String, dynamic> m, {List<ReminderTime> times = const []}) => Medicine(
    id: m['id'] as int?, name: (m['name'] as String?) ?? '', type: MedicineTypeX.fromName(m['type'] as String?),
    dosage: (m['dosage'] as String?) ?? '', instructions: (m['instructions'] as String?) ?? '',
    startDate: (m['startDate'] as String?) ?? '2026-01-01', endDate: m['endDate'] as String?,
    frequency: (m['frequency'] as String?) ?? 'Daily', notes: (m['notes'] as String?) ?? '',
    isActive: (m['isActive'] as int? ?? 1) == 1, createdAt: (m['createdAt'] as String?) ?? DateTime.now().toIso8601String(),
    reminderTimes: times,
  );
}
