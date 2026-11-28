import '../../../models/enums.dart';
import '../../../models/medication.dart';
import '../../../models/medication_log.dart';

/// One scheduled dose of a medication on a given day, with its recorded status
/// (or [MedicationStatus.pending] if not answered yet).
class MedSlot {
  const MedSlot({
    required this.medication,
    required this.scheduledTime,
    this.log,
  });

  final Medication medication;
  final DateTime scheduledTime;
  final MedicationLog? log;

  bool get isPast => scheduledTime.isBefore(DateTime.now());
  bool get isTaken => (log?.status ?? MedicationStatus.pending) == MedicationStatus.taken;
  bool get isSkipped => (log?.status ?? MedicationStatus.pending) == MedicationStatus.skipped;
  bool get isPending => (log?.status ?? MedicationStatus.pending) == MedicationStatus.pending;

  MedicationStatus get status =>
      log?.status ?? MedicationStatus.pending;
}

/// Builds today's ordered list of dose slots from meds + logs.
List<MedSlot> buildTodayPlan(
  List<Medication> meds,
  List<MedicationLog> logs,
  DateTime now,
) {
  final slots = <MedSlot>[];
  for (final med in meds.where((m) => m.isActive)) {
    for (final timeText in med.scheduleTimes) {
      final time = parseScheduleTime(timeText);
      if (time == null) continue;
      final scheduled = DateTime(
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      final log = _matchingLog(logs, med.id, scheduled);
      slots.add(MedSlot(medication: med, scheduledTime: scheduled, log: log));
    }
  }
  slots.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
  return slots;
}

/// Human "08:00 AM" / "08:30 PM" style for a time.
String prettyTime(DateTime t) {
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final hour = hour12.toString().padLeft(2, '0');
  final minute = t.minute.toString().padLeft(2, '0');
  final amPm = t.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $amPm';
}

/// Parses "HH:mm" (24h) or "h:mm AM/PM" (12h). Null if unparseable.
TimeOfDayParts? parseScheduleTime(String text) {
  final trimmed = text.trim().toLowerCase();
  final h24 = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(trimmed);
  if (h24 != null) {
    final hour = int.tryParse(h24.group(1)!);
    final minute = int.tryParse(h24.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return TimeOfDayParts(hour: hour, minute: minute);
  }

  final h12 =
      RegExp(r'^(\d{1,2}):(\d{2})\s*([ap])m?$').firstMatch(trimmed);
  if (h12 != null) {
    var hour = int.tryParse(h12.group(1)!) ?? 0;
    final minute = int.tryParse(h12.group(2)!) ?? 0;
    final isPm = h12.group(3) == 'p';
    if (hour == 12) hour = 0;
    if (isPm) hour += 12;
    if (minute > 59) return null;
    return TimeOfDayParts(hour: hour, minute: minute);
  }
  return null;
}

class TimeOfDayParts {
  const TimeOfDayParts({required this.hour, required this.minute});

  final int hour;
  final int minute;
}

MedicationLog? _matchingLog(List<MedicationLog> logs, String medId, DateTime t) {
  for (final log in logs) {
    if (log.medicationId != medId) continue;
    final lt = log.scheduledTime;
    if (lt.year == t.year &&
        lt.month == t.month &&
        lt.day == t.day &&
        lt.hour == t.hour &&
        lt.minute == t.minute) {
      return log;
    }
  }
  return null;
}