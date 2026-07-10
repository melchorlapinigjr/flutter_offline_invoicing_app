enum ReminderFrequency { none, daily, weekly, monthly }

class ReminderSettings {
  final int id;
  final ReminderFrequency frequency;

  /// Anchor date+time. Which components matter depends on [frequency]:
  /// daily uses hour/minute, weekly uses weekday + hour/minute, monthly uses
  /// day + hour/minute.
  final DateTime dateTime;

  ReminderSettings({
    this.id = 1,
    this.frequency = ReminderFrequency.none,
    DateTime? dateTime,
  }) : dateTime = dateTime ?? DateTime(2000, 1, 1, 9);

  ReminderSettings copyWith({
    ReminderFrequency? frequency,
    DateTime? dateTime,
  }) {
    return ReminderSettings(
      id: id,
      frequency: frequency ?? this.frequency,
      dateTime: dateTime ?? this.dateTime,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'frequency': frequency.name,
      'date_time': dateTime.toIso8601String(),
    };
  }

  factory ReminderSettings.fromMap(Map<String, dynamic> map) {
    return ReminderSettings(
      id: map['id'] as int,
      frequency: ReminderFrequency.values.firstWhere(
        (value) => value.name == map['frequency'],
        orElse: () => ReminderFrequency.none,
      ),
      dateTime: DateTime.parse(map['date_time'] as String),
    );
  }
}
