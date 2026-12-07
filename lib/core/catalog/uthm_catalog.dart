import 'package:flutter/widgets.dart';

import '../l10n/bilingual.dart';

class UthmVenue {
  const UthmVenue({
    required this.id,
    required this.nameEn,
    required this.nameMs,
    required this.campusEn,
    required this.campusMs,
    required this.latitude,
    required this.longitude,
    required this.isOutdoor,
  });

  final String id;
  final String nameEn;
  final String nameMs;
  final String campusEn;
  final String campusMs;
  final double latitude;
  final double longitude;
  final bool isOutdoor;

  String label(BuildContext context) =>
      isMalayLocale(context) ? nameMs : nameEn;

  String campusLabel(BuildContext context) =>
      isMalayLocale(context) ? campusMs : campusEn;
}

class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.nameEn,
    required this.nameMs,
  });

  final String id;
  final String nameEn;
  final String nameMs;

  String label(BuildContext context) =>
      isMalayLocale(context) ? nameMs : nameEn;
}

/// Shared UTHM campus venues, job categories, and skill catalogs.
/// Keep IDs synchronized with `firestore.rules`.
abstract final class UthmCatalog {
  static const UthmVenue defaultCampusFallback = UthmVenue(
    id: 'perpustakaan_ta',
    nameEn: 'Perpustakaan Tunku Tun Aminah (PTTA)',
    nameMs: 'Perpustakaan Tunku Tun Aminah (PTTA)',
    campusEn: 'UTHM Parit Raja Main Campus',
    campusMs: 'Kampus Induk UTHM Parit Raja',
    latitude: 1.8586,
    longitude: 103.0847,
    isOutdoor: false,
  );

  static const List<UthmVenue> venues = [
    defaultCampusFallback,
    UthmVenue(
      id: 'dsi',
      nameEn: 'Dewan Sultan Ibrahim (DSI)',
      nameMs: 'Dewan Sultan Ibrahim (DSI)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8543,
      longitude: 103.0837,
      isOutdoor: false,
    ),
    UthmVenue(
      id: 'dtmi',
      nameEn: 'Dewan Tunku Mahkota Ismail (DTMI)',
      nameMs: 'Dewan Tunku Mahkota Ismail (DTMI)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8560,
      longitude: 103.0825,
      isOutdoor: false,
    ),
    UthmVenue(
      id: 'fsktm',
      nameEn: 'Faculty of Computer Science & IT (FSKTM)',
      nameMs: 'Fakulti Sains Komputer & Teknologi Maklumat (FSKTM)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8595,
      longitude: 103.0872,
      isOutdoor: false,
    ),
    UthmVenue(
      id: 'fkaab',
      nameEn: 'Faculty of Civil Engineering & Built Env. (FKAAB)',
      nameMs: 'Fakulti Kejuruteraan Awam & Alam Bina (FKAAB)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8578,
      longitude: 103.0861,
      isOutdoor: false,
    ),
    UthmVenue(
      id: 'stadium_uthm',
      nameEn: 'UTHM Stadium & Sports Field (Outdoor)',
      nameMs: 'Stadium & Padang Sukan UTHM (Luar)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8524,
      longitude: 103.0879,
      isOutdoor: true,
    ),
    UthmVenue(
      id: 'dataran_kawad',
      nameEn: 'UTHM Parade Square & Expo Grounds (Outdoor)',
      nameMs: 'Dataran Kawad & Tapak Ekspo UTHM (Luar)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8535,
      longitude: 103.0854,
      isOutdoor: true,
    ),
    UthmVenue(
      id: 'arkid_g3',
      nameEn: 'G3 Complex & Student Arcade Plaza (Outdoor)',
      nameMs: 'Kompleks G3 & Plaza Arked Pelajar (Luar)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8569,
      longitude: 103.0858,
      isOutdoor: true,
    ),
    UthmVenue(
      id: 'pusat_kesihatan',
      nameEn: 'University Health Centre (PKU)',
      nameMs: 'Pusat Kesihatan Universiti (PKU)',
      campusEn: 'UTHM Parit Raja Main Campus',
      campusMs: 'Kampus Induk UTHM Parit Raja',
      latitude: 1.8551,
      longitude: 103.0818,
      isOutdoor: false,
    ),
    UthmVenue(
      id: 'pagoh_campus',
      nameEn: 'UTHM Pagoh Branch Campus Plaza (Outdoor)',
      nameMs: 'Plaza Kampus Cawangan UTHM Pagoh (Luar)',
      campusEn: 'Pagoh Higher Education Hub',
      campusMs: 'Hab Pendidikan Tinggi Pagoh',
      latitude: 2.1481,
      longitude: 102.7336,
      isOutdoor: true,
    ),
  ];

