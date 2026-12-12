import 'dart:io';

import 'package:customer/utils/timestamp.dart';
import 'package:customer/app/dash_board_screens/dash_board_screen.dart';
import 'package:customer/app/location_permission_screen/location_permission_screen.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/models/referral_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/auth_service_new.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/notification_service.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

class SignupController extends GetxController {
  Rx<TextEditingController> firstNameEditingController = TextEditingController().obs;
  Rx<TextEditingController> lastNameEditingController = TextEditingController().obs;
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;
  Rx<TextEditingController> phoneNUmberEditingController = TextEditingController().obs;
  Rx<TextEditingController> countryCodeEditingController = TextEditingController(text: Constant.defaultCountryCode).obs;
  Rx<TextEditingController> countryISOCodeEditingController = TextEditingController(text: Constant.defaultCountryCode).obs;
  Rx<TextEditingController> passwordEditingController = TextEditingController().obs;
  Rx<TextEditingController> conformPasswordEditingController = TextEditingController().obs;
  Rx<TextEditingController> referralCodeEditingController = TextEditingController().obs;

  RxBool passwordVisible = true.obs;
  RxBool conformPasswordVisible = true.obs;

  RxString type = "".obs;

  Rx<UserModel> userModel = UserModel().obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  void getArgument() {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      type.value = argumentData['type'];
      userModel.value = argumentData['userModel'];
      if (type.value == "mobileNumber" || type.value == "whatsapp") {
        phoneNUmberEditingController.value.text = userModel.value.phoneNumber.toString();
        countryCodeEditingController.value.text = userModel.value.countryCode.toString();
        countryISOCodeEditingController.value.text = userModel.value.countryISOCode.toString();
      } else if (type.value == "google" || type.value == "apple") {
        emailEditingController.value.text = userModel.value.email ?? "";
        firstNameEditingController.value.text = userModel.value.firstName ?? "";
        lastNameEditingController.value.text = userModel.value.lastName ?? "";
      }
    }
  }

  Future<void> signUpWithEmailAndPassword() async {
    final code = referralCodeEditingController.value.text.trim();
    if (code.isNotEmpty) {
      final isValid = await FireStoreUtils.checkReferralCodeValidOrNot(code);
      if (isValid == true) {
        await signUp();
      } else {
        ShowToastDialog.showToast("Referral code is Invalid");
      }
    } else {
      await signUp();
    }
  }

  Future<void> _applyReferralIfAny() async {
    final code = referralCodeEditingController.value.text.trim();
    final referrer =
        code.isNotEmpty ? await FireStoreUtils.getReferralUserByCode(code) : null;
    final ownReferral = ReferralModel(
      id: FireStoreUtils.getCurrentUid(),
      referralBy: referrer?.id ?? "",
      referralCode: Constant.getReferralCode(),
    );
    await FireStoreUtils.referralAdd(ownReferral);
  }

  Future<void> signUp() async {
    final isSocialSignUp = type.value == "google" || type.value == "apple";
    if (!isSocialSignUp) {
      ShowToastDialog.showLoader("Please wait");
    }
    if (type.value == "google" || type.value == "apple" || type.value == "mobileNumber") {
      userModel.value.firstName = firstNameEditingController.value.text.toString();
      userModel.value.lastName = lastNameEditingController.value.text.toString();
      userModel.value.email = emailEditingController.value.text.trim().toLowerCase();
      userModel.value.phoneNumber = phoneNUmberEditingController.value.text.toString();
      userModel.value.role = Constant.userRoleCustomer;
      userModel.value.fcmToken = await NotificationService.getToken();
      userModel.value.active = true;
      userModel.value.countryCode = countryCodeEditingController.value.text;
      userModel.value.countryISOCode = countryISOCodeEditingController.value.text;
      userModel.value.createdAt = Timestamp.now();
      userModel.value.appIdentifier = Platform.isAndroid ? 'android' : 'ios';

      await _applyReferralIfAny();

      await FireStoreUtils.updateUser(userModel.value).then(
        (value) {
          Constant.userModel = userModel.value;
          if (userModel.value.shippingAddress != null && userModel.value.shippingAddress!.isNotEmpty) {
            if (userModel.value.shippingAddress!.where((element) => element.isDefault == true).isNotEmpty) {
              Constant.selectedLocation = userModel.value.shippingAddress!.where((element) => element.isDefault == true).single;
            } else {
              Constant.selectedLocation = userModel.value.shippingAddress!.first;
            }
            Get.offAll(const DashBoardScreen());
          } else {
            Get.offAll(const LocationPermissionScreen());
          }
          ShowToastDialog.showToast("Account create successfully");
        },
      );
    } else if (type.value == "whatsapp") {
      try {
        final response = await ApiService().patch(ApiConfig.userMe, {
          'firstName': firstNameEditingController.value.text.trim(),
          'lastName': lastNameEditingController.value.text.trim(),
          if (emailEditingController.value.text.trim().isNotEmpty)
            'email': emailEditingController.value.text.trim().toLowerCase(),
        });
        if (ApiService().isSuccess(response)) {
          final updated = UserModel.fromJson(ApiService().parseResponse(response));
          Constant.userModel = updated;
          await _applyReferralIfAny();
          if (updated.shippingAddress != null && updated.shippingAddress!.isNotEmpty) {
            Constant.selectedLocation = updated.shippingAddress!.firstWhere(
              (e) => e.isDefault == true,
              orElse: () => updated.shippingAddress!.first,
            );
            Get.offAll(const DashBoardScreen());
          } else {
            Get.offAll(const LocationPermissionScreen());
          }
          ShowToastDialog.showToast("Account create successfully");
        } else {
          ShowToastDialog.showToast(ApiService().getErrorMessage(response));
        }
      } catch (e) {
        ShowToastDialog.showToast(e.toString().replaceFirst('Exception: ', ''));
      }
    } else {
      try {
        final createdUser = await AuthServiceNew().registerWithEmail(
          email: emailEditingController.value.text.trim().toLowerCase(),
          password: passwordEditingController.value.text.trim(),
          firstName: firstNameEditingController.value.text.trim(),
          lastName: lastNameEditingController.value.text.trim(),
          phoneNumber: phoneNUmberEditingController.value.text.trim(),
        );
        Constant.userModel = createdUser;
        await _applyReferralIfAny();
        if (createdUser.shippingAddress != null && createdUser.shippingAddress!.isNotEmpty) {
          Constant.selectedLocation = createdUser.shippingAddress!.firstWhere(
            (e) => e.isDefault == true,
            orElse: () => createdUser.shippingAddress!.first,
          );
          Get.offAll(const DashBoardScreen());
        } else {
          Get.offAll(const LocationPermissionScreen());
        }
        ShowToastDialog.showToast("Account create successfully");
      } catch (e) {
        ShowToastDialog.showToast(e.toString().replaceFirst('Exception: ', ''));
      }
    }

    if (!isSocialSignUp) {
      ShowToastDialog.closeLoader();
    }
  }
}
