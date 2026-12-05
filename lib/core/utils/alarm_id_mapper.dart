/// Pemetaan deterministik dari UUID pengingat menjadi integer ID 31-bit
/// yang aman untuk Android AlarmManager dan FlutterLocalNotifications.
class AlarmIdMapper {
  const AlarmIdMapper._();

  static const int _mainRange = 900000000;
  static const int _mainOffset = 1000;
  static const int _preOffset = 1000000000;

  /// ID untuk Alarm Penuh (H-0) pada package `alarm`.
  static int mainAlarmId(String reminderId) {
    final hash = _fnv1a32(reminderId);
    return _mainOffset + (hash % _mainRange);
  }

  /// ID untuk notifikasi pra-deadline (H-1, 1 jam, dll.) agar tidak
  /// pernah bertabrakan dengan ID Alarm Penuh.
  static int preReminderId(String reminderId, int offsetMinutes) {
    final hash = _fnv1a32('$reminderId:pre:$offsetMinutes');
    return _preOffset + (hash % _mainRange);
  }

  static int _fnv1a32(String input) {
    var hash = 0x811c9dc5;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
