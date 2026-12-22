import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

/// Returns [ms] when the active locale is Bahasa Melayu (`ms`), otherwise [en].
String tr(BuildContext context, {required String en, required String ms}) =>
    Localizations.localeOf(context).languageCode == 'ms' ? ms : en;

bool isMalayLocale(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ms';

/// Converts any [DateTime] to Malaysian Standard Time (UTC+8) represented in UTC fields.
DateTime toMyt(DateTime value) => value.toUtc().add(const Duration(hours: 8));

/// Converts MYT calendar components (`year`, `month`, `day`, `hour`, `minute`) into a UTC [DateTime].
DateTime fromMytComponents(
  int year,
  int month,
  int day, [
  int hour = 0,
  int minute = 0,
]) => DateTime.utc(
  year,
  month,
  day,
  hour,
  minute,
).subtract(const Duration(hours: 8));

/// Formats a Firestore [Timestamp] or [DateTime] as `YYYY-MM-DD HH:mm` in MYT.
String formatMytDateTime(Object? value) {
  final dt = switch (value) {
    Timestamp ts => ts.toDate(),
    DateTime d => d,
    _ => null,
  };
  if (dt == null) return '—';
  final myt = toMyt(dt);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${myt.year}-${two(myt.month)}-${two(myt.day)} ${two(myt.hour)}:${two(myt.minute)}';
}

/// Formats a [DateTime] or [Timestamp] as `YYYY-MM-DD` in MYT.
String formatMytDate(Object? value) {
  final formatted = formatMytDateTime(value);
  return formatted == '—' ? formatted : formatted.substring(0, 10);
}

/// Formats minutes since midnight (`0..1440`) as `HH:mm`.
String formatMinutesOfDay(int minutes) {
  final clamped = minutes.clamp(0, 1440);
  final h = (clamped ~/ 60).toString().padLeft(2, '0');
  final m = (clamped % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Returns the current `YYYY-MM` usage key in MYT (UTC+8).
String currentMytMonthKey([DateTime? now]) {
  final myt = toMyt(now ?? DateTime.now());
  return '${myt.year}-${myt.month.toString().padLeft(2, '0')}';
}

/// Localized day-of-week label (`1 = Monday ... 7 = Sunday`).
String weekdayLabel(BuildContext context, int dayOfWeek, {bool short = false}) {
  final ms = isMalayLocale(context);
  return switch (dayOfWeek) {
    DateTime.monday => short ? (ms ? 'Isn' : 'Mon') : (ms ? 'Isnin' : 'Monday'),
    DateTime.tuesday =>
      short ? (ms ? 'Sel' : 'Tue') : (ms ? 'Selasa' : 'Tuesday'),
    DateTime.wednesday =>
      short ? (ms ? 'Rab' : 'Wed') : (ms ? 'Rabu' : 'Wednesday'),
    DateTime.thursday =>
      short ? (ms ? 'Kha' : 'Thu') : (ms ? 'Khamis' : 'Thursday'),
    DateTime.friday =>
      short ? (ms ? 'Jum' : 'Fri') : (ms ? 'Jumaat' : 'Friday'),
    DateTime.saturday =>
      short ? (ms ? 'Sab' : 'Sat') : (ms ? 'Sabtu' : 'Saturday'),
    DateTime.sunday => short ? (ms ? 'Aha' : 'Sun') : (ms ? 'Ahad' : 'Sunday'),
    _ => '—',
  };
}

const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsMs = [
  'Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Ogo', 'Sep', 'Okt', 'Nov', 'Dis',
];

/// Human-friendly MYT date, e.g. `Sat, 12 Dec 2026`.
String friendlyMytDate(BuildContext context, DateTime? value) {
  if (value == null) return '—';
  final myt = toMyt(value);
  final months = isMalayLocale(context) ? _monthsMs : _monthsEn;
  return '${weekdayLabel(context, myt.weekday, short: true)}, '
      '${myt.day} ${months[myt.month - 1]} ${myt.year}';
}

/// Human-friendly MYT date and time, e.g. `Sat, 12 Dec 2026 · 09:00`.
String friendlyMytDateTime(BuildContext context, DateTime? value) =>
    value == null
    ? '—'
    : '${friendlyMytDate(context, value)} · '
          '${formatMytDateTime(value).split(' ').last}';

/// Work period in MYT. A job longer than a day shows its date range followed by
/// its daily hours, e.g. `Mon, 28 Dec 2026 – Sun, 28 Feb 2027 · 09:00–17:00`.
String friendlyMytShift(BuildContext context, DateTime? start, DateTime? end) {
  final from = friendlyMytDateTime(context, start);
  if (start == null || end == null) return from;
  final endTime = formatMytDateTime(end).split(' ').last;
  if (formatMytDate(start) == formatMytDate(end)) return '$from–$endTime';
  if (end.difference(start) <= const Duration(days: 1)) {
    return '$from – ${friendlyMytDateTime(context, end)}';
  }
  final startTime = formatMytDateTime(start).split(' ').last;
  return '${friendlyMytDate(context, start)} – '
      '${friendlyMytDate(context, end)} · $startTime–$endTime';
}
