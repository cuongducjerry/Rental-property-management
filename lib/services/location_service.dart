import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class DetectedLocation {
  final LatLng coordinates;
  final String? suggestedAddress;

  const DetectedLocation({
    required this.coordinates,
    this.suggestedAddress,
  });
}

class LocationException implements Exception {
  final String message;
  const LocationException(this.message);

  @override
  String toString() => message;
}

/// Lấy định vị GPS qua native channel (Android) và gợi ý địa chỉ qua OpenStreetMap Nominatim.
class LocationService {
  LocationService._();

  static const _channel = MethodChannel('smart_tro/location');

  static Future<DetectedLocation> detectCurrentLocation() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getCurrentLocation');
      final lat = (raw?['latitude'] as num?)?.toDouble();
      final lng = (raw?['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) {
        throw const LocationException('Không đọc được tọa độ từ thiết bị.');
      }
      final coords = LatLng(lat, lng);
      final address = await reverseGeocode(coords);
      return DetectedLocation(coordinates: coords, suggestedAddress: address);
    } on MissingPluginException {
      throw const LocationException(
        'Thiết bị/nền tảng hiện tại không hỗ trợ GPS trực tiếp. Vui lòng chọn trên bản đồ hoặc nhập tay.',
      );
    } on PlatformException catch (e) {
      throw LocationException(
        e.message ?? 'Không thể lấy vị trí GPS lúc này.',
      );
    }
  }

  /// Reverse-geocode sang địa chỉ tiếng Việt (best-effort, không ném lỗi nếu offline).
  static Future<String?> reverseGeocode(LatLng point) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'accept-language': 'vi',
      });
      final res = await http.get(
        uri,
        headers: const {'User-Agent': 'SmartTro-PRM393/1.0'},
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body);
      if (data is Map<String, dynamic>) {
        final display = data['display_name'] as String?;
        if (display != null && display.trim().isNotEmpty) {
          return display.trim();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
