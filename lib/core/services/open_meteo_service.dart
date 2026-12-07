import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../l10n/bilingual.dart';

enum WeatherForecastStatus { available, outOfRange, unavailable }

class WeatherForecastResult {
  const WeatherForecastResult._({
    required this.status,
    this.temperatureCelsius,
    this.precipitationProbability,
    this.weatherCode,
  });

  const WeatherForecastResult.available({
    required double temperatureCelsius,
    required int precipitationProbability,
    required int weatherCode,
  }) : this._(
         status: WeatherForecastStatus.available,
         temperatureCelsius: temperatureCelsius,
         precipitationProbability: precipitationProbability,
         weatherCode: weatherCode,
       );

  const WeatherForecastResult.outOfRange()
    : this._(status: WeatherForecastStatus.outOfRange);

  const WeatherForecastResult.unavailable()
    : this._(status: WeatherForecastStatus.unavailable);

  final WeatherForecastStatus status;
  final double? temperatureCelsius;
  final int? precipitationProbability;
  final int? weatherCode;

  bool get hasRainWarning =>
      (precipitationProbability ?? 0) >= 50 || (weatherCode ?? 0) >= 51;

  String conditionLabel(BuildContext context) {
    final code = weatherCode ?? 0;
    if (code == 0) {
      return tr(context, en: 'Clear Sky', ms: 'Langit Cerah');
    }
    if (code <= 3) {
      return tr(context, en: 'Partly Cloudy', ms: 'Separa Berawan');
    }
    if (code <= 48) {
      return tr(context, en: 'Hazy / Foggy', ms: 'Berkabus');
    }
    if (code <= 67) {
      return tr(context, en: 'Rain Expected', ms: 'Dijangka Hujan');
    }
    if (code <= 82) {
      return tr(context, en: 'Rain Showers', ms: 'Hujan Lebat Sekejap');
    }
    return tr(context, en: 'Thunderstorm Risk', ms: 'Risiko Ribut Petir');
  }
}

class OpenMeteoService {
  OpenMeteoService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Fetches the hourly Open-Meteo forecast for an outdoor UTHM shift in MYT.
  /// Returns [WeatherForecastResult.outOfRange] if the shift is beyond ~15.5 days
  /// or already ended in the past.
  Future<WeatherForecastResult> fetchShiftForecast({
    required double latitude,
    required double longitude,
    required DateTime? startsAt,
    DateTime? endsAt,
    DateTime? nowOverride,
  }) async {
    if (startsAt == null) {
      return const WeatherForecastResult.outOfRange();
    }
    final now = nowOverride ?? DateTime.now();
    if (startsAt.isBefore(now.subtract(const Duration(hours: 6))) ||
        startsAt.difference(now) > const Duration(days: 15, hours: 12)) {
      return const WeatherForecastResult.outOfRange();
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toStringAsFixed(4),
      'longitude': longitude.toStringAsFixed(4),
      'hourly': 'temperature_2m,precipitation_probability,weather_code',
      'timezone': 'Asia/Kuala_Lumpur',
      'forecast_days': '16',
    });

    try {
      final response = await _client
          .get(
            uri,
            headers: const {'User-Agent': 'SiswaWorks-UTHM/1.0'},
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        return const WeatherForecastResult.unavailable();
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const WeatherForecastResult.unavailable();
      }
      final hourly = decoded['hourly'];
      if (hourly is! Map<String, dynamic>) {
        return const WeatherForecastResult.unavailable();
      }

      final times = (hourly['time'] as List?)?.whereType<String>().toList();
      final temps = (hourly['temperature_2m'] as List?)?.toList();
      final probs = (hourly['precipitation_probability'] as List?)?.toList();
      final codes = (hourly['weather_code'] as List?)?.toList();

      if (times == null ||
          temps == null ||
          probs == null ||
          codes == null ||
          times.isEmpty) {
        return const WeatherForecastResult.unavailable();
      }

      final startMyt = toMyt(startsAt);
      final endMyt = toMyt(endsAt ?? startsAt.add(const Duration(hours: 2)));
      String hourPrefix(DateTime myt) =>
          '${myt.year}-${myt.month.toString().padLeft(2, '0')}-${myt.day.toString().padLeft(2, '0')}T${myt.hour.toString().padLeft(2, '0')}:00';

      final targetPrefix = hourPrefix(startMyt);
      var startIdx = times.indexOf(targetPrefix);
      if (startIdx < 0) {
        return const WeatherForecastResult.outOfRange();
      }

      final durationHours =
          (endMyt.difference(startMyt).inHours).clamp(1, 12);
      final endIdx = (startIdx + durationHours).clamp(startIdx + 1, times.length);

      var maxProb = 0;
      var maxCode = 0;
      var tempSum = 0.0;
      var count = 0;

      for (var i = startIdx; i < endIdx; i++) {
        final t = (temps[i] as num?)?.toDouble();
        final p = (probs[i] as num?)?.toInt() ?? 0;
        final c = (codes[i] as num?)?.toInt() ?? 0;
        if (t != null) {
          tempSum += t;
          count++;
        }
        if (p > maxProb) maxProb = p;
        if (c > maxCode) maxCode = c;
      }

      if (count == 0) {
        return const WeatherForecastResult.unavailable();
      }

      return WeatherForecastResult.available(
        temperatureCelsius: tempSum / count,
        precipitationProbability: maxProb,
        weatherCode: maxCode,
      );
    } catch (_) {
      return const WeatherForecastResult.unavailable();
    }
  }
}
