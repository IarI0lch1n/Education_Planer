import 'academic_group.dart';
import 'schedule_entry.dart';

class ScheduleWeek {
  final DateTime date;
  final DateTime semesterStartDate;

  final int weekNumber;
  final String weekType;

  final AcademicGroup? group;

  final List<ScheduleEntry> entries;

  const ScheduleWeek({
    required this.date,
    required this.semesterStartDate,
    required this.weekNumber,
    required this.weekType,
    required this.group,
    required this.entries,
  });

  factory ScheduleWeek.fromJson(Map<String, dynamic> json) {
    final groupJson = json['group'];

    final items = json['items'];

    if (items is! List<dynamic>) {
      throw const FormatException('Schedule items must be a list');
    }

    return ScheduleWeek(
      date: DateTime.parse(json['date'] as String),
      semesterStartDate: DateTime.parse(json['semesterStartDate'] as String),
      weekNumber: json['weekNumber'] as int,
      weekType: json['weekType'] as String,
      group: groupJson is Map<String, dynamic>
          ? AcademicGroup.fromJson(groupJson)
          : null,
      entries: items
          .map((item) => ScheduleEntry.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get isOdd => weekType == 'odd';

  bool get isEven => weekType == 'even';

  String get weekLabel {
    final type = isOdd ? 'Odd' : 'Even';

    return 'Week $weekNumber · $type';
  }
}
