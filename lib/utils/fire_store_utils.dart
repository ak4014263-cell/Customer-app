import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:customer/app/chat_screens/ChatVideoContainer.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/controllers/gift_cards_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/models/AttributesModel.dart';
import 'package:customer/models/BannerModel.dart';
import 'package:customer/models/admin_commission.dart';
import 'package:customer/models/advertisement_model.dart';
import 'package:customer/models/cashbackModel.dart';
import 'package:customer/models/cashback_redeem_model.dart';
import 'package:customer/models/conversation_model.dart';
import 'package:customer/models/coupon_model.dart';
import 'package:customer/models/dine_in_booking_model.dart';
import 'package:customer/models/email_template_model.dart';
import 'package:customer/models/favourite_item_model.dart';
import 'package:customer/models/favourite_model.dart';
import 'package:customer/models/free_delivery_model.dart';
import 'package:customer/models/gift_cards_order_model.dart';
import 'package:customer/models/inbox_model.dart';
import 'package:customer/models/mail_setting.dart';
import 'package:customer/models/notification_model.dart';
import 'package:customer/models/on_boarding_model.dart';
import 'package:customer/models/order_model.dart';
import 'package:customer/models/payment_model/cashfree_model.dart';
import 'package:customer/models/payment_model/cod_setting_model.dart';
import 'package:customer/models/payment_model/flutter_wave_model.dart';
import 'package:customer/models/payment_model/foloosi_model.dart';
import 'package:customer/models/payment_model/instamojo_model.dart';
import 'package:customer/models/payment_model/mercado_pago_model.dart';
import 'package:customer/models/payment_model/midtrans_model.dart';
import 'package:customer/models/payment_model/mtnmomo_model.dart';
import 'package:customer/models/payment_model/orange_money.dart';
import 'package:customer/models/payment_model/pay_fast_model.dart';
import 'package:customer/models/payment_model/pay_stack_model.dart';
import 'package:customer/models/payment_model/paymongo_model.dart';
import 'package:customer/models/payment_model/paypal_model.dart';
import 'package:customer/models/payment_model/paytm_model.dart';
import 'package:customer/models/payment_model/phonepe_model.dart';
import 'package:customer/models/payment_model/razorpay_model.dart';
import 'package:customer/models/payment_model/stripe_model.dart';
import 'package:customer/models/payment_model/wallet_setting_model.dart';
import 'package:customer/models/payment_model/xendit.dart';
import 'package:customer/models/platform_fee_model.dart';
import 'package:customer/models/product_model.dart';
import 'package:customer/models/rating_model.dart';
import 'package:customer/models/referral_model.dart';
import 'package:customer/models/review_attribute_model.dart';
import 'package:customer/models/story_model.dart';
import 'package:customer/models/tax_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/models/vendor_category_model.dart';
import 'package:customer/models/vendor_model.dart';
import 'package:customer/models/wallet_transaction_model.dart';
import 'package:customer/models/zone_model.dart';
import 'package:customer/services/catalog_api.dart';
import 'package:customer/services/firestore_read_cache.dart';
import 'package:customer/services/menu_cache_repository.dart';
import 'package:customer/services/settings_api.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/utils/preferences.dart';
import 'package:customer/utils/timestamp.dart';
import 'package:flutter/material.dart';

import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:video_compress/video_compress.dart';

enum FirebaseEnv { defaultDb, staging }

/// Change this to switch between default / staging
const FirebaseEnv currentEnv = FirebaseEnv.defaultDb;

class FireStoreUtils {
  FireStoreUtils._privateConstructor();

  static final FireStoreUtils instance = FireStoreUtils._privateConstructor();

  static String getCurrentUid() {
    final storedUid = Preferences.getString(Preferences.userId);
    if (storedUid.isNotEmpty) return storedUid;
    return Constant.userModel?.id ?? '';
  }

  static Future<bool> isLogin() async {
    return Preferences.getString(Preferences.accessToken).isNotEmpty;
  }

