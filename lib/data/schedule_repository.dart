import '../domain/schedule_entry.dart';
import '../domain/schedule_week.dart';
import 'result.dart';

abstract class ScheduleRepository {
  Future<Result<ScheduleWeek>> fetchCurrentSchedule({
    DateTime? date,
    int? groupId,
  });

  Future<Result<List<ScheduleEntry>>> fetchSchedule({
    int? groupId,
    String? weekType,
  });
}
