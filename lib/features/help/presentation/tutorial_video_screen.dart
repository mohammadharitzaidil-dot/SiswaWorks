import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../app/app_theme.dart';
import '../../../core/l10n/bilingual.dart';

/// Media Element 2: Locally bundled `.mp4` Help & Tutorial Video screen
/// with interactive Play, Pause, Replay, Chapter Jump, and Playback Speed controls.
class TutorialVideoScreen extends StatefulWidget {
  const TutorialVideoScreen({
    super.key,
    this.assetPath = 'assets/videos/siswaworks_tutorial.mp4',
  });

  final String assetPath;

  @override
  State<TutorialVideoScreen> createState() => _TutorialVideoScreenState();
}

class _TutorialVideoScreenState extends State<TutorialVideoScreen> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _loadError;
  double _playbackSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final controller = VideoPlayerController.asset(widget.assetPath);
    _controller = controller;
    try {
      await controller.initialize();
      controller.addListener(_onTick);
      await controller.play();
      if (mounted) {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = tr(
            context,
            en: 'Video codec unavailable on this host platform. Use an Android device or emulator to play the bundled MP4 tutorial, or browse the interactive chapter guide below.',
            ms: ' main balik video tidak disokong pada platform hos ini. Gunakan peranti atau emulator Android untuk memainkan video MP4 terbina dalam, atau baca panduan bab di bawah.',
          );
        });
      }
    }
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      if (c.value.position >= c.value.duration) {
        await c.seekTo(Duration.zero);
      }
      await c.play();
    }
  }

  Future<void> _replayFromStart() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    await c.seekTo(Duration.zero);
    await c.play();
  }

  Future<void> _jumpToSeconds(int seconds) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    await c.seekTo(Duration(seconds: seconds));
    await c.play();
  }

  Future<void> _cycleSpeed() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final next = _playbackSpeed == 1.0 ? 1.5 : 1.0;
    await c.setPlaybackSpeed(next);
    if (mounted) setState(() => _playbackSpeed = next);
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = _controller;
    final initialized = c != null && c.value.isInitialized;

    final chapters = [
      (
        0,
        tr(
          context,
          en: '1. Timetable & Skills Setup',
          ms: '1. Tetapan Jadual & Kemahiran',
        ),
        tr(
          context,
          en: 'Add weekly UTHM classes in MYT (or confirm 0 classes) and select your skills in Profile.',
          ms: 'Tambah jadual kuliah mingguan UTHM dalam MYT (atau sahkan 0 kuliah) serta pilih kemahiran dalam Profil.',
        ),
      ),
      (
        4,
        tr(
          context,
          en: '2. Recommended vs All Jobs Matching',
          ms: '2. Padanan Disyorkan vs Semua Kerja',
        ),
        tr(
          context,
          en: 'Recommended shows only clash-free, skill-matching shifts. All Jobs flags clashes and triggers a confirmation popup.',
          ms: 'Tab Disyorkan hanya memaparkan kerja bebas pertembungan & sepadan kemahiran. Semua Kerja memaparkan amaran pengesahan.',
        ),
      ),
      (
        8,
        tr(
          context,
          en: '3. OpenStreetMap Pins & Open-Meteo Weather',
          ms: '3. Pin Peta OpenStreetMap & Cuaca Open-Meteo',
        ),
        tr(
          context,
          en: 'Inspect exact UTHM campus buildings and live outdoor rain forecasts before applying.',
          ms: 'Semak lokasi tepat bangunan kampus UTHM dan ramalan hujan luar sebelum memohon.',
        ),
      ),
      (
        12,
        tr(
          context,
          en: '4. Organiser Review, Quota & Demo Premium',
          ms: '4. Semakan Penganjur, Kuota & Premium Demo',
        ),
        tr(
          context,
          en: 'Verified organisers manage 10/mo Free or 30/mo Demo Premium quotas and Accept/Reject applicants.',
          ms: 'Penganjur disahkan mengurus kuota 10/bln Percuma atau 30/bln Premium Demo serta Terima/Tolak calon.',
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            context,
            en: 'Help & Video Tutorial',
            ms: 'Bantuan & Video Tutorial',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.medium),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            elevation: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: initialized ? c.value.aspectRatio : 16 / 9,
                  child: _loading
                      ? const ColoredBox(
                          color: Colors.black87,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : initialized
                      ? Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            VideoPlayer(c),
                            VideoProgressIndicator(
                              c,
                              allowScrubbing: true,
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 8,
                              ),
                            ),
                          ],
                        )
                      : ColoredBox(
                          color: scheme.surfaceContainerHighest,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.large),
                            child: Center(
                              child: Text(
                                _loadError ?? '',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                    vertical: AppSpacing.small,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton.icon(
                            onPressed: initialized ? _togglePlayPause : null,
                            icon: Icon(
                              initialized && c.value.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                            ),
                            label: Text(
                              initialized && c.value.isPlaying
                                  ? tr(context, en: 'Pause', ms: 'Jeda')
                                  : tr(context, en: 'Play', ms: 'Main'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.small),
                          OutlinedButton.icon(
                            onPressed: initialized ? _replayFromStart : null,
                            icon: const Icon(Icons.replay),
                            label: Text(
                              tr(context, en: 'Replay', ms: 'Ulang'),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (initialized)
                            Text(
                              '${_fmtDuration(c.value.position)} / ${_fmtDuration(c.value.duration)}',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          const SizedBox(width: 8),
                          ActionChip(
                            label: Text('${_playbackSpeed}x'),
                            onPressed: initialized ? _cycleSpeed : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.large),
          Text(
            tr(
              context,
              en: 'Interactive Tutorial Chapters (Tap to Seek)',
              ms: 'Bab Tutorial Interaktif (Tekan untuk Lompat)',
            ),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.small),
          for (final chapter in chapters)
            Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.small),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    '0:${chapter.$1.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                title: Text(
                  chapter.$2,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(chapter.$3),
                trailing: Icon(
                  Icons.play_circle_outline,
                  color: initialized ? scheme.primary : scheme.outline,
                ),
                onTap: initialized ? () => _jumpToSeconds(chapter.$1) : null,
              ),
            ),
        ],
      ),
    );
  }
}