  static Future<bool> isMaintenanceMode() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final maint = data['maintenance_mode_settings'] ?? data['maintenanceModeSettings'];
        if (maint is Map) return maint['customerApp'] == true;
      }
    } catch (e) {
      log("isMaintenanceMode error: $e");
    }
    return false;
  }

  static Future<bool> userExistOrNot(String uid) async {
    try {
      final res = await ApiService().get(ApiConfig.userMe);
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to check user exist: $e");
      return false;
    }
  }

  static Future<UserModel?> getUserProfile(String uuid) async {
    try {
      print("FireStoreUtils.getUserProfile: Fetching profile for user: $uuid");
      print("FireStoreUtils.getUserProfile: Calling GET ${ApiConfig.userMe}");
      
      final res = await ApiService().get(ApiConfig.userMe);
      
      print("FireStoreUtils.getUserProfile: Response status = ${res.statusCode}");
      print("FireStoreUtils.getUserProfile: Response body = ${res.body}");
      
      if (ApiService().isSuccess(res)) {
        final userData = ApiService().parseResponse(res);
        final user = UserModel.fromJson(userData);
        print("FireStoreUtils.getUserProfile: Success! Loaded user: ${user.firstName} ${user.lastName}");
        return user;
      } else {
        log("FireStoreUtils.getUserProfile: Failed with status ${res.statusCode}: ${res.body}");
      }
    } catch (e, stackTrace) {
      log("Failed to get user profile: $e");
      log("Stack trace: $stackTrace");
    }
    return null;
  }

  static Future<UserModel?> getUserByPhoneNumber(
      {required String countryCode, required String phoneNumber}) async {
    log("getUserByPhoneNumber: /users/lookup is not supported by backend; skipping.");
    return null;
  }

  static Future<UserModel?> getUserByEmail(String email) async {
    log("getUserByEmail: /users/lookup is not supported by backend; skipping.");
    return null;
  }

  static Future<UserModel?> getUserByEmailRole(String email) async {
    log("getUserByEmailRole: /users/lookup is not supported by backend; skipping.");
    return null;
  }

  static Future<bool?> updateUserWallet(
      {required String amount, required String userId}) async {
    bool isAdded = false;
    await getUserProfile(userId).then((value) async {
      if (value != null) {
        UserModel userModel = value;
        final current = double.tryParse('${userModel.walletAmount ?? 0}') ?? 0.0;
        final delta = double.tryParse(amount) ?? 0.0;
        userModel.walletAmount = current + delta;
        await FireStoreUtils.updateUser(userModel).then((value) {
          isAdded = value;
        });
      }
    });
    return isAdded;
  }

  /// Exact amount still to refund for an order (original debit minus prior refunds).
  static Future<double> getCustomerDebitedAmountForOrder({
    required String orderId,
    required String userId,
    required double fallbackAmount,
  }) async {
    try {
      final res = await ApiService().get(
        ApiConfig.wallet,
        queryParams: {'orderId': orderId, 'userId': userId},
      );
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final txns = (data['items'] ?? data['transactions'] ?? data['data'] ?? []) as List;
        double debited = 0.0;
        double alreadyRefunded = 0.0;
        for (final doc in txns) {
          if (doc is! Map) continue;
          final note = (doc['note'] ?? '').toString();
          final amount = double.tryParse('${doc['amount'] ?? 0}') ?? 0.0;
          final isTopUp = doc['isTopUp'] == true;
          if (note == 'Order Amount debited' && isTopUp == false) {
            debited += amount;
          }
          if (note == 'Order Refund success' && isTopUp == true) {
            alreadyRefunded += amount;
          }
        }
        final remaining = debited - alreadyRefunded;
        if (remaining > 0) return remaining;
        if (debited > 0) return 0.0;
      }
    } catch (e) {
      log('getCustomerDebitedAmountForOrder: $e');
    }
    return fallbackAmount;
  }

  static Future<bool> updateUser(UserModel userModel) async {
    try {
      print("FireStoreUtils.updateUser: Building payload...");
      final payload = <String, dynamic>{
        if (userModel.firstName != null) 'firstName': userModel.firstName,
        if (userModel.lastName != null) 'lastName': userModel.lastName,
        if (userModel.email != null) 'email': userModel.email,
        if (userModel.profilePictureURL != null) 'profilePictureUrl': userModel.profilePictureURL,
        if (userModel.fcmToken != null) 'fcmToken': userModel.fcmToken,
        if (userModel.countryCode != null) 'countryCode': userModel.countryCode,
        if (userModel.countryISOCode != null) 'countryIsoCode': userModel.countryISOCode,
        if (userModel.phoneNumber != null) 'phoneNumber': userModel.phoneNumber,
        if (userModel.zoneId != null && userModel.zoneId!.isNotEmpty) 'zoneId': userModel.zoneId,
        if (userModel.shippingAddress != null)
          'shippingAddress': userModel.shippingAddress!.map((e) => e.toJson()).toList(),
      };
      
      print("FireStoreUtils.updateUser: Payload = $payload");
      print("FireStoreUtils.updateUser: Sending PATCH request to ${ApiConfig.userMe}");
      
      final res = await ApiService().patch(ApiConfig.userMe, payload);
      
      print("FireStoreUtils.updateUser: Response status = ${res.statusCode}");
      print("FireStoreUtils.updateUser: Response body = ${res.body}");
      
      if (ApiService().isSuccess(res)) {
        final updatedUser = UserModel.fromJson(ApiService().parseResponse(res));
        Constant.userModel = updatedUser;
        print("FireStoreUtils.updateUser: Success! User updated.");
        return true;
      }
      
      log("FireStoreUtils.updateUser: Failed with status ${res.statusCode}: ${res.body}");
      return false;
    } catch (e, stackTrace) {
      log("Failed to update user: $e");
      log("Stack trace: $stackTrace");
      return false;
    }
  }

  static Future<void> updateFcmTokenIfChanged({
    required String userId,
    required String? token,
  }) async {
    if (userId.isEmpty || token == null || token.isEmpty) return;
    try {
      if (Constant.userModel?.fcmToken == token) return;
      final res = await ApiService().patch(ApiConfig.userMe, {'fcmToken': token});
      if (ApiService().isSuccess(res) && Constant.userModel?.id == userId) {
        Constant.userModel!.fcmToken = token;
      }
    } catch (e) {
      log('updateFcmTokenIfChanged: $e');
    }
  }

  static Future<List<OnBoardingModel>> getOnBoardingList() async {
    final List<OnBoardingModel> onBoardingModel = [];
    try {
      final res = await ApiService().get('/catalog/on-boarding', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            onBoardingModel.add(OnBoardingModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('getOnBoardingList error: $e');
    }
    return onBoardingModel;
  }

  static Future<List<VendorModel>> getVendors() async {
    final List<VendorModel> vendorList = [];
    try {
      final userLat = Constant.selectedLocation.location?.latitude;
      final userLng = Constant.selectedLocation.location?.longitude;
      final query = <String, String>{
        'latitude': (userLat != null && userLng != null && (userLat != 0 || userLng != 0))
            ? userLat.toString()
            : '28.5816',
        'longitude': (userLat != null && userLng != null && (userLat != 0 || userLng != 0))
            ? userLng.toString()
            : '77.4388',
        'radiusKm': '100',
      };
      final res = await ApiService().get(ApiConfig.vendorNearby, queryParams: query, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            try {
              vendorList.add(VendorModel.fromJson(Map<String, dynamic>.from(item)));
            } catch (e) {
              debugPrint('FireStoreUtils.getVendors Parse error $e');
            }
          }
        }
      }
    } catch (e) {
      log('getVendors error: $e');
    }
    return vendorList;
  }

  static Future<bool?> setWalletTransaction(
      WalletTransactionModel walletTransactionModel) async {
    log("setWalletTransaction: wallet mutations are handled server-side.");
    return false;
  }

  static final List<StreamSubscription> _settingsLiveSubs = [];

  static void _applyCustomerSettingsDocs(
      Map<String, Map<String, dynamic>?> docs) {
    final restaurant = docs['restaurant'];
    if (restaurant != null) {
      Constant.isSubscriptionModelApplied = restaurant['subscription_model'];
      Constant.packagingChargeEnable = restaurant['packagingChargeEnable'];
    }
    final nearby = docs['RestaurantNearBy'];
    if (nearby != null) {
      Constant.radius = nearby['radios'];
      Constant.driverRadios = nearby['driverRadios'];
      Constant.distanceType = nearby['distanceType'];
    }
    final global = docs['globalSettings'];
    if (global != null) {
      Constant.defaultCountryCode = global['defaultCountryCode'] ?? '';
      Constant.isEnableAdsFeature = global['isEnableAdsFeature'] ?? false;
      Constant.isSelfDeliveryFeature = global['isSelfDelivery'] ?? false;
      final color = global['app_customer_color']?.toString();
      if (color != null && color.isNotEmpty) {
        AppThemeData.primary300 =
            Color(int.parse(color.replaceFirst("#", "0xff")));
      }
      Constant.taxScope = global['taxScope'] ?? "";
    }
    final dinein = docs['DineinForRestaurant'];
    if (dinein != null) {
      Constant.isDineInEnable = dinein['isEnabled'];
      Constant.isEnabledForCustomer = dinein['isEnabledForCustomer'] ?? false;
    }
    final mapKey = docs['googleMapKey'];
    if (mapKey != null) {
      Constant.mapAPIKey = mapKey['key'];
      Constant.placeHolderImage = mapKey['placeHolderImage'];
    }
    final theme = docs['home_page_theme'];
    if (theme != null) {
      Constant.theme = theme['theme'];
    }
    final cashback = docs['cashbackOffer'];
    if (cashback != null) {
      Constant.isCashbackActive = cashback['isEnable'] ?? false;
    }
    final driverNear = docs['DriverNearBy'];
    if (driverNear != null) {
      Constant.selectedMapType = driverNear['selectedMapType'];
      Constant.mapType = driverNear['mapType'];
    }
    final privacy = docs['privacyPolicy'];
    if (privacy != null) {
      Constant.privacyPolicy = privacy['privacy_policy'];
    }
    final terms = docs['termsAndConditions'];
    if (terms != null) {
      Constant.termsAndConditions = terms['termsAndConditions'];
    }
    final wallet = docs['walletSettings'];
    if (wallet != null) {
      Constant.walletSetting = wallet['isEnabled'];
    }
    final version = docs['Version'];
    if (version != null) {
      Constant.googlePlayLink = version['googlePlayLink'] ?? '';
      Constant.appStoreLink = version['appStoreLink'] ?? '';
      Constant.appVersion = version['app_version'] ?? '';
      Constant.websiteUrl = version['websiteUrl'] ?? '';
    }
    final story = docs['story'];
    if (story != null) {
      Constant.storyEnable = story['isEnabled'] ?? false;
    }
    final adminSettings = docs['adminSettings'];
    if (adminSettings != null) {
      Constant.platformFeeModel = PlatformFeeModel.fromJson(adminSettings);
    }
    final referral = docs['referral_amount'];
    if (referral != null) {
      Constant.referralAmount = '${referral['referralAmount'] ?? '0.0'}';
    }
    final placeholder = docs['placeHolderImage'];
    if (placeholder != null) {
      Constant.placeholderImage = placeholder['image'] ?? '';
    }
    final email = docs['emailSetting'];
    if (email != null) {
      Constant.mailSettings = MailSettings.fromJson(email);
    }
    final special = docs['specialDiscountOffer'];
    if (special != null) {
      Constant.specialDiscountOffer = special['isEnable'] ?? false;
    }
    final adminCommission = docs['AdminCommission'];
    if (adminCommission != null) {
      Constant.adminCommission = AdminCommission.fromJson(adminCommission);
    }
    final notif = docs['notification_setting'];
    if (notif != null) {
      Constant.senderId = notif['projectId'];
      Constant.jsonNotificationFileURL = notif['serviceJson'];
    }
    final localisation = docs['localisationSettings'];
    if (localisation != null) {
      Constant.apiKeyOfDeepl = localisation['apiKeyOfDeepl'] ?? '';
      Constant.localisationType = localisation['localisationType'] ?? '';
    }
  }

  static void _attachCustomerLiveSettings() {
    for (final sub in _settingsLiveSubs) {
      sub.cancel();
    }
    _settingsLiveSubs.clear();
  }

  static Future<void> getSettings() async {
    try {
      final prefsHit = await SettingsApi.getBundle();
      SettingsBundleResult? bundle = prefsHit;
      if (bundle == null || bundle.docs.isEmpty) {
        bundle = await SettingsApi.raceBundle(
          firestoreLoader: _fetchCustomerSettingsDocs,
        );
      }
      if (bundle != null && bundle.docs.isNotEmpty) {
        _applyCustomerSettingsDocs(bundle.docs);
        SettingsApi.markApplied(bundle);
      }

      // ignore: unawaited_futures
      SettingsApi.refreshInBackground(
        onFresh: (fresh) {
          _applyCustomerSettingsDocs(fresh.docs);
          SettingsApi.markApplied(fresh);
        },
      );

      // INR currency: fail-safe default; warm currencies family for next launch.
      Constant.currencyModel ??= Constant.inrCurrency;
      Constant.currencyModel!.symbol = "₹";
      Constant.currencyModel!.code = "INR";
      Constant.currencyModel!.name = "Indian Rupee";
      Constant.currencyModel!.symbolAtRight = false;
      Constant.currencyModel!.decimalDigits = Constant.amountDecimalDigits;
      CatalogApi.warmFamilyInBackground('currencies');

      // Live settings deferred — see ensureCustomerLiveSettingsAttached().
    } catch (e) {
      log(e.toString());
    }
  }

  static Future<Map<String, Map<String, dynamic>?>>
      _fetchCustomerSettingsDocs() async {
    final docs = <String, Map<String, dynamic>?>{};
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        for (final entry in data.entries) {
          if (entry.value is Map) {
            docs[entry.key] = Map<String, dynamic>.from(entry.value as Map);
          }
        }
      }
    } catch (e) {
      log('_fetchCustomerSettingsDocs error: $e');
    }
    return docs;
  }

  static bool _customerLiveSettingsAttached = false;

  /// Call after first home/dashboard frame to avoid duplicate boot reads.
  static void ensureCustomerLiveSettingsAttached() {
    if (_customerLiveSettingsAttached) return;
    _customerLiveSettingsAttached = true;
    _attachCustomerLiveSettings();
  }

  static Future<bool?> checkReferralCodeValidOrNot(String referralCode) async {
    try {
      final res = await ApiService().get(
        '/referrals/check',
        queryParams: {'referralCode': referralCode},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        return data['valid'] == true || data['exists'] == true;
      }
    } catch (e, s) {
      log('checkReferralCodeValidOrNot $e $s');
    }
    return false;
  }

  static Future<ReferralModel?> getReferralUserByCode(
      String referralCode) async {
    try {
      final res = await ApiService().get(
        '/referrals/check',
        queryParams: {'referralCode': referralCode},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final ref = data['referral'] ?? data['data'];
        if (ref is Map) {
          return ReferralModel.fromJson(Map<String, dynamic>.from(ref));
        }
      }
    } catch (e, s) {
      log('getReferralUserByCode $e $s');
    }
    return null;
  }

  static Future<String?> referralAdd(ReferralModel ratingModel) async {
    try {
      await ApiService().post('/referrals', ratingModel.toJson());
    } catch (e, s) {
      log('referralAdd $e $s');
    }
    return null;
  }

  static Future<List<ZoneModel>?> getZone() async {
    final mem = await FirestoreReadCache.getZones();
    if (mem != null) return mem;

    final List<ZoneModel> zoneList = [];
    try {
      final res = await ApiService().get(ApiConfig.zones, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            if (map['publish'] != false) {
              zoneList.add(ZoneModel.fromJson(map));
            }
          }
        }
      }
    } catch (e) {
      log('getZone error: $e');
    }
    FirestoreReadCache.putZones(zoneList);
    return zoneList;
  }

  static Future<List<WalletTransactionModel>?> getWalletTransaction() async {
    final List<WalletTransactionModel> walletTransactionList = [];
    try {
      final res = await ApiService().get(ApiConfig.wallet);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final items = (data['items'] as List?) ?? [];
        for (final raw in items) {
          if (raw is Map) {
            final map = Map<String, dynamic>.from(raw);
            map['user_id'] ??= map['userId'];
            map['isTopUp'] ??= map['isTopup'];
            map['order_id'] ??= map['orderId'];
            map['payment_method'] ??= map['paymentMethod'];
            map['payment_status'] ??= map['paymentStatus'];
            final rawDate = map['date'] ?? map['createdAt'];
            if (rawDate is String) {
              final dt = DateTime.tryParse(rawDate);
              map['date'] = dt != null ? Timestamp.fromDate(dt) : null;
            }
            walletTransactionList.add(WalletTransactionModel.fromJson(map));
          }
        }
      }
    } catch (e) {
      log("getWalletTransaction error: $e");
    }
    return walletTransactionList;
  }

  static Future getPaymentSettingsData() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (!ApiService().isSuccess(res)) return;
      final data = ApiService().parseResponse(res);

      Future<void> saveIfMap<T>(
        String key,
        String prefKey,
        T Function(Map<String, dynamic>) fromJson,
        Map<String, dynamic> Function(T) toJson,
      ) async {
        final raw = data[key];
        if (raw is Map) {
          final model = fromJson(Map<String, dynamic>.from(raw));
          await Preferences.setString(prefKey, jsonEncode(toJson(model)));
        }
      }

      await Future.wait([
        saveIfMap('payFastSettings', Preferences.payFastSettings, PayFastModel.fromJson, (m) => m.toJson()),
        saveIfMap('MercadoPago', Preferences.mercadoPago, MercadoPagoModel.fromJson, (m) => m.toJson()),
        saveIfMap('paypalSettings', Preferences.paypalSettings, PayPalModel.fromJson, (m) => m.toJson()),
        saveIfMap('stripeSettings', Preferences.stripeSettings, StripeModel.fromJson, (m) => m.toJson()),
        saveIfMap('flutterWave', Preferences.flutterWave, FlutterWaveModel.fromJson, (m) => m.toJson()),
        saveIfMap('payStack', Preferences.payStack, PayStackModel.fromJson, (m) => m.toJson()),
        saveIfMap('PaytmSettings', Preferences.paytmSettings, PaytmModel.fromJson, (m) => m.toJson()),
        saveIfMap('walletSettings', Preferences.walletSettings, WalletSettingModel.fromJson, (m) => m.toJson()),
        saveIfMap('razorpaySettings', Preferences.razorpaySettings, RazorPayModel.fromJson, (m) => m.toJson()),
        saveIfMap('CODSettings', Preferences.codSettings, CodSettingModel.fromJson, (m) => m.toJson()),
        saveIfMap('midtrans_settings', Preferences.midTransSettings, MidTrans.fromJson, (m) => m.toJson()),
        saveIfMap('orange_money_settings', Preferences.orangeMoneySettings, OrangeMoney.fromJson, (m) => m.toJson()),
        saveIfMap('xendit_settings', Preferences.xenditSettings, Xendit.fromJson, (m) => m.toJson()),
        saveIfMap('mtnMomo_settings', Preferences.mtnMomoSettings, MtnMomo.fromJson, (m) => m.toJson()),
        saveIfMap('phonepay_settings', Preferences.phonePaySettings, PhonePe.fromJson, (m) => m.toJson()),
        saveIfMap('foloosi_settings', Preferences.foloosiSettings, Foloosi.fromJson, (m) => m.toJson()),
        saveIfMap('cashfree_settings', Preferences.cashFreeSettings, Cashfree.fromJson, (m) => m.toJson()),
        saveIfMap('paymongo_settings', Preferences.payMongoSettings, PayMongo.fromJson, (m) => m.toJson()),
        saveIfMap('instamojo_settings', Preferences.instamojoSettings, Instamojo.fromJson, (m) => m.toJson()),
      ]);
    } catch (e) {
      log('getPaymentSettingsData error: $e');
    }
  }

  static Future<VendorModel?> getVendorById(String vendorId) async {
    return FirestoreReadCache.getVendorById(vendorId);
  }

  /// Uncached vendor document fetch used by [FirestoreReadCache].
  static Future<VendorModel?> fetchVendorByIdRaw(String vendorId) async {
    try {
      final res = await ApiService().get(ApiConfig.vendorDetail(vendorId), needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return VendorModel.fromJson(ApiService().parseResponse(res));
      }
      return null;
    } catch (e, s) {
      log('FireStoreUtils.fetchVendorByIdRaw $e $s');
      return null;
    }
  }

  static StreamController<List<VendorModel>>? getNearestVendorController;

  /// One-shot zone vendors + client radius filter (fast first paint).
  static Future<List<VendorModel>> getNearestRestaurantsOnce({
    bool? isDining,
    String? categoryId,
  }) async {
    final List<VendorModel> vendorList = [];
    try {
      final query = <String, String>{};
      final userLat = Constant.selectedLocation.location?.latitude;
      final userLng = Constant.selectedLocation.location?.longitude;
      if (userLat != null && userLng != null && (userLat != 0 || userLng != 0)) {
        query['latitude'] = userLat.toString();
        query['longitude'] = userLng.toString();
      } else {
        // Fallback coordinates (Greater Noida) when user hasn't picked a location yet
        query['latitude'] = '28.5816';
        query['longitude'] = '77.4388';
      }
      query['radiusKm'] = '50';
      if (isDining == true) {
        query['dineIn'] = 'true';
      }
      if (categoryId != null && categoryId.isNotEmpty) {
        query['categoryId'] = categoryId;
      }

      final res = await ApiService().get(
        ApiConfig.vendorNearby,
        queryParams: query,
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            try {
              vendorList.add(VendorModel.fromJson(Map<String, dynamic>.from(item)));
            } catch (e) {
              log('getNearestRestaurantsOnce parse error: $e');
            }
          }
        }
      }
    } catch (e) {
      log('getNearestRestaurantsOnce: $e');
    }
    return filterActiveVendors(vendorList);
  }

  /// In-memory cache of vendor owner (`users/{author}.active`).
  static final Map<String, bool> _authorActiveCache = <String, bool>{};

  /// Returns true when the restaurant owner account is enabled in admin.
  /// Prefer denormalized [VendorModel.active]; fall back to users/{author}.active.
  static Future<bool> isVendorOwnerActive(VendorModel vendor) async {
    if (vendor.active == false) return false;
    if (vendor.active == true) return true;
    final authorId = vendor.author?.toString() ?? '';
    if (authorId.isEmpty) return false;
    if (_authorActiveCache.containsKey(authorId)) {
      return _authorActiveCache[authorId] == true;
    }
    try {
      final user = await getUserProfile(authorId);
      final active = user?.active == true;
      _authorActiveCache[authorId] = active;
      return active;
    } catch (e) {
      log('isVendorOwnerActive: $e');
      return false;
    }
  }

  /// Keeps only restaurants whose vendor owner is active.
  static Future<List<VendorModel>> filterActiveVendors(
      List<VendorModel> vendors) async {
    if (vendors.isEmpty) return vendors;

    final List<VendorModel> kept = [];
    final List<VendorModel> needLookup = [];
    for (final vendor in vendors) {
      if (vendor.active == false) continue;
      if (vendor.active == true) {
        kept.add(vendor);
      } else {
        needLookup.add(vendor);
      }
    }

    if (needLookup.isEmpty) return kept;

    final authorIds = needLookup
        .map((v) => v.author?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final missing =
        authorIds.where((id) => !_authorActiveCache.containsKey(id)).toList();

    for (final id in missing) {
      try {
        final user = await getUserProfile(id);
        _authorActiveCache[id] = user?.active == true;
      } catch (e) {
        log('filterActiveVendors lookup: $e');
        _authorActiveCache[id] = false;
      }
    }

    for (final vendor in needLookup) {
      final authorId = vendor.author?.toString() ?? '';
      if (authorId.isNotEmpty && _authorActiveCache[authorId] == true) {
        kept.add(vendor);
      }
    }
    return kept;
  }

  static StreamSubscription? _nearestRestaurantGeoSub;

  static Stream<List<VendorModel>> getAllNearestRestaurant(
      {bool? isDining}) async* {
    try {
      await getNearestVendorController?.close();
      getNearestVendorController =
          StreamController<List<VendorModel>>.broadcast();
      final activeVendors = await getNearestRestaurantsOnce(isDining: isDining);
      yield List<VendorModel>.from(activeVendors);
      yield* getNearestVendorController!.stream;
    } catch (e) {
      log('getAllNearestRestaurant error: $e');
    }
  }

  static Future<void> cancelNearestRestaurantListeners() async {
    await _nearestRestaurantGeoSub?.cancel();
    _nearestRestaurantGeoSub = null;
    await getNearestVendorController?.close();
    getNearestVendorController = null;
  }

  static StreamController<List<VendorModel>>?
      getNearestVendorByCategoryController;

  static Stream<List<VendorModel>> getAllNearestRestaurantByCategoryId(
      {bool? isDining, required String categoryId}) async* {
    try {
      await getNearestVendorByCategoryController?.close();
      getNearestVendorByCategoryController =
          StreamController<List<VendorModel>>.broadcast();
      final filtered = await getNearestRestaurantsOnce(
        isDining: isDining,
        categoryId: categoryId,
      );
      yield List<VendorModel>.from(filtered);
      yield* getNearestVendorByCategoryController!.stream;
    } catch (e) {
      log('getAllNearestRestaurantByCategoryId error: $e');
    }
  }

  static Future<List<StoryModel>> getStory() async {
    List<StoryModel> storyList = [];
    try {
      final res = await ApiService().get('/stories', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            storyList.add(StoryModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (error) {
      log('getStory error: $error');
    }
    return storyList;
  }

  static Future<List<CouponModel>> getHomeCoupon() async {
    final List<CouponModel> list = [];
    try {
      final res = await ApiService().get(ApiConfig.coupons, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            list.add(CouponModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('getHomeCoupon error: $e');
    }
    return list;
  }

  static Future<List<VendorCategoryModel>> getHomeVendorCategory() async {
    final mem = await FirestoreReadCache.getHomeCategories();
    if (mem != null && mem.isNotEmpty) return mem;

    final List<VendorCategoryModel> list = [];
    final List<VendorCategoryModel> allPublished = [];
    try {
      final res = await ApiService().get('/catalog/vendor-categories', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            if (map['publish'] != false) {
              final model = VendorCategoryModel.fromJson(map);
              allPublished.add(model);
              if (map['showInHomepage'] == true || map['show_in_homepage'] == true) {
                list.add(model);
              }
            }
          }
        }
        if (list.isEmpty) {
          list.addAll(allPublished);
        }
      }
    } catch (e) {
      log('getHomeVendorCategory error: $e');
    }
    if (list.isNotEmpty) {
      FirestoreReadCache.putHomeCategories(list);
    }
    return list;
  }

  static Future<List<VendorCategoryModel>> getVendorCategory() async {
    final List<VendorCategoryModel> list = [];
    try {
      final res = await ApiService().get('/catalog/vendor-categories', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            if (map['publish'] != false) {
              list.add(VendorCategoryModel.fromJson(map));
            }
          }
        }
      }
    } catch (e) {
      log('getVendorCategory error: $e');
    }
    return list;
  }

  static Future<List<BannerModel>> getHomeTopBanner() async {
    final mem = await FirestoreReadCache.getTopBanners();
    if (mem != null) return mem;

    final List<BannerModel> bannerList = [];
    try {
      final res = await ApiService().get(ApiConfig.banners, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            if (map['isPublished'] != false && map['is_publish'] != false && (map['position'] == null || map['position'] == 'top')) {
              bannerList.add(BannerModel.fromJson(map));
            }
          }
        }
      }
    } catch (e) {
      log('getHomeTopBanner error: $e');
    }
    FirestoreReadCache.putTopBanners(bannerList);
    return bannerList;
  }

  static Future<List<BannerModel>> getHomeBottomBanner() async {
    final mem = await FirestoreReadCache.getMiddleBanners();
    if (mem != null) return mem;

    final List<BannerModel> bannerList = [];
    try {
      final res = await ApiService().get(ApiConfig.banners, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            if (map['isPublished'] != false && map['is_publish'] != false && map['position'] == 'middle') {
              bannerList.add(BannerModel.fromJson(map));
            }
          }
        }
      }
    } catch (e) {
      log('getHomeBottomBanner error: $e');
    }
    FirestoreReadCache.putMiddleBanners(bannerList);
    return bannerList;
  }

  static Future<List<FavouriteModel>> getFavouriteRestaurant() async {
    final List<FavouriteModel> favouriteList = [];
    try {
      final res = await ApiService().get(ApiConfig.favorites);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final vendors = (data['vendors'] as List?) ?? [];
        final uid = getCurrentUid();
        for (final v in vendors) {
          if (v is Map) {
            favouriteList.add(FavouriteModel(
              restaurantId: v['id']?.toString(),
              userId: uid,
            ));
          }
        }
      }
    } catch (e) {
      log("getFavouriteRestaurant error: $e");
    }
    return favouriteList;
  }

  static Future<List<FavouriteItemModel>> getFavouriteItem() async {
    final List<FavouriteItemModel> favouriteList = [];
    try {
      final res = await ApiService().get(ApiConfig.favorites);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final products = (data['products'] as List?) ?? [];
        final uid = getCurrentUid();
        for (final p in products) {
          if (p is Map) {
            favouriteList.add(FavouriteItemModel(
              productId: p['id']?.toString(),
              storeId: p['vendorID']?.toString() ?? p['vendorId']?.toString(),
              userId: uid,
            ));
          }
        }
      }
    } catch (e) {
      log("getFavouriteItem error: $e");
    }
    return favouriteList;
  }

  static Future removeFavouriteRestaurant(FavouriteModel favouriteModel) async {
    final id = favouriteModel.restaurantId;
    if (id == null || id.isEmpty) return;
    await ApiService().delete(ApiConfig.favoriteVendorById(id));
  }

  static Future<void> setFavouriteRestaurant(
      FavouriteModel favouriteModel) async {
    final id = favouriteModel.restaurantId;
    if (id == null || id.isEmpty) return;
    await ApiService().put(ApiConfig.favoriteVendorById(id), {});
  }

  static Future<void> removeFavouriteItem(
      FavouriteItemModel favouriteModel) async {
    final id = favouriteModel.productId;
    if (id == null || id.isEmpty) return;
    await ApiService().delete(ApiConfig.favoriteProductById(id));
  }

  static Future<void> setFavouriteItem(
      FavouriteItemModel favouriteModel) async {
    final id = favouriteModel.productId;
    if (id == null || id.isEmpty) return;
    await ApiService().put(ApiConfig.favoriteProductById(id), {});
  }

  /// Cached menu fetch (memory → disk → Firestore) with in-flight dedupe.
  /// Pass [menuVersion] from the already-loaded vendor document when available.
  static Future<List<ProductModel>> getProductByVendorId(
    String vendorId, {
    int? menuVersion,
    bool forceRefresh = false,
  }) {
    return MenuCacheRepository.instance.getMenu(
      vendorId,
      menuVersion: menuVersion,
      forceRefresh: forceRefresh,
    );
  }

  static Future<VendorCategoryModel?> getVendorCategoryById(
      String categoryId) async {
    return FirestoreReadCache.getCategoryById(categoryId);
  }

  static Future<VendorCategoryModel?> fetchVendorCategoryByIdRaw(
      String categoryId) async {
    try {
      final res = await ApiService().get('/catalog/vendor-categories/$categoryId', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return VendorCategoryModel.fromJson(ApiService().parseResponse(res));
      }
      return null;
    } catch (e, s) {
      log('FireStoreUtils.fetchVendorCategoryByIdRaw $e $s');
      return null;
    }
  }

  static Future<ProductModel?> getProductById(String productId) async {
    try {
      final res = await ApiService().get(ApiConfig.productDetail(productId), needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return ProductModel.fromJson(ApiService().parseResponse(res));
      }
      return null;
    } catch (e, s) {
      log('FireStoreUtils.getProductById $e $s');
      return null;
    }
  }

  static Future<List<CouponModel>> getOfferByVendorId(String vendorId) async {
    final List<CouponModel> couponList = [];
    try {
      final res = await ApiService().get(
        ApiConfig.coupons,
        queryParams: {'vendorId': vendorId},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            couponList.add(CouponModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('getOfferByVendorId error: $e');
    }
    return couponList;
  }

  static Future<List<AttributesModel>?> getAttributes() async {
    return FirestoreReadCache.getAttributes();
  }

  static Future<List<AttributesModel>?> fetchAttributesRaw() async {
    final List<AttributesModel> attributeList = [];
    try {
      final res = await ApiService().get('/catalog/vendor-attributes', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            attributeList.add(AttributesModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('fetchAttributesRaw error: $e');
    }
    return attributeList;
  }

  static Future<DeliveryCharge?> getDeliveryCharge() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final raw = data['DeliveryCharge'];
        if (raw is Map) {
          return DeliveryCharge.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } catch (e, s) {
      log('getDeliveryCharge $e $s');
    }
    return null;
  }

  static Future<FreeDeliveryByAdminModel?> getFreeDeliveryByAdminData() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final raw = data['freeDelivery'] ?? data['freeDeliveryFeature'];
        if (raw is Map) {
          return FreeDeliveryByAdminModel.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } catch (e, s) {
      log('getFreeDeliveryByAdminData $e $s');
    }
    return null;
  }

  static Future<List<TaxModel>?> getTaxList() async {
    String? country;
    try {
      if (Constant.selectedLocation.location?.latitude != null &&
          Constant.selectedLocation.location?.longitude != null) {
        final placeMarks = await placemarkFromCoordinates(
          Constant.selectedLocation.location!.latitude!,
          Constant.selectedLocation.location!.longitude!,
        );
        country = placeMarks.isNotEmpty ? placeMarks.first.country : null;
      }
    } catch (e) {
      log('getTaxList geocode: $e');
    }

    final cached = await CatalogApi.getFamilyPreferCache('tax');
    if (cached != null) {
      var taxList = cached.map((e) => TaxModel.fromJson(e)).toList();
      if (country != null && country.isNotEmpty) {
        taxList = taxList
            .where((t) =>
                t.country == null ||
                t.country!.isEmpty ||
                t.country == country)
            .toList();
      }
      return taxList;
    }

    List<TaxModel> taxList = [];
    try {
      final res = await ApiService().get(
        ApiConfig.taxes,
        queryParams: country != null && country.isNotEmpty ? {'country': country} : null,
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            taxList.add(TaxModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (error) {
      log('getTaxList error: $error');
    }
    // ignore: unawaited_futures
    CatalogApi.writeDisk(
      'tax',
      taxList.map((e) => e.toJson()).toList(),
    );
    CatalogApi.warmFamilyInBackground('tax');
    return taxList;
  }

  static Future<List<CouponModel>> getAllVendorPublicCoupons(
      String vendorId) async {
    List<CouponModel> coupon = [];
    try {
      final res = await ApiService().get(
        ApiConfig.coupons,
        queryParams: {'vendorId': vendorId, 'isPublic': 'true'},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            coupon.add(CouponModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (error) {
      log('getAllVendorPublicCoupons error: $error');
    }
    return coupon;
  }

  static Future<List<CouponModel>> getAllVendorCoupons(String vendorId) async {
    List<CouponModel> coupon = [];
    try {
      final res = await ApiService().get(
        ApiConfig.coupons,
        queryParams: {'vendorId': vendorId},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            coupon.add(CouponModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (error) {
      log('getAllVendorCoupons error: $error');
    }
    return coupon;
  }

  /// Customer-readable reason the last [setOrder] call was refused (null when it succeeded).
  static String? lastOrderError;

  static Future<bool?> setOrder(OrderModel orderModel) async {
    lastOrderError = null;
    try {
      final res = await ApiService().post(ApiConfig.orders, orderModel.toJson());
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['id'] != null) {
          orderModel.id = data['id'].toString();
        }
        return true;
      }
      lastOrderError = _orderErrorText(ApiService().getErrorMessage(res), res.body);
      return false;
    } catch (e) {
      log("setOrder error: $e");
      lastOrderError = "Couldn't reach the server. Please check your internet connection and try again.";
      return false;
    }
  }

  /// Turns the backend's rejection reason into text a customer can act on.
  static String _orderErrorText(String message, String body) {
    final m = message.toLowerCase();
    if (m.contains('closed')) return "The restaurant is closed at the moment. Please try placing your order later.";
    if (m.contains('not available')) return "This restaurant is not available right now.";
    if (m.contains('too many requests')) return "Too many attempts. Please wait a minute and try again.";
    if (m == 'validation failed') {
      try {
        final errors = jsonDecode(body)['errors'];
        if (errors is List && errors.isNotEmpty) {
          return "Please check your order details (${errors.first['path']}) and try again.";
        }
      } catch (_) {}
      return "Please check your order details and try again.";
    }
    if (m == 'an error occurred' || m == 'internal server error') {
      return "Something went wrong on our side. Please try again in a moment.";
    }
    return message; // e.g. "Insufficient wallet balance", "<item> is out of stock"
  }

  static Future<bool> cancelOrder(String orderId, {String? reason}) async {
    try {
      final api = ApiService();
      final body = <String, dynamic>{
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      };
      final res = await api.post(ApiConfig.cancelOrder(orderId), body);
      return api.isSuccess(res);
    } catch (e) {
      log("cancelOrder error: $e");
      return false;
    }
  }

  static Future<bool?> setCashbackRedeemModel(
      CashbackRedeemModel cashbackRedeemModel) async {
    log("setCashbackRedeemModel: cashback redemption is handled server-side.");
    return false;
  }

  static Future<bool?> setProduct(ProductModel orderModel) async {
    try {
      final res = await ApiService().patch(ApiConfig.productDetail(orderModel.id ?? ''), orderModel.toJson());
      return ApiService().isSuccess(res);
    } catch (error) {
      log("setProduct error: $error");
      return false;
    }
  }

  static Future<bool?> setBookedOrder(DineInBookingModel orderModel) async {
    try {
      final res = await ApiService().post(ApiConfig.dineIn, orderModel.toJson());
      return ApiService().isSuccess(res);
    } catch (error) {
      log("setBookedOrder error: $error");
      return false;
    }
  }

  static const int orderPageSize = 20;
  static int _orderPage = 1;

  /// Paginated customer order history (newest first).
  /// Pass [reset]: true to start from the first page.
  static Future<List<OrderModel>> getAllOrder({bool reset = true}) async {
    final List<OrderModel> list = [];
    if (reset) _orderPage = 1;

    try {
      final res = await ApiService().get(
        ApiConfig.orders,
        queryParams: {'page': '$_orderPage', 'limit': '$orderPageSize'},
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            list.add(OrderModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        if (items.isNotEmpty) _orderPage++;
      }
    } catch (e) {
      log("getAllOrder error: $e");
    }
    return list;
  }

  static Future<List<OrderModel>> getMoreOrders() => getAllOrder(reset: false);

  static Future<OrderModel?> getOrderByOrderId(String orderId) async {
    try {
      final res = await ApiService().get(ApiConfig.orderDetail(orderId));
      if (ApiService().isSuccess(res)) {
        return OrderModel.fromJson(ApiService().parseResponse(res));
      }
      return null;
    } catch (e, s) {
      log('getOrderByOrderId error: $e $s');
      return null;
    }
  }

  static Future<List<DineInBookingModel>> getDineInBooking(
      bool isUpcoming) async {
    List<DineInBookingModel> list = [];
    try {
      final res = await ApiService().get(
        ApiConfig.dineIn,
        queryParams: {'upcoming': isUpcoming.toString()},
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            list.add(DineInBookingModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (error) {
      log('getDineInBooking error: $error');
    }
    return list;
  }

  static Future<ReferralModel?> getReferralUserBy() async {
    try {
      final res = await ApiService().get('/referrals/me');
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final raw = data['referral'] ?? data;
        if (raw is Map && raw['id'] != null) {
          return ReferralModel.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } catch (e, s) {
      log('getReferralUserBy $e $s');
    }
    return null;
  }

  static Future<List<GiftCardsModel>> getGiftCard() async {
    List<GiftCardsModel> giftCardModelList = [];
    try {
      final res = await ApiService().get('/catalog/gift-cards', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            giftCardModelList.add(GiftCardsModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      debugPrint('getGiftCard error: $e');
    }
    return giftCardModelList;
  }

  static Future<bool> placeGiftCardOrder(
      GiftCardsOrderModel giftCardsOrderModel) async {
    try {
      final api = ApiService();
      final res = await api.post(ApiConfig.giftCardPurchase, giftCardsOrderModel.toJson());
      return api.isSuccess(res);
    } catch (e) {
      log('placeGiftCardOrder error: $e');
      return false;
    }
  }

  static Future<GiftCardsOrderModel?> checkRedeemCode(String giftCode, {String? pin}) async {
    try {
      final api = ApiService();
      final res = await api.post(ApiConfig.giftCardRedeem, {
        'code': giftCode,
        if (pin != null) 'pin': pin,
      });
      if (api.isSuccess(res)) {
        final data = api.parseResponse(res);
        final raw = data['giftCard'] ?? data;
        if (raw is Map && raw['id'] != null) {
          return GiftCardsOrderModel.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } catch (e) {
      log('checkRedeemCode error: $e');
    }
    return null;
  }

  static Future<EmailTemplateModel?> getEmailTemplates(String type) async {
    // Backend does not expose GET /email-templates; return null to avoid 404s.
    return null;
  }

  static Future<List<GiftCardsOrderModel>> getGiftHistory() async {
    List<GiftCardsOrderModel> giftCardsOrderList = [];
    try {
      final res = await ApiService().get(ApiConfig.giftCards);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        for (final item in items) {
          if (item is Map) {
            giftCardsOrderList.add(GiftCardsOrderModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('getGiftHistory error: $e');
    }
    return giftCardsOrderList;
  }

  static Future<void> sendTopUpMail(
      {required String amount,
      required String paymentMethod,
      required String tractionId}) async {
    EmailTemplateModel? emailTemplateModel =
        await FireStoreUtils.getEmailTemplates(Constant.walletTopup);
    if (emailTemplateModel == null) return;

    String newString = emailTemplateModel.message.toString();
    newString = newString.replaceAll(
        "{username}",
        Constant.userModel!.firstName.toString() +
            Constant.userModel!.lastName.toString());
    newString = newString.replaceAll(
        "{date}", DateFormat('yyyy-MM-dd').format(Timestamp.now().toDate()));
    newString =
        newString.replaceAll("{amount}", Constant.amountShow(amount: amount));
    newString =
        newString.replaceAll("{paymentmethod}", paymentMethod.toString());
    newString = newString.replaceAll("{transactionid}", tractionId.toString());
    newString = newString.replaceAll(
        "{newwalletbalance}.",
        Constant.amountShow(
            amount: Constant.userModel!.walletAmount.toString()));
    await Constant.sendMail(
        subject: emailTemplateModel.subject,
        isAdmin: emailTemplateModel.isSendToAdmin,
        body: newString,
        recipients: [Constant.userModel!.email]);
  }

  /// Cuisine tags for a vendor — uses menu + category session caches.
  /// Avoids unbounded product + full-category dual scans on every open.
  static Future<List> getVendorCuisines(String id, {int? menuVersion}) async {
    final products = await getProductByVendorId(id, menuVersion: menuVersion);
    final categoryIds = products
        .map((p) => p.categoryID)
        .whereType<String>()
        .where((c) => c.isNotEmpty)
        .toSet();
    if (categoryIds.isEmpty) return [];

    final categories = await FirestoreReadCache.getAllPublishedCategories();
    final tagList = <String>[];
    for (final cat in categories) {
      if (cat.id != null &&
          categoryIds.contains(cat.id) &&
          (cat.title?.isNotEmpty ?? false)) {
        tagList.add(cat.title!);
      }
    }
    return tagList;
  }

  static Future<NotificationModel?> getNotificationContent(String type) async {
    try {
      final res = await ApiService().get(
        '/notifications/templates',
        queryParams: {'type': type},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final raw = data['template'] ?? data;
        if (raw is Map && raw.isNotEmpty) {
          return NotificationModel.fromJson(Map<String, dynamic>.from(raw));
        }
      }
    } catch (e) {
      log('getNotificationContent error: $e');
    }
    return NotificationModel(
        id: "",
        message: "Notification setup is pending",
        subject: "setup notification",
        type: "");
  }

  static Future<bool?> deleteUser() async {
    try {
      final res = await ApiService().delete(ApiConfig.userMe);
      return ApiService().isSuccess(res);
    } catch (e, s) {
      log('deleteUser $e $s');
      return false;
    }
  }

  static Future<bool> deleteAuthUser(String uid) async {
    try {
      final res = await ApiService().delete(ApiConfig.userMe);
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Error deleting user: $e");
      return false;
    }
  }

  static Future<Url> uploadChatImageToFireStorage(
      File image, BuildContext context) async {
    ShowToastDialog.showLoader("Please wait");
    final uniqueID = const Uuid().v4();
    final downloadUrl = await Constant.uploadUserImageToFireStorage(
      image,
      'images',
      '$uniqueID.png',
    );
    ShowToastDialog.closeLoader();
    return Url(mime: 'image/png', url: downloadUrl);
  }

  static Future<ChatVideoContainer?> uploadChatVideoToFireStorage(
      BuildContext context, File video) async {
    try {
      ShowToastDialog.showLoader("Uploading video...");
      final String uniqueID = const Uuid().v4();
      final String videoUrl = await Constant.uploadUserImageToFireStorage(
        video,
        'videos',
        '$uniqueID.mp4',
      );
      ShowToastDialog.showLoader("Generating thumbnail...");
      File thumbnail = await VideoCompress.getFileThumbnail(
        video.path,
        quality: 75,
        position: -1,
      );

      final String thumbnailID = const Uuid().v4();
      final String thumbnailUrl = await Constant.uploadUserImageToFireStorage(
        thumbnail,
        'thumbnails',
        '$thumbnailID.jpg',
      );
      ShowToastDialog.closeLoader();

      return ChatVideoContainer(
          videoUrl: Url(url: videoUrl, mime: 'video/mp4'),
          thumbnailUrl: thumbnailUrl);
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Error: ${e.toString()}");
      return null;
    }
  }

  static Future<String> uploadVideoThumbnailToFireStorage(File file) async {
    final uniqueID = const Uuid().v4();
    return Constant.uploadUserImageToFireStorage(
      file,
      'thumbnails',
      '$uniqueID.png',
    );
  }

  static Future<List<RatingModel>> getVendorReviews(String vendorId) async {
    final List<RatingModel> ratingList = [];
    try {
      final res = await ApiService().get(
        ApiConfig.reviews,
        queryParams: {'vendorId': vendorId},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            ratingList.add(RatingModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('getVendorReviews error: $e');
    }
    return ratingList;
  }

  static Future<RatingModel?> getOrderReviewsByID(
      String orderId, String productID) async {
    try {
      final res = await ApiService().get(
        ApiConfig.reviews,
        queryParams: {'orderId': orderId, 'productId': productID},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        if (items.isNotEmpty && items.first is Map) {
          return RatingModel.fromJson(Map<String, dynamic>.from(items.first));
        }
      }
    } catch (error) {
      log('getOrderReviewsByID error: $error');
    }
    return null;
  }

  static Future<VendorCategoryModel?> getVendorCategoryByCategoryId(
      String categoryId) async {
    return getVendorCategoryById(categoryId);
  }

  static Future<ReviewAttributeModel?> getVendorReviewAttribute(
      String attributeId) async {
    try {
      final res = await ApiService().get('/catalog/review-attributes/$attributeId', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data.isNotEmpty) {
          return ReviewAttributeModel.fromJson(data);
        }
      }
    } catch (e, s) {
      log('getVendorReviewAttribute $e $s');
    }
    return null;
  }

  static Future<bool?> setRatingModel(RatingModel ratingModel) async {
    try {
      final res = await ApiService().post(ApiConfig.reviews, ratingModel.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log("setRatingModel error: $e");
      return false;
    }
  }

  static Future<VendorModel?> updateVendor(VendorModel vendor) async {
    try {
      final res = await ApiService().patch('/vendors/me', vendor.toJson());
      if (ApiService().isSuccess(res)) {
        return vendor;
      }
    } catch (e) {
      log('updateVendor error: $e');
    }
    return vendor;
  }

  static Future<List<AdvertisementModel>> getAllAdvertisement() async {
    final List<AdvertisementModel> advertisementList = [];
    try {
      final res = await ApiService().get('/advertisements', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            final ad = AdvertisementModel.fromJson(Map<String, dynamic>.from(item));
            if (ad.isPaused != true) advertisementList.add(ad);
          }
        }
      }
    } catch (e) {
      log('getAllAdvertisement error: $e');
    }
    return advertisementList;
  }

  static Future<AdvertisementModel> getAdvertisementById(String advId) async {
    try {
      final res = await ApiService().get('/advertisements/$advId', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return AdvertisementModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (error) {
      log('getAdvertisementById error: $error');
    }
    return AdvertisementModel();
  }

  static Future<List<CashbackModel>> getAllCashbak() async {
    final List<CashbackModel> cashbackList = [];
    try {
      final res = await ApiService().get(ApiConfig.cashbacks);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        for (final item in items) {
          if (item is Map) {
            cashbackList.add(CashbackModel.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
    } catch (e) {
      log('getAllCashbak error: $e');
    }
    return cashbackList;
  }

  static Future<List<CashbackRedeemModel>> getRedeemedCashbacks(
      String cashbackId) async {
    List<CashbackRedeemModel> redeemedDocs = [];
    try {
      final res = await ApiService().get(
        '${ApiConfig.cashbacks}/redeemed',
        queryParams: {'cashbackId': cashbackId},
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? []) as List : []);
        redeemedDocs = items
            .whereType<Map>()
            .map((e) => CashbackRedeemModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (error, stackTrace) {
      log('Error fetching redeemed cashback data: $error',
          stackTrace: stackTrace);
    }
    return redeemedDocs;
  }

  static Future<List<CashbackModel>> getCashbackList() async {
    final all = await getAllCashbak();
    final now = DateTime.now();
    final uid = FireStoreUtils.getCurrentUid();
    return all.where((c) {
      if (c.isEnabled != true) return false;
      if (c.startDate != null && c.startDate!.toDate().isAfter(now)) return false;
      if (c.endDate != null && c.endDate!.toDate().isBefore(now)) return false;
      if (c.customerIds != null && !c.customerIds!.contains(uid)) return false;
      return true;
    }).toList();
  }

  static StreamSubscription? adminChatSeenSubscription;

  static void setSeen() {
    final currentUserId = FireStoreUtils.getCurrentUid();
    if (currentUserId.isNotEmpty) {
      ApiService().post(ApiConfig.chatSeenById(currentUserId), {}).then((_) {}, onError: (_) {});
    }
  }

  static void stopSeenListener() {
    adminChatSeenSubscription?.cancel();
    adminChatSeenSubscription = null;
  }

  static StreamSubscription? orderChatSeenSubscription;

  static void setSeenChatForOrder({required String orderId}) {
    if (orderId.isNotEmpty) {
      ApiService().post(ApiConfig.chatSeenById(orderId), {}).then((_) {}, onError: (_) {});
    }
  }

  static void stopSeenForOrderListener() {
    orderChatSeenSubscription?.cancel();
    orderChatSeenSubscription = null;
  }

  static Future<ConversationModel> addChat(
      ConversationModel conversationModel) async {
    final docId = (conversationModel.receiverId?.contains('admin') == false)
        ? (conversationModel.orderId ?? '')
        : (conversationModel.senderId ?? '');
    if (docId.isNotEmpty) {
      await ApiService().post(ApiConfig.chatMessagesById(docId), conversationModel.toJson());
    }
    return conversationModel;
  }

  static Future<InboxModel> addInbox(InboxModel inboxModel) async {
    await ApiService().post(ApiConfig.chatThreads, inboxModel.toJson());
    return inboxModel;
  }

  static Future<String?> isAddressLocationInVendorZone({
    required double latitude,
    required double longitude,
    required VendorModel vendor,
  }) async {
    final zones = await FireStoreUtils.getZone();
    if (zones == null || zones.isEmpty) return null;

    final currentPoint = LatLng(latitude, longitude);

    for (final zone in zones) {
      if (zone.area == null) continue;

      final isInside = Constant.isPointInPolygon(currentPoint, zone.area!);

      if (isInside && vendor.zoneId == zone.id) {
        return vendor.zoneId;
      }
    }

    return null;
  }

  static Future<bool?> getNearbyVendor({
    required double latitude,
    required double longitude,
    required VendorModel vendor,
  }) async {
    String? zoneIdData = await isAddressLocationInVendorZone(
        latitude: latitude, longitude: longitude, vendor: vendor);
    if (zoneIdData == null) {
      return false;
    }
    final vLat = vendor.latitude;
    final vLng = vendor.longitude;
    if (vLat == null || vLng == null) return false;
    final radiusKm = double.tryParse(Constant.radius) ?? 10.0;
    final distStr = Constant.getDistance(
      lat1: latitude.toString(),
      lng1: longitude.toString(),
      lat2: vLat.toString(),
      lng2: vLng.toString(),
    );
    final dist = double.tryParse(distStr) ?? double.infinity;
    return dist <= radiusKm;
  }
}
