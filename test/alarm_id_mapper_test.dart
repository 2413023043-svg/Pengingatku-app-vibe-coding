import 'package:flutter_test/flutter_test.dart';
import 'package:alarm_task_reminder/core/utils/alarm_id_mapper.dart';

void main() {
  test('ID alarm utama dan pre-reminder deterministik serta tidak bertabrakan', () {
    const idA = 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11';
    const idB = 'b1eebc99-9c0b-4ef8-bb6d-6bb9bd380a22';

    final mainA1 = AlarmIdMapper.mainAlarmId(idA);
    final mainA2 = AlarmIdMapper.mainAlarmId(idA);
    final mainB = AlarmIdMapper.mainAlarmId(idB);
    final preA60 = AlarmIdMapper.preReminderId(idA, 60);
    final preA1440 = AlarmIdMapper.preReminderId(idA, 1440);

    expect(mainA1, equals(mainA2));
    expect(mainA1, isNot(equals(mainB)));
    expect(mainA1, greaterThanOrEqualTo(1000));
    expect(preA60, greaterThanOrEqualTo(1000000000));
    expect(preA60, isNot(equals(mainA1)));
    expect(preA60, isNot(equals(preA1440)));
  });
}
