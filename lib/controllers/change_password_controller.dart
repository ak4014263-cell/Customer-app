import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ChangePasswordController extends GetxController {
  RxBool isLoading = false.obs;
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;

  Future<void> forgotPassword() async {
    final email = emailEditingController.value.text.trim().toLowerCase();
    try {
      if (email.isEmpty) {
        ShowToastDialog.showToast("Please enter valid email'id");
        return;
      }
      ShowToastDialog.showLoader("Please wait");
      final res = await ApiService().post(
        '/auth/forgot-password',
        {'email': email},
        needsAuth: false,
      );
      ShowToastDialog.closeLoader();
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['ok'] == true) {
          ShowToastDialog.showToast(data['message']?.toString() ?? '${'Reset Password link sent your'} $email ${'email'}');
          Get.back();
          return;
        }
        if (data['reason'] == 'not-found') {
          ShowToastDialog.showToast('No user found for that email.');
          return;
        }
        ShowToastDialog.showToast(data['message']?.toString() ?? 'An error occurred');
      } else {
        ShowToastDialog.showToast(ApiService().getErrorMessage(res));
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast('An error occurred');
    }
  }
}
