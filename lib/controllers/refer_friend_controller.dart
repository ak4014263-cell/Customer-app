import 'package:customer/constant/constant.dart';
import 'package:customer/models/referral_model.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class ReferFriendController extends GetxController {
  Rx<ReferralModel> referralModel = ReferralModel().obs;

  RxBool isLoading = true.obs;

  @override
  void onInit() {
    getData();
    super.onInit();
  }

  Future<void> getData() async {
    try {
      final res = await ApiService().get('/referrals/me');
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final raw = data['referral'] ?? data;
        if (raw is Map &&
            (raw['id'] != null || raw['referralCode'] != null)) {
          referralModel.value =
              ReferralModel.fromJson(Map<String, dynamic>.from(raw));
        }
      }

      if (referralModel.value.referralCode == null ||
          referralModel.value.referralCode!.isEmpty) {
        final generated = ReferralModel(
          id: FireStoreUtils.getCurrentUid(),
          referralBy: "",
          referralCode: Constant.getReferralCode(),
        );
        final createRes =
            await ApiService().post('/referrals', generated.toJson());
        if (ApiService().isSuccess(createRes)) {
          final data = ApiService().parseResponse(createRes);
          final raw = data['referral'] ?? data;
          if (raw is Map &&
              (raw['id'] != null || raw['referralCode'] != null)) {
            referralModel.value =
                ReferralModel.fromJson(Map<String, dynamic>.from(raw));
          } else {
            referralModel.value = generated;
          }
        } else {
          referralModel.value = generated;
        }
      }
    } catch (e) {
      debugPrint('ReferFriendController.getData error: $e');
    } finally {
      isLoading.value = false;
    }
  }
}
