// Firestore's reference types are annotated @sealed; implementing them here is
// limited to read-only widget tests.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

typedef Json = Map<String, dynamic>;

/// Minimal read-only Firestore for widget tests. Supports `collection`, `doc`,
/// equality `where` and `snapshots`; anything else throws.
class FakeFirestore implements FirebaseFirestore {
  FakeFirestore(this.data);

  /// Full document path -> fields.
  final Map<String, Json> data;

  /// When set, snapshots are held back until it completes.
  Completer<void>? gate;
  bool fail = false;
  int listenCount = 0;

  Stream<T> emit<T>(T Function() read) {
    late final StreamController<T> controller;
    controller = StreamController<T>.broadcast(
      onListen: () async {
        listenCount++;
        await gate?.future;
        if (controller.isClosed) return;
        fail
            ? controller.addError(StateError('offline'))
            : controller.add(read());
      },
    );
    return controller.stream;
  }

  @override
  CollectionReference<Json> collection(String path) =>
      _FakeCollection(this, path, const {});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCollection implements CollectionReference<Json> {
  _FakeCollection(this.db, this.path, this.filters);

  final FakeFirestore db;
  @override
  final String path;
  final Map<String, Object?> filters;

  @override
  DocumentReference<Json> doc([String? id]) =>
      _FakeDocument(db, '$path/${id ?? 'generated'}');

  _FakeQuerySnapshot _read() => _FakeQuerySnapshot([
    for (final entry in db.data.entries)
      if (entry.key.startsWith('$path/') &&
          !entry.key.substring(path.length + 1).contains('/') &&
          filters.entries.every((f) => entry.value[f.key] == f.value))
        _FakeSnapshot(entry.key, entry.value),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #where) {
      return _FakeCollection(db, path, {
        ...filters,
        invocation.positionalArguments.single as String:
            invocation.namedArguments[#isEqualTo],
      });
    }
    if (invocation.memberName == #snapshots) {
      return db.emit<QuerySnapshot<Json>>(_read);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeDocument implements DocumentReference<Json> {
  _FakeDocument(this.db, this.path);

  final FakeFirestore db;
  @override
  final String path;

  @override
  CollectionReference<Json> collection(String name) =>
      _FakeCollection(db, '$path/$name', const {});

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #snapshots) {
      return db.emit<DocumentSnapshot<Json>>(
        () => _FakeSnapshot(path, db.data[path]),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeSnapshot implements QueryDocumentSnapshot<Json> {
  _FakeSnapshot(this.path, this.fields);

  final String path;
  final Json? fields;

  @override
  String get id => path.split('/').last;
  @override
  bool get exists => fields != null;
  @override
  Json data() => fields ?? const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeQuerySnapshot implements QuerySnapshot<Json> {
  _FakeQuerySnapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<Json>> docs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// One student, one organiser and a handful of jobs starting next Monday (MYT).
FakeFirestore seededFirestore() {
  final now = DateTime.now().toUtc();
  final monday = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).add(Duration(days: 8 - now.weekday + 7));
  Timestamp at(int mytHour, [int day = 0]) =>
      Timestamp.fromDate(monday.add(Duration(days: day, hours: mytHour - 8)));
  final stamp = Timestamp.fromDate(now.subtract(const Duration(days: 1)));

  Json job(
    String title,
    String category,
    String venueId,
    String venue, {
    required int from,
    required int to,
    int day = 0,
    int pay = 1000,
    String basis = 'hour',
    String status = 'open',
    bool premium = false,
    List<String> skills = const [],
    int accepted = 1,
  }) => {
    'ownerOrgUid': 'org',
    'status': status,
    'title': title,
    'description':
        'Bantu urus tetamu, pendaftaran dan susun atur tempat sepanjang acara. '
        'Pakaian kemas diwajibkan. Makanan disediakan.',
    'venue': venue,
    'venueId': venueId,
    'categoryId': category,
    'payAmountSen': pay,
    'payBasis': basis,
    'currency': 'MYR',
    'requiredCount': 5,
    'acceptedCount': accepted,
    'applicantCount': 3,
    'revision': 2,
    'requiredSkillIds': skills,
    'organizerName': 'Majlis Perwakilan Pelajar UTHM',
    'isPremiumSnapshot': premium,
    'startsAt': at(from, day),
    'endsAt': at(to, day),
    'deadlineAt': Timestamp.fromDate(now.add(const Duration(hours: 20))),
    'publishedAt': stamp,
    'updatedAt': stamp,
  };

  Json application(String id, String student, String title, String status) => {
    'jobId': id,
    'studentId': student,
    'ownerOrgUid': 'org',
    'jobTitle': title,
    'displayName': 'Aiman Hakim',
    'skillIds': ['communication', 'registration'],
    'status': status,
    'submittedAt': stamp,
    if (status != 'pending') 'decidedAt': stamp,
  };

  return FakeFirestore({
    'users/student': {
      'displayName': 'Aiman Hakim',
      'accountType': 'individual',
      'skillIds': ['communication', 'registration'],
      'preferredCategoryIds': ['campus_event'],
    },
    'users/org': {'displayName': 'Siti', 'accountType': 'organization'},
    'timetables/student': {'confirmed': true, 'updatedAt': stamp},
    'timetables/student/class_sessions/a': {
      'courseCode': 'BIT34103',
      'title': 'Pembangunan Aplikasi Mudah Alih',
      'dayOfWeek': 1,
      'startMinute': 480,
      'endMinute': 600,
      'location': 'Makmal FSKTM',
    },
    'timetables/student/class_sessions/b': {
      'courseCode': 'BIT21503',
      'title': 'Struktur Data',
      'dayOfWeek': 3,
      'startMinute': 840,
      'endMinute': 960,
      'location': '',
    },
    'jobs/usher': job(
      'Petugas Majlis Konvokesyen',
      'campus_event',
      'dsi',
      'Dewan Sultan Ibrahim (DSI)',
      from: 14,
      to: 18,
      premium: true,
      skills: ['communication'],
    ),
    'jobs/desk': job(
      'Pembantu Kaunter Pendaftaran',
      'admin_office',
      'perpustakaan_ta',
      'Perpustakaan Tunku Tun Aminah (PTTA)',
      from: 10,
      to: 13,
      pay: 4500,
      basis: 'shift',
      skills: ['registration'],
      accepted: 4,
    ),
    'jobs/clash': job(
      'Kru Sistem PA Hari Sukan',
      'media_creative',
      'dtmi',
      'Dewan Tunku Mahkota Ismail (DTMI)',
      from: 9,
      to: 12,
      skills: ['multimedia_av'],
    ),
    'jobs/draft': job(
      'Draf Karnival',
      'fnb_hospitality',
      'dtmi',
      'DTMI',
      from: 9,
      to: 12,
      status: 'draft',
    ),
    'applications/usher_student': application(
      'usher',
      'student',
      'Petugas Majlis Konvokesyen',
      'pending',
    ),
    'applications/old_student': application(
      'old',
      'student',
      'Kru Persiapan Minggu Haluan Siswa',
      'accepted',
    ),
    'organization_requests/org': {
      'officialName': 'Majlis Perwakilan Pelajar UTHM',
      'organizationType': 'Badan Pelajar',
      'affiliation': 'Kampus Parit Raja',
      'representativeName': 'Siti Aminah',
      'representativePosition': 'Setiausaha',
      'status': 'approved',
    },
    'monthly_usage/org/months/${_monthKey(now)}': {'count': 4},
  });
}

String _monthKey(DateTime utc) {
  final myt = utc.add(const Duration(hours: 8));
  return '${myt.year}-${myt.month.toString().padLeft(2, '0')}';
}
