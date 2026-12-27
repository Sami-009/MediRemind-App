enum MedicineType { tablet, capsule, syrup, injection, drops, other }

extension MedicineTypeX on MedicineType {
  String get label => switch (this) {
    MedicineType.tablet => 'Tablet',
    MedicineType.capsule => 'Capsule',
    MedicineType.syrup => 'Syrup',
    MedicineType.injection => 'Injection',
    MedicineType.drops => 'Drops',
    MedicineType.other => 'Other',
  };
  String get icon => switch (this) {
    MedicineType.tablet => '💊',
    MedicineType.capsule => '🟣',
    MedicineType.syrup => '🧴',
    MedicineType.injection => '💉',
    MedicineType.drops => '💧',
    MedicineType.other => '🩺',
  };
  static MedicineType fromName(String? name) =>
    MedicineType.values.where((e) => e.name == name).firstOrNull ?? MedicineType.other;
}

enum DoseStatus { upcoming, taken, skipped, missed }

extension DoseStatusX on DoseStatus {
  String get label => switch (this) {
    DoseStatus.upcoming => 'Upcoming',
    DoseStatus.taken => 'Taken',
    DoseStatus.skipped => 'Skipped',
    DoseStatus.missed => 'Missed',
  };
  static DoseStatus fromName(String? name) =>
    DoseStatus.values.where((e) => e.name == name).firstOrNull ?? DoseStatus.upcoming;
}
