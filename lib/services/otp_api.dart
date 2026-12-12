import 'dart:developer';

import 'package:customer/models/user_model.dart';
import 'package:customer/services/auth_service_new.dart';

/// OTP API backed by Tangzo Self-Hosted Backend (`/auth/otp/send`, `/auth/otp/verify`).
class OtpApi {
  OtpApi._();

  static final AuthServiceNew _auth = AuthServiceNew();

  /// Returns null on success, or an error message.
  static Future<String?> sendOtp({required String phoneNumber}) async {
    try {
      await _auth.sendOTP(phoneNumber);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  static Future<bool> verifyOtp({
    required String phoneNumber,
    required String otp,
    String? countryCode,
  }) async {
    try {
      await _auth.verifyOTP(
        phoneNumber: phoneNumber,
        otp: otp,
        countryCode: countryCode,
      );
      return true;
    } catch (e) {
      log('verifyOtp error: $e');
      return false;
    }
  }

  static Future<UserModel?> verifyOtpAndLogin({
    required String phoneNumber,
    required String otp,
    String? countryCode,
  }) async {
    try {
      return await _auth.verifyOTP(
        phoneNumber: phoneNumber,
        otp: otp,
        countryCode: countryCode,
      );
    } catch (e) {
      print('verifyOtpAndLogin error: $e');
      return null;
    }
  }
}
