import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/app_theme.dart';
import '../../../core/catalog/uthm_catalog.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/services/open_meteo_service.dart';
import '../domain/job_listing.dart';

class JobExternalServicesCard extends StatefulWidget {
  const JobExternalServicesCard({
    super.key,
    required this.job,
    this.weatherService,
    this.enableTileNetwork = true,
  });

  final JobListing job;
  final OpenMeteoService? weatherService;
  final bool enableTileNetwork;

  @override
  State<JobExternalServicesCard> createState() =>
      _JobExternalServicesCardState();
}

class _JobExternalServicesCardState extends State<JobExternalServicesCard> {
  late final OpenMeteoService _weatherService =
      widget.weatherService ?? OpenMeteoService();
  Future<WeatherForecastResult>? _forecastFuture;
  bool _tileLoadError = false;

  UthmVenue get _venue => UthmCatalog.resolveVenue(
    venueId: widget.job.venueId,
    venueName: widget.job.venue,
  );

  @override
  void initState() {
    super.initState();
    _refreshWeather();
  }

  @override
  void didUpdateWidget(covariant JobExternalServicesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.job.venueId != widget.job.venueId ||
        oldWidget.job.startsAt != widget.job.startsAt) {
      _refreshWeather();
    }
  }

  void _refreshWeather() {
    final venue = _venue;
    if (venue.isOutdoor) {
      _forecastFuture = _weatherService.fetchShiftForecast(
        latitude: venue.latitude,
        longitude: venue.longitude,
        startsAt: widget.job.startsAt,
        endsAt: widget.job.endsAt,
      );
    } else {
      _forecastFuture = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final venue = _venue;
    final center = LatLng(venue.latitude, venue.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(
            context,
            en: 'Campus Location & Shift Weather',
            ms: 'Peta Lokasi Kampus & Cuaca Syif',
          ),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.small),
        Card(
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 200,
                child: Stack(
                  children: [
                    if (widget.enableTileNetwork)
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 16.0,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.pinchZoom |
                                InteractiveFlag.drag |
                                InteractiveFlag.doubleTapZoom,
                          ),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.siswaworks.app',
                            errorTileCallback: (tile, error, stackTrace) {
                              if (mounted && !_tileLoadError) {
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted) {
                                    setState(() => _tileLoadError = true);
                                  }
                                });
                              }
                            },
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: center,
                                width: 52,
                                height: 52,
                                child: Icon(
                                  Icons.location_on,
                                  size: 42,
                                  color: scheme.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    else
                      ColoredBox(
                        color: scheme.surfaceContainerHighest,
                        child: Center(
                          child: Icon(
                            Icons.map_outlined,
                            size: 44,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    if (_tileLoadError)
                      Positioned(
                        top: 8,
                        left: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tr(
                              context,
                              en: 'Map tiles offline — showing UTHM GPS pin (${venue.latitude.toStringAsFixed(4)}, ${venue.longitude.toStringAsFixed(4)})',
                              ms: 'Jubin peta luar talian — koordinat GPS UTHM (${venue.latitude.toStringAsFixed(4)}, ${venue.longitude.toStringAsFixed(4)})',
                            ),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                color: scheme.surfaceContainerLow,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.small,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      venue.label(context),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${venue.campusLabel(context)} · ${venue.latitude.toStringAsFixed(4)}°N, ${venue.longitude.toStringAsFixed(4)}°E',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '© OpenStreetMap contributors',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        if (!venue.isOutdoor)
          Card(
            elevation: 0,
            color: scheme.surfaceContainerLow,
            child: ListTile(
              leading: Icon(Icons.roofing_outlined, color: scheme.primary),
              title: Text(
                tr(
                  context,
                  en: 'Indoor Campus Venue',
                  ms: 'Lokasi Kampus Bertutup (Dalam Bangunan)',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                tr(
                  context,
                  en: 'Weather-sheltered UTHM facility; outdoor rain forecast is not required.',
                  ms: 'Kemudahan UTHM terlindung cuaca; ramalan hujan luar tidak diperlukan.',
                ),
              ),
            ),
          )
        else
          FutureBuilder<WeatherForecastResult>(
            future: _forecastFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  child: ListTile(
                    leading: const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    title: Text(
                      tr(
                        context,
                        en: 'Checking Open-Meteo outdoor forecast…',
                        ms: 'Menyemak ramalan cuaca luar Open-Meteo…',
                      ),
                    ),
                  ),
                );
              }

              final result =
                  snapshot.data ?? const WeatherForecastResult.unavailable();
              return switch (result.status) {
                WeatherForecastStatus.outOfRange => Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  child: ListTile(
                    leading: Icon(
                      Icons.calendar_today_outlined,
                      color: scheme.primary,
                    ),
                    title: Text(
                      tr(
                        context,
                        en: 'Forecast not yet available',
                        ms: 'Ramalan cuaca belum tersedia',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      tr(
                        context,
                        en: 'Outdoor shift is outside Open-Meteo’s 16-day hourly forecast window. Check again closer to the shift date.',
                        ms: 'Syif luar berada di luar julat ramalan 16 hari Open-Meteo. Semak semula apabila menghampiri tarikh syif.',
                      ),
                    ),
                  ),
                ),
                WeatherForecastStatus.unavailable => Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  child: ListTile(
                    leading: Icon(
                      Icons.cloud_off_outlined,
                      color: scheme.outline,
                    ),
                    title: Text(
                      tr(
                        context,
                        en: 'Weather service temporarily offline',
                        ms: 'Perkhidmatan cuaca luar talian buat sementara',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: TextButton(
                      onPressed: () => setState(_refreshWeather),
                      child: Text(tr(context, en: 'Retry', ms: 'Cuba lagi')),
                    ),
                  ),
                ),
                WeatherForecastStatus.available => Card(
                  elevation: 0,
                  color: result.hasRainWarning
                      ? Colors.amber.shade100
                      : scheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              result.hasRainWarning
                                  ? Icons.umbrella_outlined
                                  : Icons.wb_sunny_outlined,
                              color: result.hasRainWarning
                                  ? Colors.brown.shade900
                                  : scheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: AppSpacing.small),
                            Expanded(
                              child: Text(
                                '${tr(context, en: 'Outdoor Shift Forecast', ms: 'Ramalan Syif Luar')}: ${result.conditionLabel(context)}',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: result.hasRainWarning
                                          ? Colors.brown.shade900
                                          : scheme.onPrimaryContainer,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${result.temperatureCelsius!.toStringAsFixed(1)}°C · '
                          '${tr(context, en: 'Rain probability', ms: 'Kebarangkalian hujan')}: ${result.precipitationProbability}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: result.hasRainWarning
                                ? Colors.brown.shade900
                                : scheme.onPrimaryContainer,
                          ),
                        ),
                        if (result.hasRainWarning) ...[
                          const SizedBox(height: 4),
                          Text(
                            tr(
                              context,
                              en: 'Advisory: Prepare umbrella, raincoat, or tent cover for outdoor duty.',
                              ms: 'Nasihat: Sediakan payung, baju hujan, atau khemah untuk tugasan luar.',
                            ),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.brown.shade900),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          'Weather data by Open-Meteo.com',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: result.hasRainWarning
                                    ? Colors.brown.shade800
                                    : scheme.onPrimaryContainer,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              };
            },
          ),
      ],
    );
  }
}
