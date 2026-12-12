import 'package:customer/constant/constant.dart';
import 'package:customer/models/language_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/utils/preferences.dart';
import 'package:get/get.dart';

class ChangeLanguageController extends GetxController {
  Rx<LanguageModel> selectedLanguage = LanguageModel().obs;
  RxList<LanguageModel> languageList = <LanguageModel>[].obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    getLanguage();
    super.onInit();
  }

  Future<void> getLanguage() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final langMap = data['languages'];
        if (langMap is Map && langMap['list'] is List) {
          for (var element in (langMap['list'] as List)) {
            if (element is Map) {
              LanguageModel languageModel = LanguageModel.fromJson(Map<String, dynamic>.from(element));
              if (languageModel.isActive == true) {
                languageList.add(languageModel);
              }
            }
          }
        }
        if (Preferences.getString(Preferences.languageCodeKey).toString().isNotEmpty) {
          LanguageModel pref = Constant.getLanguage();
          for (var element in languageList) {
            if (element.slug == pref.slug) {
              selectedLanguage.value = element;
            }
          }
        }
      }
    } catch (_) {}

    isLoading.value = false;
  }
}
