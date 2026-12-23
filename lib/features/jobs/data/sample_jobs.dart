import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';

/// Every sample description starts with this, so nobody mistakes a sample for
/// a real offer.
const sampleJobMarker = '[Contoh/Demo]';

class SampleJob {
  const SampleJob({
    required this.title,
    required this.description,
    required this.venueId,
    required this.categoryId,
    required this.skillIds,
    required this.payRm,
    required this.payBasis,
    required this.places,
    required this.startsAt,
    required this.endsAt,
    required this.deadlineAt,
  });

  final String title;
  final String description;
  final String venueId;
  final String categoryId;
  final List<String> skillIds;
  final int payRm;
  final String payBasis;
  final int places;
  final DateTime startsAt;
  final DateTime endsAt;
  final DateTime deadlineAt;

  /// The fields the Firestore rules require for a new draft.
  Map<String, dynamic> toDraft({
    required String ownerUid,
    required String organizerName,
  }) => {
    'ownerOrgUid': ownerUid,
    'status': 'draft',
    'title': title,
    'description': '$sampleJobMarker $description',
    'venue': UthmCatalog.venueById(venueId)!.nameMs,
    'venueId': venueId,
    'categoryId': categoryId,
    'requiredSkillIds': skillIds,
    if (organizerName.isNotEmpty) 'organizerName': organizerName,
    'payAmountSen': payRm * 100,
    'currency': 'MYR',
    'payBasis': payBasis,
    'requiredCount': places,
    'acceptedCount': 0,
    'applicantCount': 0,
    'startsAt': Timestamp.fromDate(startsAt),
    'endsAt': Timestamp.fromDate(endsAt),
    'deadlineAt': Timestamp.fromDate(deadlineAt),
    'revision': 1,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

/// Invented jobs at real UTHM venues, for demos. Times are in MYT.
final List<SampleJob> sampleJobs = [
  SampleJob(
    title: 'Pereka Grafik Media Sosial',
    description:
        'Reka poster dan kandungan media sosial untuk program fakulti. '
        'Sediakan sekurang-kurangnya dua rekaan seminggu dan buat pembetulan '
        'mengikut maklum balas. Mahir Canva, Photoshop atau Illustrator. '
        'Sertakan contoh hasil kerja semasa temu bual.',
    venueId: 'fsktm',
    categoryId: 'media_creative',
    skillIds: const ['social_media'],
    payRm: 10,
    payBasis: 'hour',
    places: 2,
    startsAt: fromMytComponents(2026, 12, 28, 14),
    endsAt: fromMytComponents(2027, 2, 28, 17),
    deadlineAt: fromMytComponents(2026, 12, 27, 23, 59),
  ),
  SampleJob(
    title: 'Pembantu Kaunter Perpustakaan',
    description:
        'Bantu urusan pinjaman dan pemulangan buku, susun semula buku di rak '
        'dan jawab pertanyaan pengunjung pada waktu petang dan malam. Perlu '
        'menepati masa dan mesra pengguna.',
    venueId: 'perpustakaan_ta',
    categoryId: 'admin_office',
    skillIds: const ['customer_service', 'data_entry'],
    payRm: 8,
    payBasis: 'hour',
    places: 4,
    startsAt: fromMytComponents(2027, 1, 4, 17),
    endsAt: fromMytComponents(2027, 2, 26, 21),
    deadlineAt: fromMytComponents(2027, 1, 2, 23, 59),
  ),
  SampleJob(
    title: 'Tutor Pengaturcaraan',
    description:
        'Bimbing pelajar tahun satu dalam asas pengaturcaraan: pemboleh ubah, '
        'gelung, fungsi dan tatasusunan. Bantu latihan makmal tanpa menyiapkan '
        'tugasan bagi pihak pelajar. Lulus subjek pengaturcaraan dengan baik.',
    venueId: 'fsktm',
    categoryId: 'academic_support',
    skillIds: const ['tutoring', 'communication'],
    payRm: 15,
    payBasis: 'hour',
    places: 3,
    startsAt: fromMytComponents(2027, 1, 5, 20),
    endsAt: fromMytComponents(2027, 2, 12, 22),
    deadlineAt: fromMytComponents(2027, 1, 3, 23, 59),
  ),
  SampleJob(
    title: 'Petugas Pendaftaran Majlis',
    description:
        'Urus kaunter pendaftaran, semak kehadiran tetamu, edarkan cenderahati '
        'dan tunjukkan tempat duduk. Pakaian formal hitam putih. Sarapan dan '
        'makan tengah hari disediakan.',
    venueId: 'dsi',
    categoryId: 'campus_event',
    skillIds: const ['registration', 'customer_service'],
    payRm: 60,
    payBasis: 'shift',
    places: 12,
    startsAt: fromMytComponents(2027, 1, 9, 7, 30),
    endsAt: fromMytComponents(2027, 1, 9, 13),
    deadlineAt: fromMytComponents(2027, 1, 6, 23, 59),
  ),
  SampleJob(
    title: 'Jurugambar Acara',
    description:
        'Ambil gambar sepanjang majlis, termasuk gambar kumpulan dan penyampaian '
        'hadiah. Serahkan sekurang-kurangnya 80 gambar yang telah disunting '
        'dalam masa tiga hari. Bawa kamera sendiri.',
    venueId: 'dtmi',
    categoryId: 'media_creative',
    skillIds: const ['photography'],
    payRm: 120,
    payBasis: 'shift',
    places: 2,
    startsAt: fromMytComponents(2027, 1, 16, 8),
    endsAt: fromMytComponents(2027, 1, 16, 14),
    deadlineAt: fromMytComponents(2027, 1, 13, 23, 59),
  ),
  SampleJob(
    title: 'Kru Gerai Makanan',
    description:
        'Sediakan pesanan, urus bayaran dan jaga kebersihan gerai sepanjang '
        'karnival. Pakai kasut bertutup dan ikat rambut. Makanan disediakan.',
    venueId: 'arkid_g3',
    categoryId: 'fnb_hospitality',
    skillIds: const ['food_handling', 'customer_service'],
    payRm: 70,
    payBasis: 'shift',
    places: 8,
    startsAt: fromMytComponents(2027, 1, 23, 10),
    endsAt: fromMytComponents(2027, 1, 23, 18),
    deadlineAt: fromMytComponents(2027, 1, 20, 23, 59),
  ),
  SampleJob(
    title: 'Marshal Larian Kampus',
    description:
        'Jaga laluan larian, beri arah kepada peserta, agihkan air minuman dan '
        'laporkan kecemasan kepada pasukan perubatan. Baju marshal dan sarapan '
        'disediakan.',
    venueId: 'stadium_uthm',
    categoryId: 'community_outreach',
    skillIds: const ['event_crew'],
    payRm: 50,
    payBasis: 'shift',
    places: 15,
    startsAt: fromMytComponents(2027, 1, 30, 6),
    endsAt: fromMytComponents(2027, 1, 30, 11),
    deadlineAt: fromMytComponents(2027, 1, 27, 23, 59),
  ),
  SampleJob(
    title: 'Kru Persiapan Pentas & PA',
    description:
        'Pasang pentas, susun kerusi, uji sistem bunyi dan bantu kerja mengemas '
        'selepas acara. Kerja melibatkan angkat barang berat. Pakai kasut '
        'bertutup. Makan tengah hari disediakan.',
    venueId: 'dataran_kawad',
    categoryId: 'logistics_setup',
    skillIds: const ['logistics', 'multimedia_av'],
    payRm: 80,
    payBasis: 'shift',
    places: 6,
    startsAt: fromMytComponents(2027, 2, 6, 8),
    endsAt: fromMytComponents(2027, 2, 6, 17),
    deadlineAt: fromMytComponents(2027, 2, 3, 23, 59),
  ),
];

/// Saves every sample as a draft owned by [uid], all or nothing.
Future<void> createSampleDrafts(FirebaseFirestore db, String uid) async {
  final request = await db.collection('organization_requests').doc(uid).get();
  final organizerName = (request.data()?['officialName'] as String? ?? '')
      .trim();
  final batch = db.batch();
  for (final job in sampleJobs) {
    batch.set(
      db.collection('jobs').doc(),
      job.toDraft(ownerUid: uid, organizerName: organizerName),
    );
  }
  await batch.commit();
}
