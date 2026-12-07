import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

/// Returns [ms] when the active locale is Bahasa Melayu (`ms`), otherwise [en].
String tr(BuildContext context, {required String en, required String ms}) =>
    Localizations.localeOf(context).languageCode == 'ms' ? ms : en;

bool isMalayLocale(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ms';

/// Converts any [DateTime] to Malaysian Standard Time (UTC+8) represented in UTC fields.
DateTime toMyt(DateTime value) =>
    value.toUtc().add(const Duration(hours: 8));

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
    DateTime.monday =>
      short ? (ms ? 'Isn' : 'Mon') : (ms ? 'Isnin' : 'Monday'),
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
    DateTime.sunday =>
      short ? (ms ? 'Aha' : 'Sun') : (ms ? 'Ahad' : 'Sunday'),
    _ => '—',
  };
}
