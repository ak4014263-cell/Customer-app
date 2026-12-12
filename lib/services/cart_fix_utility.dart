import 'dart:developer';
import 'package:customer/constant/constant.dart';
import 'package:customer/services/database_helper.dart';

/// Utility class to fix common cart issues
class CartFixUtility {
  /// Fix 1: Clear and recreate database (fixes schema issues)
  static Future<void> clearAndRecreateCartDatabase() async {
    try {
      log('🔧 Clearing cart database...');
      await DatabaseHelper.instance.clearAndRecreateDatabase();
      cartItem.clear();
      log('✅ Cart database cleared and recreated');
    } catch (e) {
      log('❌ Error clearing cart database: $e');
      rethrow;
    }
  }

  /// Fix 2: Clear all cart items
  static Future<void> clearAllCartItems() async {
    try {
      log('🔧 Clearing all cart items...');
      await DatabaseHelper.instance.deleteAllCartProducts();
      cartItem.clear();
      log('✅ All cart items cleared');
    } catch (e) {
      log('❌ Error clearing cart items: $e');
      rethrow;
    }
  }

  /// Fix 3: Verify cart database integrity
  static Future<bool> verifyCartDatabase() async {
    try {
      log('🔧 Verifying cart database...');
      final items = await DatabaseHelper.instance.fetchCartProducts();
      log('✅ Cart database OK. Items found: ${items.length}');
      return true;
    } catch (e) {
      log('❌ Cart database verification failed: $e');
      return false;
    }
  }

  /// Fix 4: Get cart status for debugging
  static Future<Map<String, dynamic>> getCartStatus() async {
    try {
      final items = await DatabaseHelper.instance.fetchCartProducts();
      return {
        'isHealthy': true,
        'itemCount': items.length,
        'items': items.map((e) => {
          'id': e.id,
          'name': e.name,
          'quantity': e.quantity,
          'vendorID': e.vendorID,
        }).toList(),
      };
    } catch (e) {
      return {
        'isHealthy': false,
        'error': e.toString(),
        'itemCount': 0,
        'items': [],
      };
    }
  }

  /// Complete cart reset (use if cart is completely broken)
  static Future<void> completeCartReset() async {
    try {
      log('🔧 Performing complete cart reset...');
      
      // Step 1: Clear in-memory cart
      cartItem.clear();
      
      // Step 2: Clear and recreate database
      await clearAndRecreateCartDatabase();
      
      // Step 3: Verify
      final isHealthy = await verifyCartDatabase();
      
      if (isHealthy) {
        log('✅ Complete cart reset successful');
      } else {
        log('⚠️ Cart reset completed but verification failed');
      }
    } catch (e) {
      log('❌ Error during complete cart reset: $e');
      rethrow;
    }
  }
}
