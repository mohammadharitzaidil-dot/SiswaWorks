import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/l10n/bilingual.dart';

class ClassSession {
  const ClassSession({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.dayOfWeek,
    required this.startMinute,
    required this.endMinute,
    this.location = '',
  });

  final String id;
  final String courseCode;
  final String title;

  /// `1 = Monday ... 7 = Sunday` (matches `DateTime.weekday` in MYT).
  final int dayOfWeek;

  /// Minutes since `00:00` MYT (`0..1439`).
  final int startMinute;

  /// Minutes since `00:00` MYT (`1..1440`, `startMinute < endMinute`).
  final int endMinute;

  final String location;

  String get formattedTimeRange =>
      '${formatMinutesOfDay(startMinute)}–${formatMinutesOfDay(endMinute)}';

  factory ClassSession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ClassSession(
      id: doc.id,
      courseCode: (data['courseCode'] as String? ?? '').trim(),
      title: (data['title'] as String? ?? '').trim(),
      dayOfWeek: (data['dayOfWeek'] as num?)?.toInt() ?? 1,
      startMinute: (data['startMinute'] as num?)?.toInt() ?? 480,
      endMinute: (data['endMinute'] as num?)?.toInt() ?? 600,
      location: (data['location'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'courseCode': courseCode.trim(),
    'title': title.trim(),
    'dayOfWeek': dayOfWeek,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'location': location.trim(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class TimetableMeta {
  const TimetableMeta({
    required this.confirmed,
    this.updatedAt,
  });

  final bool confirmed;
  final DateTime? updatedAt;

  factory TimetableMeta.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>>? doc,
  ) {
    if (doc == null || !doc.exists) {
      return const TimetableMeta(confirmed: false);
    }
    final data = doc.data() ?? const <String, dynamic>{};
    return TimetableMeta(
      confirmed: data['confirmed'] == true,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