  static const List<CatalogItem> categories = [
    CatalogItem(
      id: 'campus_event',
      nameEn: 'Campus Events & Ushering',
      nameMs: 'Acara Kampus & Petugas',
    ),
    CatalogItem(
      id: 'academic_support',
      nameEn: 'Academic & Tutoring',
      nameMs: 'Akademik & Bimbingan',
    ),
    CatalogItem(
      id: 'admin_office',
      nameEn: 'Admin & Counter Desk',
      nameMs: 'Pentadbiran & Kaunter',
    ),
    CatalogItem(
      id: 'fnb_hospitality',
      nameEn: 'F&B & Booth Crew',
      nameMs: 'Makanan & Kru Gerai',
    ),
    CatalogItem(
      id: 'media_creative',
      nameEn: 'Media, Photo & AV',
      nameMs: 'Media, Foto & AV',
    ),
    CatalogItem(
      id: 'logistics_setup',
      nameEn: 'Logistics & Setup',
      nameMs: 'Logistik & Persiapan',
    ),
    CatalogItem(
      id: 'it_technical',
      nameEn: 'IT & Digital Support',
      nameMs: 'Sokongan IT & Digital',
    ),
    CatalogItem(
      id: 'community_outreach',
      nameEn: 'Sports & Community',
      nameMs: 'Sukan & Komuniti',
    ),
  ];

  static const List<CatalogItem> skills = [
    CatalogItem(
      id: 'communication',
      nameEn: 'Public Speaking & Communication',
      nameMs: 'Komunikasi & Pengacaraan',
    ),
    CatalogItem(
      id: 'customer_service',
      nameEn: 'Counter & Guest Service',
      nameMs: 'Khidmat Pelanggan & Kaunter',
    ),
    CatalogItem(
      id: 'registration',
      nameEn: 'Registration & Check-In',
      nameMs: 'Pendaftaran & Semakan Kehadiran',
    ),
    CatalogItem(
      id: 'event_crew',
      nameEn: 'Event Crowd Control',
      nameMs: 'Kawalan Majlis & Acara',
    ),
    CatalogItem(
      id: 'photography',
      nameEn: 'Photography & Videography',
      nameMs: 'Fotografi & Videografi',
    ),
    CatalogItem(
      id: 'multimedia_av',
      nameEn: 'PA System & AV Technical',
      nameMs: 'Sistem PA & Teknikal AV',
    ),
    CatalogItem(
      id: 'data_entry',
      nameEn: 'Data Entry & Office Docs',
      nameMs: 'Kemasukan Data & Dokumen',
    ),
    CatalogItem(
      id: 'tutoring',
      nameEn: 'Peer Tutoring & Mentoring',
      nameMs: 'Bimbingan Rakan Sebaya',
    ),
    CatalogItem(
      id: 'food_handling',
      nameEn: 'F&B & Booth Handling',
      nameMs: 'Pengendalian Makanan & Gerai',
    ),
    CatalogItem(
      id: 'logistics',
      nameEn: 'Stage & Equipment Logistics',
      nameMs: 'Logistik Pentas & Peralatan',
    ),
    CatalogItem(
      id: 'social_media',
      nameEn: 'Social Media & Poster Design',
      nameMs: 'Media Sosial & Rekaan',
    ),
    CatalogItem(
      id: 'first_aid',
      nameEn: 'First Aid & Safety Marshal',
      nameMs: 'Pertolongan Cemas & Keselamatan',
    ),
  ];

  static Set<String> get allowedVenueIds =>
      {for (final v in venues) v.id};

  static Set<String> get allowedCategoryIds =>
      {for (final c in categories) c.id};

  static Set<String> get allowedSkillIds =>
      {for (final s in skills) s.id};

  static UthmVenue? venueById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final venue in venues) {
      if (venue.id == id) return venue;
    }
    return null;
  }

  /// Resolves a [UthmVenue] by `venueId` or falls back to matching free-text `venueName`
  /// and finally [defaultCampusFallback] so every job renders an accurate UTHM pin.
  static UthmVenue resolveVenue({String? venueId, String? venueName}) {
    final direct = venueById(venueId);
    if (direct != null) return direct;
    final lower = (venueName ?? '').toLowerCase();
    for (final venue in venues) {
      if (lower.contains(venue.id.replaceAll('_', ' ')) ||
          lower.contains(venue.nameEn.toLowerCase()) ||
          lower.contains(venue.nameMs.toLowerCase())) {
        return venue;
      }
    }
    if (lower.contains('stadium') || lower.contains('padang')) {
      return venueById('stadium_uthm')!;
    }
    if (lower.contains('pagoh')) {
      return venueById('pagoh_campus')!;
    }
    if (lower.contains('fsktm')) {
      return venueById('fsktm')!;
    }
    return defaultCampusFallback;
  }

  static CatalogItem? categoryById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  static CatalogItem? skillById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final skill in skills) {
      if (skill.id == id) return skill;
    }
    return null;
  }
}
