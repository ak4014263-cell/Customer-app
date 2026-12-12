import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';

class DriverLiveLocation {
  final double latitude;
  final double longitude;
  final double heading;
  final int timestamp;

  const DriverLiveLocation({
    required this.latitude,
    required this.longitude,
    required this.heading,
    required this.timestamp,
  });
}

/// Client for driver live location backed by Tangzo Self-Hosted Backend.
class DriverTrackingApi {
  DriverTrackingApi._();

  static final ApiService _api = ApiService();

  /// Returns null when no live location is available.
  static Future<DriverLiveLocation?> getDriverLocation({
    required String driverId,
    required String orderId,
  }) async {
    try {
      final response = await _api
          .get(ApiConfig.driverLocation(orderId))
          .timeout(const Duration(seconds: 12));

      if (!_api.isSuccess(response)) {
        return null;
      }

      final decoded = _api.parseResponse(response);
      final location = decoded['location'] ?? decoded;
      if (location is! Map) {
        return null;
      }

      final lat = _toDouble(location['latitude']);
      final lng = _toDouble(location['longitude']);
      if (lat == null || lng == null) {
        return null;
      }

      return DriverLiveLocation(
        latitude: lat,
        longitude: lng,
        heading: _toDouble(location['heading']) ?? 0.0,
        timestamp: (location['timestamp'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      print('getDriverLocation failed: $e');
      return null;
    }
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
