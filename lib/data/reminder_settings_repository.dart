import '../models/reminder_settings.dart';
import 'database_helper.dart';

class ReminderSettingsRepository {
  Future<ReminderSettings> get() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('reminder_settings', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) {
      final settings = ReminderSettings();
      await db.insert('reminder_settings', settings.toMap());
      return settings;
    }
    return ReminderSettings.fromMap(rows.first);
  }

  Future<void> save(ReminderSettings settings) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'reminder_settings',
      settings.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
  }
}
