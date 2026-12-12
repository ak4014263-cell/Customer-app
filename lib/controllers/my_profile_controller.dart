import 'dart:developer';

import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/utils/preferences.dart';
import 'package:get/get.dart';

class MyProfileController extends GetxController {
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    getThem();
  }

  RxString isDarkMode = "Light".obs;
  RxBool isDarkModeSwitch = false.obs;

  void getThem() {
    isDarkMode.value = Preferences.getString(Preferences.themKey);
    if (isDarkMode.value == "Dark") {
      isDarkModeSwitch.value = true;
    } else if (isDarkMode.value == "Light") {
      isDarkModeSwitch.value = false;
    } else {
      isDarkModeSwitch.value = false;
    }
    isLoading.value = false;
  }

  Future<bool> deleteUserFromServer() async {
    try {
      final response = await ApiService().delete(ApiConfig.userMe);
      log("deleteUserFromServer :: ${response.statusCode} ${response.body}");
      return ApiService().isSuccess(response);
    } catch (e) {
      log("deleteUserFromServer error: $e");
      return false;
    }
  }
}
