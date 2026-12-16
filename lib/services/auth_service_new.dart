import 'package:customer/constant/constant.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/database_helper.dart';
import 'package:customer/services/socket_service.dart';
import 'package:customer/utils/preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// New Auth Service replacing Firebase Auth
class AuthServiceNew {
  final ApiService _api = ApiService();
  final SocketService _socket = SocketService();

  /// Send OTP to phone number (E.164 format without +, e.g. 919876543210)
  Future<Map<String, dynamic>> sendOTP(String phoneNumber) async {
    try {
      final response = await _api.post(
        ApiConfig.otpSend,
        {'phone': phoneNumber},
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        return _api.parseResponse(response);
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  /// Verify OTP and login/register
  Future<UserModel> verifyOTP({
    required String phoneNumber,
    required String otp,
    String? countryCode,
    String? firstName,
    String? lastName,
    String? email,
    String? referralCode,
  }) async {
    try {
      final body = {
        'phone': phoneNumber,
        'otp': otp,
        'role': 'customer',
        if (countryCode != null) 'countryCode': countryCode,
        if (firstName != null) 'firstName': firstName,
        if (lastName != null) 'lastName': lastName,
        if (email != null) 'email': email,
        if (referralCode != null) 'referralCode': referralCode,
      };

      final response = await _api.post(
        ApiConfig.otpVerify,
        body,
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        final data = _api.parseResponse(response);
        
        // Save tokens
        await Preferences.setString(
          Preferences.accessToken,
          data['accessToken'],
        );
        await Preferences.setString(
          Preferences.refreshToken,
          data['refreshToken'],
        );

        // Convert user data to UserModel
        final user = UserModel.fromJson(data['user']);
        await Preferences.setString(Preferences.userId, user.id ?? '');

        // Register FCM token
        await _registerFCMToken();

        // Connect socket
        await _socket.connect();
        if (user.id != null) {
          _socket.subscribeToRooms(['user:${user.id}']);
        }

        return user;
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to verify OTP: $e');
    }
  }

  /// Email/Password login
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.emailLogin,
        {
          'email': email,
          'password': password,
          'role': 'customer',
        },
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        final data = _api.parseResponse(response);
        
        // Save tokens
        await Preferences.setString(
          Preferences.accessToken,
          data['accessToken'],
        );
        await Preferences.setString(
          Preferences.refreshToken,
          data['refreshToken'],
        );

        // Convert user data to UserModel
        final user = UserModel.fromJson(data['user']);
        await Preferences.setString(Preferences.userId, user.id ?? '');

        // Register FCM token
        await _registerFCMToken();

        // Connect socket
        await _socket.connect();
        if (user.id != null) {
          _socket.subscribeToRooms(['user:${user.id}']);
        }

        return user;
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  /// Email/Password registration
  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    String? lastName,
    String? phoneNumber,
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.emailRegister,
        {
          'email': email,
          'password': password,
          'role': 'customer',
          'firstName': firstName,
          if (lastName != null) 'lastName': lastName,
          if (phoneNumber != null) 'phoneNumber': phoneNumber,
        },
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        final data = _api.parseResponse(response);
        
        // Save tokens
        await Preferences.setString(
          Preferences.accessToken,
          data['accessToken'],
        );
        await Preferences.setString(
          Preferences.refreshToken,
          data['refreshToken'],
        );

        // Convert user data to UserModel
        final user = UserModel.fromJson(data['user']);
        await Preferences.setString(Preferences.userId, user.id ?? '');

        // Register FCM token
        await _registerFCMToken();

        // Connect socket
        await _socket.connect();
        if (user.id != null) {
          _socket.subscribeToRooms(['user:${user.id}']);
        }

        return user;
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }

  /// Get current user
  Future<UserModel?> getCurrentUser() async {
    try {
      final token = Preferences.getString(Preferences.accessToken);
      if (token.isEmpty) return null;

      final response = await _api.get(ApiConfig.me);

      if (_api.isSuccess(response)) {
        final data = _api.parseResponse(response);
        return UserModel.fromJson(data);
      }

      return null;
    } catch (e) {
      print('Failed to get current user: $e');
      return null;
    }
  }

  /// Change password
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.passwordChange,
        {
          'currentPassword': oldPassword,
          'newPassword': newPassword,
        },
      );

      return _api.isSuccess(response);
    } catch (e) {
      throw Exception('Failed to change password: $e');
    }
  }

  /// Logout
  Future<void> logout() async {
    try {
      final refreshToken = Preferences.getString(Preferences.refreshToken);
      
      if (refreshToken.isNotEmpty) {
        await _api.post(
          ApiConfig.logout,
          {'refreshToken': refreshToken},
        );
      }
    } catch (e) {
      print('Logout API call failed: $e');
    } finally {
      // Clear local data
      await _api.clearSession();
      await Preferences.clearKeyData(Preferences.userId);
      await DatabaseHelper.instance.deleteAllCartProducts();
      Constant.userModel = null;
      
      // Disconnect socket
      _socket.disconnect();
    }
  }

  /// Register FCM token with backend
  Future<void> _registerFCMToken() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      
      if (fcmToken != null) {
        await _api.patch(
          ApiConfig.userMe,
          {'fcmToken': fcmToken},
        );
        print('✅ FCM token registered');
      }
    } catch (e) {
      print('Failed to register FCM token: $e');
    }
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = Preferences.getString(Preferences.accessToken);
    return token.isNotEmpty;
  }
}
