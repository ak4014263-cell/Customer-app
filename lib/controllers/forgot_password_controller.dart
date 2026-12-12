import 'dart:convert';

import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForgotPasswordController extends GetxController {
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;
  Rx<TextEditingController> otpEditingController = TextEditingController().obs;
  Rx<TextEditingController> newPasswordEditingController = TextEditingController().obs;
  RxBool otpSent = false.obs;
  RxBool passwordVisible = true.obs;

  /// Step 1: the server e-mails a 6-digit reset code.
  Future<void> forgotPassword() async {
    final email = emailEditingController.value.text.trim().toLowerCase();
    if (email.isEmpty) {
      ShowToastDialog.showToast("Please enter a valid email.");
      return;
    }
    try {
      ShowToastDialog.showLoader("Please wait");
      final api = ApiService();
      final response = await api.post('/auth/forgot-password', {'email': email}, needsAuth: false);
      ShowToastDialog.closeLoader();
      if (api.isSuccess(response)) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['ok'] == true) {
          otpSent.value = true;
          ShowToastDialog.showToast(decoded['message']?.toString() ?? 'A reset code was sent to your e-mail.');
        } else {
          ShowToastDialog.showToast(decoded is Map ? (decoded['message']?.toString() ?? 'Unable to send the reset code.') : 'Unable to send the reset code.');
        }
      } else {
        ShowToastDialog.showToast(api.getErrorMessage(response));
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast('Something went wrong');
    }
  }

  /// Step 2: code + new password.
  Future<void> resetPassword() async {
    final email = emailEditingController.value.text.trim().toLowerCase();
    final otp = otpEditingController.value.text.trim();
    final newPassword = newPasswordEditingController.value.text;
    if (otp.length != 6) {
      ShowToastDialog.showToast("Please enter the 6-digit code.");
      return;
    }
    if (newPassword.length < 8) {
      ShowToastDialog.showToast("New password must be at least 8 characters.");
      return;
    }
    try {
      ShowToastDialog.showLoader("Please wait");
      final api = ApiService();
      final response = await api.post(
        '/auth/reset-password',
        {'email': email, 'otp': otp, 'newPassword': newPassword},
        needsAuth: false,
      );
      ShowToastDialog.closeLoader();
      if (api.isSuccess(response)) {
        ShowToastDialog.showToast('Password reset successfully');
        Get.back();
      } else {
        ShowToastDialog.showToast(api.getErrorMessage(response));
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast('Something went wrong');
    }
  }
}