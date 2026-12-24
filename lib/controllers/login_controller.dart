import 'dart:convert';
import 'dart:developer';

import 'package:crypto/crypto.dart';
import 'package:customer/app/auth_screen/signup_screen.dart';
import 'package:customer/app/dash_board_screens/dash_board_screen.dart';
import 'package:customer/app/location_permission_screen/location_permission_screen.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/auth_service_new.dart';
import 'package:customer/services/socket_service.dart';
import 'package:customer/utils/notification_service.dart';
import 'package:customer/utils/preferences.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class LoginController extends GetxController {
  static const String _googleWebClientId = '728732933030-060cg97kmedeo6hbb84ocgms5e4lo267.apps.googleusercontent.com';
  static const List<String> _googleScopes = ['email', 'profile'];
  static bool _googleSignInInitialized = false;

  Rx<TextEditingController> emailEditingController = TextEditingController().obs;
  Rx<TextEditingController> passwordEditingController = TextEditingController().obs;

  RxBool passwordVisible = true.obs;


  Future<void> loginWithEmailAndPassword() async {
    ShowToastDialog.showLoader("Please wait");
    try {
      final userModel = await AuthServiceNew().loginWithEmail(
        email: emailEditingController.value.text.trim().toLowerCase(),
        password: passwordEditingController.value.text.trim(),
      );
      log("Login :: ${userModel.toJson()}");
      if (userModel.role == Constant.userRoleCustomer) {
        if (userModel.active == true) {
          if (userModel.shippingAddress != null && userModel.shippingAddress!.isNotEmpty) {
            if (userModel.shippingAddress!.where((element) => element.isDefault == true).isNotEmpty) {
              Constant.selectedLocation = userModel.shippingAddress!.where((element) => element.isDefault == true).single;
            } else {
              Constant.selectedLocation = userModel.shippingAddress!.first;
            }
            Get.offAll(const DashBoardScreen());
          } else {
            Get.offAll(const LocationPermissionScreen());
          }
        } else {
          await AuthServiceNew().logout();
          ShowToastDialog.showToast("This user is disable please contact to administrator");
        }
      } else {
        await AuthServiceNew().logout();
        ShowToastDialog.showToast("This user is not created in customer application.");
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString().replaceFirst('Exception: ', ''));
    }
    ShowToastDialog.closeLoader();
  }

  Future<void> loginWithGoogle() async {
    final googleUser = await signInWithGoogle();
    if (googleUser == null) {
      return;
    }

    final nameParts = (googleUser.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    final firstName = nameParts.isNotEmpty ? nameParts.first : '';
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    await _authenticateWithSocial(
      provider: 'google',
      idToken: googleUser.authentication.idToken,
      email: googleUser.email.trim().toLowerCase(),
      firstName: firstName,
      lastName: lastName,
      profilePictureUrl: googleUser.photoUrl,
    );
  }

  Future<void> loginWithApple() async {
    final appleCredential = await signInWithApple();
    if (appleCredential == null) {
      return;
    }

    await _authenticateWithSocial(
      provider: 'apple',
      idToken: appleCredential.identityToken,
      email: appleCredential.email?.trim().toLowerCase(),
      firstName: appleCredential.givenName,
      lastName: appleCredential.familyName,
    );
  }

  Future<void> _authenticateWithSocial({
    required String provider,
    String? idToken,
    String? email,
    String? firstName,
    String? lastName,
    String? profilePictureUrl,
  }) async {
    ShowToastDialog.showLoader("Please wait");
    try {
      final api = ApiService();
      final response = await api.post(
        '/auth/social',
        {
          'provider': provider,
          'role': Constant.userRoleCustomer,
          if (idToken != null && idToken.isNotEmpty) 'idToken': idToken,
          if (email != null && email.isNotEmpty) 'email': email,
          if (firstName != null && firstName.isNotEmpty) 'firstName': firstName,
          if (lastName != null && lastName.isNotEmpty) 'lastName': lastName,
          if (profilePictureUrl != null && profilePictureUrl.isNotEmpty)
            'profilePictureUrl': profilePictureUrl,
        },
        needsAuth: false,
      );

      if (!api.isSuccess(response)) {
        if (response.statusCode == 404 || response.statusCode == 501) {
          final label = provider == 'google' ? 'Google' : 'Apple';
          ShowToastDialog.showToast(
            "$label sign-in is not configured on this server. Please login with email or WhatsApp.",
          );
        } else {
          ShowToastDialog.showToast(api.getErrorMessage(response));
        }
        return;
      }

      final data = api.parseResponse(response);
      if (data['accessToken'] != null) {
        await Preferences.setString(
          Preferences.accessToken,
          data['accessToken'].toString(),
        );
      }
      if (data['refreshToken'] != null) {
        await Preferences.setString(
          Preferences.refreshToken,
          data['refreshToken'].toString(),
        );
      }

      final rawUser = data['user'];
      if (rawUser is! Map) {
        ShowToastDialog.showToast("Social sign-in failed. Please try again.");
        return;
      }

      final userModel = UserModel.fromJson(Map<String, dynamic>.from(rawUser));
      await Preferences.setString(Preferences.userId, userModel.id ?? '');
      Constant.userModel = userModel;

      if (userModel.role != Constant.userRoleCustomer) {
        await AuthServiceNew().logout();
        ShowToastDialog.showToast("This user is not created in customer application.");
        return;
      }

      if (userModel.active == false) {
        await AuthServiceNew().logout();
        ShowToastDialog.showToast("This user is disable please contact to administrator");
        return;
      }

      try {
        final fcmToken = await NotificationService.getToken();
        if (fcmToken != null && fcmToken.isNotEmpty) {
          userModel.fcmToken = fcmToken;
          await api.patch(ApiConfig.userMe, {'fcmToken': fcmToken});
        }
      } catch (_) {}

      await SocketService().connect();
      if (userModel.id != null && userModel.id!.isNotEmpty) {
        SocketService().subscribeToRooms(['user:${userModel.id}']);
      }

      final isNewUser = data['isNewUser'] == true;
      final missingPhone =
          userModel.phoneNumber == null || userModel.phoneNumber!.trim().isEmpty;

      // Per Apple App Store Guideline 4 (Sign in with Apple), never force users
      // to re-enter their name/email on a signup screen after Apple Sign-In.
      if (provider != 'apple' && (isNewUser || missingPhone)) {
        Get.off(const SignupScreen(), arguments: {
          "userModel": userModel,
          "type": provider,
        });
      } else if (userModel.shippingAddress != null &&
          userModel.shippingAddress!.isNotEmpty) {
        Constant.selectedLocation = userModel.shippingAddress!.firstWhere(
          (element) => element.isDefault == true,
          orElse: () => userModel.shippingAddress!.first,
        );
        Get.offAll(const DashBoardScreen());
      } else {
        Get.offAll(const LocationPermissionScreen());
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      ShowToastDialog.closeLoader();
    }
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) {
      return;
    }
    await GoogleSignIn.instance.initialize(
      serverClientId: _googleWebClientId,
    );
    _googleSignInInitialized = true;
  }

  Future<GoogleSignInAccount?> signInWithGoogle() async {
    try {
      await _ensureGoogleSignInInitialized();

      // Clear Credential Manager cache Ã¢â‚¬â€ avoids false "canceled" on Play Store builds.
      await GoogleSignIn.instance.signOut();

      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate(
        scopeHint: _googleScopes,
      );
      if (googleUser.id.isEmpty) {
        return null;
      }

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      if (googleAuth.idToken == null || googleAuth.idToken!.isEmpty) {
        debugPrint("Google Sign-In Error: idToken is null");
        ShowToastDialog.showToast("Google sign-in failed. Please try again.");
        return null;
      }

      return googleUser;
    } on GoogleSignInException catch (e) {
      debugPrint("Google Sign-In Error: $e");
      final message = e.toString();
      if (message.contains('Account reauth failed') ||
          message.contains('ApiException: 10') ||
          message.contains('DEVELOPER_ERROR')) {
        ShowToastDialog.showToast(
          "Google sign-in config error: verify Play App signing SHA-1 is in Firebase, then upload a new build.",
        );
      } else if (e.code != GoogleSignInExceptionCode.canceled) {
        ShowToastDialog.showToast("Google sign-in failed. Please try again.");
      }
      return null;
    } catch (e) {
      debugPrint("Google Sign-In Error: $e");
      ShowToastDialog.showToast("Google sign-in failed. Please try again.");
      return null;
    }
  }

  String sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<AuthorizationCredentialAppleID?> signInWithApple() async {
    try {
      final rawNonce = generateNonce();
      final nonce = sha256ofString(rawNonce);

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      return appleCredential;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        debugPrint("User cancelled Apple Sign-In");
        // You can return a specific value or null here
      } else {
        debugPrint("Apple Sign-In failed: ${e.code} - ${e.message}");
      }
    } catch (e) {
      debugPrint("Unexpected error during Apple Sign-In: $e");
    }
    return null;
  }
}
