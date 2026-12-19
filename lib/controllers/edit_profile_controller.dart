import 'dart:io';

import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<UserModel> userModel = UserModel().obs;

  Rx<TextEditingController> firstNameController = TextEditingController().obs;
  Rx<TextEditingController> lastNameController = TextEditingController().obs;
  Rx<TextEditingController> emailController = TextEditingController().obs;
  Rx<TextEditingController> phoneNumberController = TextEditingController().obs;
  Rx<TextEditingController> countryCodeController = TextEditingController(text: "+91").obs;

  @override
  void onInit() {
    getData();
    super.onInit();
  }

  Future<void> getData() async {
    try {
      print("EditProfileController: Fetching user profile...");
      final value = await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid());
      if (value != null) {
        print("EditProfileController: User profile loaded - ${value.firstName} ${value.lastName}");
        userModel.value = value;
        firstNameController.value.text = userModel.value.firstName ?? "";
        lastNameController.value.text = userModel.value.lastName ?? "";
        emailController.value.text = userModel.value.email ?? "";
        phoneNumberController.value.text = userModel.value.phoneNumber ?? "";
        countryCodeController.value.text = (userModel.value.countryCode != null && userModel.value.countryCode!.isNotEmpty)
            ? userModel.value.countryCode!
            : "+91";
        profileImage.value = userModel.value.profilePictureURL ?? "";
        print("EditProfileController: Profile image URL: ${profileImage.value}");
      } else {
        print("EditProfileController: Failed to load user profile - value is null");
        ShowToastDialog.showToast("Failed to load profile. Please try again.");
      }
    } catch (e) {
      print("EditProfileController: Error loading profile: $e");
      ShowToastDialog.showToast("Error loading profile: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> saveData() async {
    // Validate input
    if (firstNameController.value.text.trim().isEmpty) {
      ShowToastDialog.showToast("Please enter first name");
      return;
    }

    ShowToastDialog.showLoader("Please wait");
    try {
      print("EditProfileController: Starting save...");
      
      // Upload image if it's a local file
      if (Constant().hasValidUrl(profileImage.value) == false && profileImage.value.isNotEmpty) {
        print("EditProfileController: Uploading profile image from: ${profileImage.value}");
        try {
          final uploadedUrl = await Constant.uploadUserImageToFireStorage(
            File(profileImage.value),
            "profileImage/${FireStoreUtils.getCurrentUid()}",
            File(profileImage.value).path.split('/').last,
          );
          profileImage.value = uploadedUrl;
          print("EditProfileController: Image uploaded successfully: $uploadedUrl");
        } catch (uploadError) {
          print("EditProfileController: Image upload failed: $uploadError");
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Failed to upload image: $uploadError");
          return;
        }
      }

      // Update user model with form values
      userModel.value.firstName = firstNameController.value.text.trim();
      userModel.value.lastName = lastNameController.value.text.trim();
      final emailText = emailController.value.text.trim().toLowerCase();
      userModel.value.email = emailText.isEmpty ? null : emailText;
      final phoneText = phoneNumberController.value.text.trim();
      userModel.value.phoneNumber = phoneText.isEmpty ? null : phoneText;
      userModel.value.profilePictureURL = profileImage.value.isEmpty ? null : profileImage.value;

      print("EditProfileController: Updating user - ${userModel.value.firstName} ${userModel.value.lastName}");
      print("EditProfileController: Profile picture URL: ${userModel.value.profilePictureURL}");

      // Send update to backend
      final updated = await FireStoreUtils.updateUser(userModel.value);
      
      ShowToastDialog.closeLoader();
      
      if (updated == true) {
        print("EditProfileController: Profile updated successfully");
        ShowToastDialog.showToast("Profile updated successfully");
        Get.back(result: true);
      } else {
        print("EditProfileController: Update failed - backend returned false");
        ShowToastDialog.showToast("Failed to update profile. Please try again.");
      }
    } catch (e) {
      print("EditProfileController: Save error: $e");
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Error: $e");
    }
  }

  final ImagePicker _imagePicker = ImagePicker();
  RxString profileImage = "".obs;

  Future pickFile({required ImageSource source}) async {
    try {
      print("EditProfileController: Picking image from ${source == ImageSource.camera ? 'camera' : 'gallery'}");
      XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      
      if (image == null) {
        print("EditProfileController: No image selected");
        return;
      }
      
      print("EditProfileController: Image selected: ${image.path}");
      Get.back();
      profileImage.value = image.path;
      print("EditProfileController: Profile image updated to: ${profileImage.value}");
    } catch (e) {
      print("EditProfileController: Error picking image: $e");
      Get.back();
      if (source == ImageSource.camera) {
        ShowToastDialog.showToast("Camera access is not enabled. Please allow camera permission.");
      } else {
        ShowToastDialog.showToast("Storage permission is not enabled. Please allow it.");
      }
    }
  }
}
