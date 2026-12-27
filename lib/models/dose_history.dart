import 'enums.dart';

class DoseHistory {
  final int? id;
  final int medicineId;
  final String medicineName;
  final String medicineDosage;
  final String medicineType;
  final String scheduledDate; // yyyy-MM-dd
  final int scheduledMinutes;
  final String? actualTakenTime;
  final DoseStatus status;
  const DoseHistory({this.id, required this.medicineId, required this.medicineName, required this.medicineDosage,
    required this.medicineType, required this.scheduledDate, required this.scheduledMinutes, this.actualTakenTime, required this.status});

  Map<String, dynamic> toMap() => {
    'id': id, 'medicineId': medicineId, 'medicineName': medicineName, 'medicineDosage': medicineDosage,
    'medicineType': medicineType, 'scheduledDate': scheduledDate, 'scheduledMinutes': scheduledMinutes,
    'actualTakenTime': actualTakenTime, 'status': status.name,
  };
  factory DoseHistory.fromMap(Map<String, dynamic> m) => DoseHistory(
    id: m['id'] as int?, medicineId: m['medicineId'] as int, medicineName: (m['medicineName'] as String?) ?? '',
    medicineDosage: (m['medicineDosage'] as String?) ?? '', medicineType: (m['medicineType'] as String?) ?? 'other',
    scheduledDate: m['scheduledDate'] as String, scheduledMinutes: m['scheduledMinutes'] as int,
    actualTakenTime: m['actualTakenTime'] as String?, status: DoseStatusX.fromName(m['status'] as String?));

  DoseHistory copyWith({int? id, DoseStatus? status, String? actualTakenTime, bool clearActual=false}) => DoseHistory(
    id: id ?? this.id, medicineId: medicineId, medicineName: medicineName, medicineDosage: medicineDosage,
    medicineType: medicineType, scheduledDate: scheduledDate, scheduledMinutes: scheduledMinutes,
    actualTakenTime: clearActual ? null : (actualTakenTime ?? this.actualTakenTime), status: status ?? this.status);
}

class ScheduledDose {
  final int medicineId;
  final String medicineName;
  final String dosage;
  final MedicineType type;
  final String scheduledDate;
  final int scheduledMinutes;
  final DoseStatus status;
  final String? actualTakenTime;
  final int? historyId;
  const ScheduledDose({required this.medicineId, required this.medicineName, required this.dosage, required this.type,
    required this.scheduledDate, required this.scheduledMinutes, required this.status, this.actualTakenTime, this.historyId});
  bool get isActionable => status == DoseStatus.upcoming;
  ScheduledDose copyWith({DoseStatus? status, String? actualTakenTime, int? historyId}) => ScheduledDose(
    medicineId: medicineId, medicineName: medicineName, dosage: dosage, type: type, scheduledDate: scheduledDate,
    scheduledMinutes: scheduledMinutes, status: status ?? this.status, actualTakenTime: actualTakenTime ?? this.actualTakenTime,
    historyId: historyId ?? this.historyId);
}
