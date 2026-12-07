import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:siswaworks/core/l10n/bilingual.dart';
import 'package:siswaworks/core/services/open_meteo_service.dart';

void main() {
  test('returns outOfRange fallback when shift is more than 16 days ahead', () async {
    var networkCalled = false;
    final service = OpenMeteoService(
      client: MockClient((_) async {
        networkCalled = true;
        return http.Response('{}', 200);
      }),
    );

    final now = fromMytComponents(2026, 12, 7, 12, 0);
    final farFutureShift = fromMytComponents(2026, 12, 28, 9, 0);
    final res = await service.fetchShiftForecast(
      latitude: 1.8524,
      longitude: 103.0879,
      startsAt: farFutureShift,
      nowOverride: now,
    );

    expect(res.status, WeatherForecastStatus.outOfRange);
    expect(networkCalled, isFalse);
  });

  test('parses hourly temperature, rain probability, and weather code across shift', () async {
    final service = OpenMeteoService(
      client: MockClient((req) async {
        expect(req.url.host, 'api.open-meteo.com');
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': [
                '2026-12-10T08:00',
                '2026-12-10T09:00',
                '2026-12-10T10:00',
              ],
              'temperature_2m': [28.0, 30.0, 31.5],
              'precipitation_probability': [20, 65, 40],
              'weather_code': [2, 61, 3],
            },
          }),
          200,
        );
      }),
    );

    final now = fromMytComponents(2026, 12, 7, 12, 0);
    final res = await service.fetchShiftForecast(
      latitude: 1.8524,
      longitude: 103.0879,
      startsAt: fromMytComponents(2026, 12, 10, 8, 0),
      endsAt: fromMytComponents(2026, 12, 10, 10, 0),
      nowOverride: now,
    );

    expect(res.status, WeatherForecastStatus.available);
    expect(res.temperatureCelsius, closeTo(29.0, 0.01));
    expect(res.precipitationProbability, 65);
    expect(res.weatherCode, 61);
    expect(res.hasRainWarning, isTrue);
  });

  test('degrades gracefully when network fails', () async {
    final service = OpenMeteoService(
      client: MockClient((_) async => throw Exception('offline')),
    );

    final now = fromMytComponents(2026, 12, 7, 12, 0);
    final res = await service.fetchShiftForecast(
      latitude: 1.8524,
      longitude: 103.0879,
      startsAt: fromMytComponents(2026, 12, 8, 9, 0),
      nowOverride: now,
    );

    expect(res.status, WeatherForecastStatus.unavailable);
  });
}
