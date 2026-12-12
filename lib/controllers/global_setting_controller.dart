import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/notification_service.dart';
import 'package:customer/utils/preferences.dart';
import 'package:get/get.dart';

class GlobalSettingController extends GetxController {
  @override
  void onInit() {
    notificationInit();
    getCurrentCurrency();
    super.onInit();
  }

  Future<void> getCurrentCurrency() async {
    await FireStoreUtils.getSettings();
  }

  NotificationService notificationService = NotificationService();

  void notificationInit() {
    notificationService.initInfo().then((value) async {
      // FCM token write is owned by SplashController (partial update only).
      // Avoid duplicate getUserProfile + full-document set() race on boot.
      if (Preferences.getString(Preferences.accessToken).isEmpty) return;
      final token = await NotificationService.getToken();
      await FireStoreUtils.updateFcmTokenIfChanged(
        userId: FireStoreUtils.getCurrentUid(),
        token: token,
      );
    });
  }
}
