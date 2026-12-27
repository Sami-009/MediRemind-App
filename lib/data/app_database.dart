import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/medicine.dart';
import '../models/dose_history.dart';
import '../models/enums.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'mediremind.db');
    return openDatabase(path, version: 1, onConfigure: (d) async {
      await d.execute('PRAGMA foreign_keys = ON');
    }, onCreate: (d, v) async {
      await d.execute('''
        CREATE TABLE medicines(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          dosage TEXT NOT NULL,
          instructions TEXT NOT NULL,
          startDate TEXT NOT NULL,
          endDate TEXT,
          frequency TEXT NOT NULL,
          notes TEXT NOT NULL,
          isActive INTEGER NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');
      await d.execute('''
        CREATE TABLE reminder_times(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          medicineId INTEGER NOT NULL,
          hour INTEGER NOT NULL,
          minute INTEGER NOT NULL,
          FOREIGN KEY(medicineId) REFERENCES medicines(id) ON DELETE CASCADE
        )
      ''');
      await d.execute('''
        CREATE TABLE dose_history(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          medicineId INTEGER NOT NULL,
          medicineName TEXT NOT NULL,
          medicineDosage TEXT NOT NULL,
          medicineType TEXT NOT NULL,
          scheduledDate TEXT NOT NULL,
          scheduledMinutes INTEGER NOT NULL,
          actualTakenTime TEXT,
          status TEXT NOT NULL
        )
      ''');
      await d.execute('CREATE INDEX idx_dose_date ON dose_history(scheduledDate)');
      await d.execute('CREATE INDEX idx_dose_med ON dose_history(medicineId)');
      await d.execute('CREATE INDEX idx_rem_med ON reminder_times(medicineId)');
    });
  }

  Future<List<Medicine>> getAllMedicines() async {
    final d = await db;
    final rows = await d.query('medicines', orderBy: 'name COLLATE NOCASE ASC');
    final timeRows = await d.query('reminder_times', orderBy: 'hour ASC, minute ASC');
    final timesByMedicine = <int, List<ReminderTime>>{};
    for (final row in timeRows) {
      final t = ReminderTime.fromMap(row);
      timesByMedicine.putIfAbsent(t.medicineId, () => []).add(t);
    }
    return rows
        .map((r) => Medicine.fromMap(r, times: timesByMedicine[r['id'] as int] ?? const []))
        .toList();
  }

  Future<Medicine?> getMedicine(int id) async {
    final d = await db;
    final rows = await d.query('medicines', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final times = await getReminderTimes(id);
    return Medicine.fromMap(rows.first, times: times);
  }

  Future<List<ReminderTime>> getReminderTimes(int medicineId) async {
    final d = await db;
    final rows = await d.query('reminder_times', where: 'medicineId = ?', whereArgs: [medicineId], orderBy: 'hour ASC, minute ASC');
    return rows.map(ReminderTime.fromMap).toList();
  }

  Future<int> insertMedicine(Medicine med, List<ReminderTime> times) async {
    final d = await db;
    return d.transaction((txn) async {
      final id = await txn.insert('medicines', med.toMap()..remove('id'));
      for (final t in times) {
        await txn.insert('reminder_times', {'medicineId': id, 'hour': t.hour, 'minute': t.minute});
      }
      return id;
    });
  }

  Future<void> updateMedicine(Medicine med, List<ReminderTime> times) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.update('medicines', med.toMap()..remove('id'), where: 'id = ?', whereArgs: [med.id]);
      await txn.delete('reminder_times', where: 'medicineId = ?', whereArgs: [med.id]);
      for (final t in times) {
        await txn.insert('reminder_times', {'medicineId': med.id, 'hour': t.hour, 'minute': t.minute});
      }
    });
  }

  Future<void> deleteMedicine(int id) async {
    final d = await db;
    await d.delete('medicines', where: 'id = ?', whereArgs: [id]);
    await d.delete('reminder_times', where: 'medicineId = ?', whereArgs: [id]);
    // keep history for records? the old app removed alarms but history FK cascade wasn't set; keep history rows but they remain.
  }

  Future<void> setMedicineActive(int id, bool active) async {
    final d = await db;
    await d.update('medicines', {'isActive': active ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<DoseHistory>> getHistoryForDate(String dateKey) async {
    final d = await db;
    final rows = await d.query('dose_history', where: 'scheduledDate = ?', whereArgs: [dateKey]);
    return rows.map(DoseHistory.fromMap).toList();
  }

  Future<List<DoseHistory>> getHistoryForMedicine(int medicineId) async {
    final d = await db;
    final rows = await d.query('dose_history', where: 'medicineId = ?', whereArgs: [medicineId], orderBy: 'scheduledDate DESC, scheduledMinutes DESC');
    return rows.map(DoseHistory.fromMap).toList();
  }

  Future<List<DoseHistory>> getAllHistory() async {
    final d = await db;
    final rows = await d.query('dose_history', orderBy: 'scheduledDate DESC, scheduledMinutes DESC');
    return rows.map(DoseHistory.fromMap).toList();
  }

  Future<DoseHistory?> findDose(int medicineId, String dateKey, int minutes) async {
    final d = await db;
    final rows = await d.query('dose_history',
      where: 'medicineId = ? AND scheduledDate = ? AND scheduledMinutes = ?',
      whereArgs: [medicineId, dateKey, minutes], limit: 1);
    if (rows.isEmpty) return null;
    return DoseHistory.fromMap(rows.first);
  }

  Future<int> insertHistory(DoseHistory h) async {
    final d = await db;
    return d.insert('dose_history', h.toMap()..remove('id'));
  }

  Future<void> insertHistoryBatch(List<DoseHistory> items) async {
    if (items.isEmpty) return;
    final d = await db;
    final batch = d.batch();
    for (final h in items) {
      batch.insert('dose_history', h.toMap()..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateHistory(DoseHistory h) async {
    final d = await db;
    await d.update('dose_history', h.toMap()..remove('id'), where: 'id = ?', whereArgs: [h.id]);
  }

  Future<void> upsertDoseStatus({
    required int medicineId,
    required String medicineName,
    required String medicineDosage,
    required String medicineType,
    required String scheduledDate,
    required int scheduledMinutes,
    required String status,
    String? actualTakenTime,
  }) async {
    final existing = await findDose(medicineId, scheduledDate, scheduledMinutes);
    final h = DoseHistory(
      id: existing?.id,
      medicineId: medicineId,
      medicineName: medicineName,
      medicineDosage: medicineDosage,
      medicineType: medicineType,
      scheduledDate: scheduledDate,
      scheduledMinutes: scheduledMinutes,
      actualTakenTime: actualTakenTime,
      status: DoseStatusX.fromName(status),
    );
    if (existing == null) {
      await insertHistory(h);
    } else {
      await updateHistory(h);
    }
  }
}
