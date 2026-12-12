import 'dart:convert';

import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:flutter/foundation.dart';

/// Menu API backed by Tangzo Self-Hosted Backend (`GET /vendors/:id/menu`).
class MenuApi {
  MenuApi._();

  static final ApiService _api = ApiService();

  static Future<MenuApiResult?> getVendorMenu({
    required String vendorId,
    bool forceRefresh = false,
  }) async {
    if (vendorId.isEmpty) {
      return MenuApiResult(
        vendorId: vendorId,
        products: const [],
        menuVersion: null,
        source: 'empty',
      );
    }

    try {
      final response = await _api
          .get(
            '${ApiConfig.vendorDetail(vendorId)}/menu',
            needsAuth: false,
          )
          .timeout(const Duration(seconds: 8));

      if (!_api.isSuccess(response)) {
        if (kDebugMode) {
          debugPrint('[MenuApi] HTTP ${response.statusCode}: ${response.body}');
        }
        return null;
      }

      final decoded = jsonDecode(response.body);
      final productsRaw = decoded is List ? decoded : (decoded is Map ? decoded['products'] : null);
      final products = <Map<String, dynamic>>[];
      if (productsRaw is List) {
        for (final item in productsRaw) {
          if (item is Map) {
            products.add(Map<String, dynamic>.from(item));
          }
        }
      }

      final versionRaw = decoded is Map ? decoded['menuVersion'] : null;
      final menuVersion = versionRaw is int
          ? versionRaw
          : int.tryParse(versionRaw?.toString() ?? '');

      return MenuApiResult(
        vendorId: vendorId,
        products: products,
        menuVersion: menuVersion,
        source: 'backend',
      );
    } catch (e, s) {
      if (kDebugMode) {
        debugPrint('[MenuApi] getVendorMenu failed: $e\n$s');
      }
      return null;
    }
  }
}

class MenuApiResult {
  final String vendorId;
  final List<Map<String, dynamic>> products;
  final int? menuVersion;
  final String source;

  const MenuApiResult({
    required this.vendorId,
    required this.products,
    required this.menuVersion,
    required this.source,
  });
}
