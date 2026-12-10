import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'database_service.dart';

class WeatherService {
  static const Map<String, dynamic> cityCoordinates = {
    'Jakarta Selatan': {'lat': -6.2615, 'lon': 106.8106},
    'Bandung': {'lat': -6.9175, 'lon': 107.6191},
    'Surabaya': {'lat': -7.2575, 'lon': 112.7521},
    'Semarang': {'lat': -6.9667, 'lon': 110.4167},
    'Makassar': {'lat': -5.1477, 'lon': 119.4327},
    'Palu': {'lat': -0.8917, 'lon': 119.8707},
  };

  static String calculateFloodRisk(double precipitationMm, double windKmh) {
    if (precipitationMm >= 10.0 || windKmh >= 45.0) {
      return 'SIAGA TINGGI (Potensi Genangan/Banjir)';
    } else if (precipitationMm >= 2.5 || windKmh >= 30.0) {
      return 'WASPADA (Hujan Sedang-Lebat)';
    }
    return 'AMAN (Cuaca Relatif Kondusif)';
  }

  static Future<DataMap> fetchWeather(String city) async {
    final coords = (cityCoordinates[city] ?? cityCoordinates['Jakarta Selatan']) as DataMap;
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${coords['lat']}&longitude=${coords['lon']}'
      '&current=temperature_2m,precipitation,wind_speed_10m'
      '&timezone=Asia%2FJakarta',
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Server cuaca merespons kode ${response.statusCode}');
    }

    final jsonBody = jsonDecode(response.body) as DataMap;
    final current = jsonBody['current'] as DataMap;

    final double temp = (current['temperature_2m'] as num).toDouble();
    final double precip = (current['precipitation'] as num).toDouble();
    final double wind = (current['wind_speed_10m'] as num).toDouble();
    final String risk = calculateFloodRisk(precip, wind);
    final String updatedAt = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());

    final result = {
      'city': city,
      'temperature': temp,
      'precipitation': precip,
      'wind_speed': wind,
      'risk_level': risk,
      'updated_at': updatedAt,
    };

    await DatabaseService.instance.saveWeatherCache(result);
    return result;
  }
}