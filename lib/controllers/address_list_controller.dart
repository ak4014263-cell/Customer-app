import 'package:customer/constant/constant.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

class AddressListController extends GetxController {
  Rx<UserModel> userModel = UserModel().obs;

  RxList<ShippingAddress> shippingAddressList = <ShippingAddress>[].obs;

  List saveAsList = ['Home', 'Work', 'Hotel', 'other'].obs;
  RxString selectedSaveAs = "Home".obs;

  Rx<TextEditingController> houseBuildingTextEditingController = TextEditingController().obs;
  Rx<TextEditingController> localityEditingController = TextEditingController().obs;
  Rx<TextEditingController> landmarkEditingController = TextEditingController().obs;
  Rx<TextEditingController> pincodeEditingController = TextEditingController().obs;
  Rx<UserLocation> location = UserLocation().obs;
  Rx<ShippingAddress> shippingModel = ShippingAddress().obs;
  RxBool isLoading = false.obs;

  @override
  void onInit() {
    getUser();
    super.onInit();
  }

  void clearData() {
    shippingModel.value = ShippingAddress();
    houseBuildingTextEditingController.value.clear();
    localityEditingController.value.clear();
    landmarkEditingController.value.clear();
    pincodeEditingController.value.clear();
    location.value = UserLocation();
    selectedSaveAs.value = "Home";
  }

  void setData(ShippingAddress shippingAddress) {
    shippingModel.value = shippingAddress;
    houseBuildingTextEditingController.value.text = shippingAddress.address?.toString() ?? '';
    localityEditingController.value.text = shippingAddress.locality?.toString() ?? '';
    landmarkEditingController.value.text = shippingAddress.landmark?.toString() ?? '';
    final pin = Constant.normalizePincode(shippingAddress.pincode) ??
        Constant.extractPincodeFromText(shippingAddress.locality);
    pincodeEditingController.value.text = pin ?? '';
    if (pin != null) {
      shippingModel.value.pincode = pin;
    }
    selectedSaveAs.value = shippingAddress.addressAs.toString();
    location.value = shippingAddress.location!;
  }

  Future<void> getUser() async {
    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid()).then(
      (value) {
        if (value != null) {
          userModel.value = value;
          if (userModel.value.shippingAddress != null) {
            shippingAddressList.value = userModel.value.shippingAddress!;
          }
        }
      },
    );
  }
}
