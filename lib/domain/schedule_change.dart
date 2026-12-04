import 'schedule_entry.dart';

class ScheduleReplacement {
  final int id;
  final int scheduleEntryId;

  final DateTime date;

  final String reason;
  final String kind;
  final String? swapId;

  final ScheduleEntry original;
  final ScheduleEntry effective;

  const ScheduleReplacement({
    required this.id,
    required this.scheduleEntryId,
    required this.date,
    required this.reason,
    required this.kind,
    required this.swapId,
    required this.original,
    required this.effective,
  });

  factory ScheduleReplacement.fromJson(Map<String, dynamic> json) {
    return ScheduleReplacement(
      id: json['id'] as int,
      scheduleEntryId: json['scheduleEntryId'] as int,
      date: DateTime.parse(json['date'] as String),
      reason: (json['reason'] ?? '') as String,
      kind: (json['kind'] ?? 'single') as String,
      swapId: json['swapId'] as String?,
      original: ScheduleEntry.fromJson(
        json['original'] as Map<String, dynamic>,
      ),
      effective: ScheduleEntry.fromJson(
        json['effective'] as Map<String, dynamic>,
      ),
    );
  }

  bool get isSwap => kind == 'swap';
}

class ScheduleSwap {
  final String id;
  final String reason;

  final List<ScheduleReplacement> replacements;

  const ScheduleSwap({
    required this.id,
    required this.reason,
    required this.replacements,
  });

  factory ScheduleSwap.fromJson(Map<String, dynamic> json) {
    final raw = json['replacements'];

    return ScheduleSwap(
      id: json['id'] as String,
      reason: (json['reason'] ?? '') as String,
      replacements: raw is List<dynamic>
          ? raw
                .whereType<Map<String, dynamic>>()
                .map(ScheduleReplacement.fromJson)
                .toList()
          : const [],
    );
  }
}
