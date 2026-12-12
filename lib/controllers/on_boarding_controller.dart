import 'package:customer/models/on_boarding_model.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

class OnBoardingController extends GetxController {
  var selectedPageIndex = 0.obs;

  bool get isLastPage => selectedPageIndex.value == onBoardingList.length - 1;
  var pageController = PageController();

  @override
  void onInit() {
    getOnBoardingData();
    super.onInit();
  }

  RxBool isLoading = true.obs;
  RxList<OnBoardingModel> onBoardingList = <OnBoardingModel>[].obs;

  Future<void> getOnBoardingData() async {
    await FireStoreUtils.getOnBoardingList().then((value) {
      onBoardingList.value = value;
    });
    if (onBoardingList.isEmpty) {
      onBoardingList.add(
        OnBoardingModel(id: "", title: "Restaurants", description: "Discover a variety of restaurants near you.", image: "assets/images/image_1.png"),
      );
    } else if (onBoardingList.length > 1) {
      onBoardingList.value = [onBoardingList.first];
    }

    isLoading.value = false;
    update();
  }
}
