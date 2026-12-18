import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:math';
import 'dart:ui' as ui;

import 'package:customer/services/api_config.dart';
import 'package:customer/utils/timestamp.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/models/admin_commission.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/models/coupon_model.dart';
import 'package:customer/models/currency_model.dart';
import 'package:customer/models/email_template_model.dart';
import 'package:customer/models/free_delivery_model.dart';
import 'package:customer/models/language_model.dart';
import 'package:customer/models/mail_setting.dart';
import 'package:customer/models/order_model.dart';
import 'package:customer/models/platform_fee_model.dart';
import 'package:customer/models/tax_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/models/vendor_model.dart';
import 'package:customer/models/zone_model.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/preferences.dart';
import 'package:customer/widget/permission_dialog.dart';
import 'package:customer/widget/place_picker/selected_location_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:customer/widget/translated_text.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

RxList<CartProductModel> cartItem = <CartProductModel>[].obs;

class Constant {
  static String userRoleDriver = 'driver';
  static String userRoleCustomer = 'customer';
  static String userRoleVendor = 'vendor';

  /// When false, customers cannot chat or call restaurants (order details, inbox, dine-in).
  static const bool enableRestaurantCustomerChatCall = false;

  static ShippingAddress selectedLocation = ShippingAddress();
  static UserModel? userModel;
  static const globalUrl = "https://admin.tangzo.in/";

  static bool isZoneAvailable = false;
  static ZoneModel? selectedZone;

  static String theme = "theme_1";
  static String mapAPIKey = "AIzaSyCJpkzNIEmPoiOUTc76RB-AwhCk06GN2JU";
  static String placeHolderImage = "";

  static String senderId = '728732933030';
  static String jsonNotificationFileURL = '';

  /// Phase 4: customer live tracking reads driver GPS from Redis via Cloud Functions.
  /// Order status stays on Firestore. Set false to use legacy users.location snapshots.
  static bool useRedisDriverTracking = true;

  static bool isCashbackActive = false;
  static String defaultCountryCode = '';

  static String radius = "50";
  static String driverRadios = "50";
  static String distanceType = "km";

  static String placeholderImage = "";
  static String googlePlayLink = "";
  static String appStoreLink = "";
  static String appVersion = "";
  static String websiteUrl = "";
  static String termsAndConditions = "";
  static String privacyPolicy = "";
  static String supportURL = "";
  static String minimumAmountToDeposit = "0.0";
  static String minimumAmountToWithdrawal = "0.0";
  static String? referralAmount = "0.0";
  static bool? walletSetting = true;
  static bool? storyEnable = true;
  static bool? specialDiscountOffer = true;
  static String? taxScope = '';

  static const String orderPlaced = "Order Placed";
  static const String orderAccepted = "Order Accepted";
  static const String orderRejected = "Order Rejected";
  static const String orderCancelled = "Order Cancelled";
  static const String customerCancelled = "customer_cancelled";
  static const String driverPending = "Driver Pending";
  static const String driverAccepted = "Driver Accepted";
  static const String driverRejected = "Driver Rejected";
  static const String orderShipped = "Order Shipped";
  static const String orderInTransit = "In Transit";
  static const String orderCompleted = "Order Completed";
  static const String noRiderAvailable = "No Rider Available";

  static String currentLangCode = 'en';
  static String localisationType = "Deepl"; // AI/ML or Deepl
  static String apiKeyOfDeepl = ""; // AI/ML or Deepl

  static const int amountDecimalDigits = 3;

  static CurrencyModel inrCurrency = CurrencyModel(
    id: "",
    code: "INR",
    decimalDigits: amountDecimalDigits,
    isActive: true,
    name: "Indian Rupee",
    symbol: "₹",
    symbolAtRight: false,
  );

  static CurrencyModel? currencyModel = inrCurrency;
  static PlatformFeeModel? platformFeeModel;
  static AdminCommission? adminCommission;
  static List<VendorModel>? restaurantList = [];

  static List<TaxModel>? taxProductList = [];
  static List<TaxModel>? orderProductTaxList = [];
  static List<TaxModel>? driverDeliveryTaxList = [];
  static List<TaxModel>? packagingTaxList = [];
  static List<TaxModel>? platformTaxList = [];

  static bool isSubscriptionModelApplied = false;
  static bool packagingChargeEnable = false;

  static bool isDineInEnable = false;

  static String getTaxDisplayText(List<TaxModel>? taxes) {
    if (taxes == null || taxes.isEmpty) return '';

    return taxes.map((tax) {
      if (tax.type == "fix") {
        return "${tax.title} (${Constant.amountShow(amount: tax.tax)})";
      } else {
        return "${tax.title} (${tax.tax}%)";
      }
    }).join(', ');
  }

  static String formatAddress(
      {required SelectedLocationModel selectedLocation}) {
    List<String> parts = [];

    if (selectedLocation.address!.name != null &&
        selectedLocation.address!.name!.isNotEmpty)
      parts.add(selectedLocation.address!.name!);
    if (selectedLocation.address!.subThoroughfare != null &&
        selectedLocation.address!.subThoroughfare!.isNotEmpty)
      parts.add(selectedLocation.address!.subThoroughfare!);
    if (selectedLocation.address!.thoroughfare != null &&
        selectedLocation.address!.thoroughfare!.isNotEmpty)
      parts.add(selectedLocation.address!.thoroughfare!);
    if (selectedLocation.address!.subLocality != null &&
        selectedLocation.address!.subLocality!.isNotEmpty)
      parts.add(selectedLocation.address!.subLocality!);
    if (selectedLocation.address!.locality != null &&
        selectedLocation.address!.locality!.isNotEmpty)
      parts.add(selectedLocation.address!.locality!);
    if (selectedLocation.address!.subAdministrativeArea != null &&
        selectedLocation.address!.subAdministrativeArea!.isNotEmpty) {
      parts.add(selectedLocation.address!.subAdministrativeArea!);
    }
    if (selectedLocation.address!.administrativeArea != null &&
        selectedLocation.address!.administrativeArea!.isNotEmpty)
      parts.add(selectedLocation.address!.administrativeArea!);
    if (selectedLocation.address!.postalCode != null &&
        selectedLocation.address!.postalCode!.isNotEmpty)
      parts.add(selectedLocation.address!.postalCode!);
    if (selectedLocation.address!.country != null &&
        selectedLocation.address!.country!.isNotEmpty)
      parts.add(selectedLocation.address!.country!);
    if (selectedLocation.address!.isoCountryCode != null &&
        selectedLocation.address!.isoCountryCode!.isNotEmpty)
      parts.add(selectedLocation.address!.isoCountryCode!);

    return parts.join(', ');
  }

  /// Indian PIN code: exactly 6 digits, first digit 1–9.
  static final RegExp indianPincodeRegex = RegExp(r'^[1-9][0-9]{5}$');

  static bool isValidIndianPincode(String? pincode) {
    if (pincode == null) return false;
    return indianPincodeRegex.hasMatch(pincode.trim());
  }

  static String? normalizePincode(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 6) return null;
    final candidate = digits.length == 6 ? digits : digits.substring(0, 6);
    return isValidIndianPincode(candidate) ? candidate : null;
  }

  static String? extractPincodeFromText(String? text) {
    if (text == null || text.isEmpty) return null;
    final match = RegExp(r'\b([1-9][0-9]{5})\b').firstMatch(text);
    return match?.group(1);
  }

  static void applyPincodeFromPlacemark(
      ShippingAddress address, Placemark placeMark) {
    final pin = normalizePincode(placeMark.postalCode) ??
        extractPincodeFromText(
          "${placeMark.name}, ${placeMark.subLocality}, ${placeMark.locality}, ${placeMark.administrativeArea}, ${placeMark.postalCode}, ${placeMark.country}",
        );
    if (pin != null) {
      address.pincode = pin;
    }
  }

  static void applyPincodeFromSelectedLocation(
      ShippingAddress address, SelectedLocationModel selected) {
    if (selected.address != null) {
      applyPincodeFromPlacemark(address, selected.address!);
    }
  }

  static Future<void> fillPincodeFromCoordinates(
      ShippingAddress address, double latitude, double longitude) async {
    try {
      final places = await placemarkFromCoordinates(latitude, longitude);
      if (places.isEmpty) return;
      applyPincodeFromPlacemark(address, places.first);
    } catch (_) {}
  }

  static MailSettings? mailSettings;
  static String walletTopup = "wallet_topup";
  static String newVendorSignup = "new_vendor_signup";
  static String payoutRequestStatus = "payout_request_status";
  static String payoutRequest = "payout_request";

  static String newOrderPlacedd = "new_order_placed";
  static String newOrderPlaced = "order_placed";
  static String scheduleOrder = "schedule_order";
  static String dineInPlaced = "dinein_placed";
  static String dineInCanceled = "dinein_canceled";
  static String dineinAccepted = "dinein_accepted";
  static String restaurantRejected = "restaurant_rejected";
  static String driverCompleted = "driver_completed";
  static String restaurantAccepted = "restaurant_accepted";
  static String takeawayCompleted = "takeaway_completed";

  static String selectedMapType = 'google';
  static String? mapType = "inappmap";

  static String? we = "google";

  static bool? isEnabledForCustomer = true;
  static final ValueNotifier<bool> adsFeatureNotifier = ValueNotifier<bool>(true);
  static bool get isEnableAdsFeature => adsFeatureNotifier.value;
  static set isEnableAdsFeature(bool value) {
    if (adsFeatureNotifier.value != value) {
      adsFeatureNotifier.value = value;
    }
  }
  static bool isSelfDeliveryFeature = false;

  static FreeDeliveryByAdminModel? freeDeliveryByAdminModel;

  static String? adminType = "admin";

  static double roundAmount(num? value) {
    final parsed = value == null ? 0.0 : value.toDouble();
    if (parsed.isNaN || parsed.isInfinite) {
      return 0.0;
    }
    return double.parse(parsed.toStringAsFixed(amountDecimalDigits));
  }

  static String amountShow({required String? amount}) {
    final value = (amount == null || amount == "null" || amount.isEmpty)
        ? 0.0
        : double.tryParse(amount) ?? 0.0;
    final formatted = roundAmount(value)
        .toStringAsFixed(currencyModel?.decimalDigits ?? amountDecimalDigits);
    final symbol = currencyModel?.symbol ?? '₹';

    return currencyModel?.symbolAtRight == true
        ? '$formatted $symbol'
        : '$symbol $formatted';
  }

  static Color statusColor({required String? status}) {
    if (status == orderPlaced) {
      return AppThemeData.secondary300;
    } else if (status == orderAccepted || status == orderCompleted) {
      return AppThemeData.success400;
    } else if (status == orderRejected || status == orderCancelled) {
      return AppThemeData.danger300;
    } else if (status == noRiderAvailable) {
      return AppThemeData.warning300;
    } else {
      return AppThemeData.warning300;
    }
  }

  static Color statusText({required String? status}) {
    if (status == orderPlaced) {
      return AppThemeData.grey50;
    } else if (status == orderAccepted || status == orderCompleted) {
      return AppThemeData.grey50;
    } else if (status == orderRejected) {
      return AppThemeData.grey50;
    } else if (status == noRiderAvailable) {
      return AppThemeData.grey900;
    } else {
      return AppThemeData.grey900;
    }
  }

  static String statusDisplayLabel({required String? status, String? stage}) {
    // While a driver has the order the backend sends a finer step (Order Ready, Driver at Restaurant ...).
    if (stage != null &&
        stage.isNotEmpty &&
        (status == "Driver Accepted" ||
            status == "Order Shipped" ||
            status == "In Transit")) {
      return stage;
    }
    if (status == noRiderAvailable) {
      return "Finding a delivery partner for you…";
    }
    return status ?? "";
  }

  /// Returns the exact menu item price matching Restaurant app & backend pricing.
  static String productCommissionPrice(VendorModel vendorModel, String price) {
    final basePrice = double.tryParse(price) ?? 0.0;
    return basePrice.toString();
  }

  static double calculateTax({String? amount, TaxModel? taxModel}) {
    double taxAmount = 0.0;
    if (taxModel != null && taxModel.enable == true) {
      if (taxModel.type == "fix") {
        taxAmount = double.parse(taxModel.tax.toString());
      } else {
        taxAmount = (double.parse(amount.toString()) *
                double.parse(taxModel.tax!.toString())) /
            100;
      }
    }
    return roundAmount(taxAmount);
  }

  static double calculatePlatFormMeModel({PlatformFeeModel? platFromFeeModel}) {
    double taxAmount = 0.0;
    if (platFromFeeModel != null && platFromFeeModel.enable == true) {
      taxAmount = double.parse(platFromFeeModel.amount.toString());
    }
    return roundAmount(taxAmount);
  }

  static double calculateDiscount({String? amount, CouponModel? offerModel}) {
    double taxAmount = 0.0;
    if (offerModel != null) {
      if (offerModel.discountType == "Percentage" ||
          offerModel.discountType == "percentage") {
        taxAmount = (double.parse(amount.toString()) *
                double.parse(offerModel.discount.toString())) /
            100;
      } else {
        taxAmount = double.parse(offerModel.discount.toString());
      }
    }
    return roundAmount(taxAmount);
  }

  static String calculateReview(
      {required String? reviewCount, required String? reviewSum}) {
    if (0 == double.parse(reviewSum.toString()) &&
        0 == double.parse(reviewSum.toString())) {
      return "0";
    }
    return (double.parse(reviewSum.toString()) /
            double.parse(reviewCount.toString()))
        .toStringAsFixed(1);
  }

  static const userPlaceHolder = 'assets/images/user_placeholder.png';

  static String getUuid() {
    return const Uuid().v4();
  }

  /// Numeric-only order / booking document id (no letters).
  static String getOrderId() {
    final rng = math.Random();
    return '${DateTime.now().millisecondsSinceEpoch}${rng.nextInt(900) + 100}';
  }

  static Widget loader() {
    return Center(
      child: CircularProgressIndicator(color: AppThemeData.primary300),
    );
  }

  static Widget showEmptyView({required String message}) {
    return Center(
      child: TranslatedText(message,
          style:
              const TextStyle(fontFamily: AppThemeData.medium, fontSize: 18)),
    );
  }

  static String getReferralCode() {
    var rng = math.Random();
    return (rng.nextInt(900000) + 100000).toString();
  }

  static String maskingString(String documentId, int maskingDigit) {
    String maskedDigits = documentId;
    for (int i = 0; i < documentId.length - maskingDigit; i++) {
      maskedDigits = maskedDigits.replaceFirst(documentId[i], "*");
    }
    return maskedDigits;
  }

  String? validateRequired(String? value, String type) {
    if (value!.isEmpty) {
      return '$type required';
    }
    return null;
  }

  String? validateEmail(String? value) {
    String pattern =
        r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$';
    RegExp regExp = RegExp(pattern);
    if (value == null || value.isEmpty) {
      return "Email is Required";
    } else if (!regExp.hasMatch(value)) {
      return "Invalid Email";
    } else {
      return null;
    }
  }

  static String getDistance(
      {required String lat1,
      required String lng1,
      required String lat2,
      required String lng2}) {
    return getDistanceKm(lat1: lat1, lng1: lng1, lat2: lat2, lng2: lng2)
        .toStringAsFixed(2);
  }

  /// Full-precision distance in km (or miles). Prefer this for billing so short
  /// trips are not collapsed to 0.00 by [toStringAsFixed].
  static double getDistanceKm(
      {required String lat1,
      required String lng1,
      required String lat2,
      required String lng2}) {
    final double distanceInMeters = Geolocator.distanceBetween(
      double.parse(lat1),
      double.parse(lng1),
      double.parse(lat2),
      double.parse(lng2),
    );
    if (distanceType == "miles") {
      return distanceInMeters / 1609;
    }
    return distanceInMeters / 1000;
  }

  bool hasValidUrl(String? value) {
    String pattern =
        r'(http|https)://[\w-]+(\.[\w-]+)+([\w.,@?^=%&amp;:/~+#-]*[\w@?^=%&amp;/~+#-])?';
    RegExp regExp = RegExp(pattern);
    if (value == null || value.isEmpty) {
      return false;
    } else if (!regExp.hasMatch(value)) {
      return false;
    }
    return true;
  }

  static Future<String> uploadUserImageToFireStorage(
      File image, String filePath, String fileName) async {
    print("uploadUserImageToFireStorage: Starting upload...");
    print("  File path: ${image.path}");
    print("  Storage folder: $filePath");
    print("  File name: $fileName");

    final token = Preferences.getString(Preferences.accessToken);
    if (token.isEmpty) {
      throw Exception('No access token available. Please login again.');
    }

    final uploadUrl = '${ApiConfig.baseUrl}${ApiConfig.upload}';
    print("  Upload URL: $uploadUrl");

    final request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['folder'] = filePath;

    final mimeType = lookupMimeType(image.path) ?? 'image/jpeg';
    print("  MIME type: $mimeType");

    request.files.add(await http.MultipartFile.fromPath(
      'file',
      image.path,
      filename: fileName,
      contentType: MediaType.parse(mimeType),
    ));

    print("  Sending multipart request...");
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print("  Response status: ${response.statusCode}");
    print("  Response body: ${response.body}");

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body);

      // Try different response formats
      if (data is Map && data['url'] != null) {
        final url = data['url'].toString();
        print("  Upload successful! URL: $url");
        return url;
      }
      if (data is Map && data['data'] is Map && data['data']['url'] != null) {
        final url = data['data']['url'].toString();
        print("  Upload successful! URL: $url");
        return url;
      }

      print("  Upload response doesn't contain expected URL format");
    }

    throw Exception(
        'Failed to upload file (${response.statusCode}): ${response.body}');
  }

  static Future<void> makePhoneCall(String phoneNumber) async {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '').trim();
    if (cleaned.isEmpty) {
      ShowToastDialog.showToast("Phone number not available");
      return;
    }
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: cleaned,
    );
    await launchUrl(launchUri);
  }

  Future<void> launchURL(Uri url) async {
    if (!await launchUrl(
      url,
      mode: LaunchMode.externalApplication,
    )) {
      throw Exception('Could not launch $url');
    }
  }

  Future<Uint8List> getBytesFromAsset(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
        targetWidth: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  static Future<TimeOfDay?> selectTime(context) async {
    FocusScope.of(context).requestFocus(FocusNode()); //remove focus
    TimeOfDay? newTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (newTime != null) {
      return newTime;
    }
    return null;
  }

  static Future<DateTime?> selectDate(context) async {
    DateTime? pickedDate = await showDatePicker(
        context: context,
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: AppThemeData.primary300, // header background color
                onPrimary: AppThemeData.grey900, // header text color
                onSurface: AppThemeData.grey900, // body text color
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: AppThemeData.grey900, // button text color
                ),
              ),
            ),
            child: child!,
          );
        },
        initialDate: DateTime.now(),
        //get today's date
        firstDate: DateTime(2000),
        //DateTime.now() - not to allow to choose before today.
        lastDate: DateTime(2101));
    return pickedDate;
  }

  static int calculateDifference(DateTime date) {
    DateTime now = DateTime.now();
    return DateTime(date.year, date.month, date.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
  }

  static String timestampToDate(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    return DateFormat('MMM dd,yyyy').format(dateTime);
  }

  static String dateAndTimeFormatTimestamp(Timestamp? timestamp) {
    var format = DateFormat('dd MMM yyyy hh:mm aa'); // <- use skeleton here
    return format.format(timestamp!.toDate());
  }

  static String timestampToDateTime(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    return DateFormat('MMM dd,yyyy hh:mm aa').format(dateTime);
  }

  static String timestampToDateTime2(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    return DateFormat('EEE MMM d yyyy').format(dateTime);
  }

  static String timestampToTime(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    return DateFormat('hh:mm aa').format(dateTime);
  }

  static String timestampToDateChat(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    return DateFormat('dd/MM/yyyy').format(dateTime);
  }

  static DateTime stringToDate(String openDineTime) {
    return DateFormat('HH:mm').parse(DateFormat('HH:mm').format(
        DateFormat("hh:mm a").parse((Intl.getCurrentLocale() == "en_US")
            ? openDineTime
            : openDineTime.toLowerCase())));
  }

  static LanguageModel getLanguage() {
    final String user = Preferences.getString(Preferences.languageCodeKey);
    Map<String, dynamic> userMap = jsonDecode(user);
    return LanguageModel.fromJson(userMap);
  }

  static String orderId({String orderId = ''}) {
    return "#${(orderId).substring(orderId.length - 10)}";
  }

  static Future<void> checkPermission(
      {required BuildContext context, required Function() onTap}) async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      ShowToastDialog.showToast(
          "You have to allow location permission to use your location");
    } else if (permission == LocationPermission.deniedForever) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return const PermissionDialog();
        },
      );
    } else {
      onTap();
    }
  }

  static bool isPointInPolygon(LatLng point, List<GeoPoint> polygon) {
    int crossings = 0;
    for (int i = 0; i < polygon.length; i++) {
      int next = (i + 1) % polygon.length;
      if (polygon[i].latitude <= point.latitude &&
              polygon[next].latitude > point.latitude ||
          polygon[i].latitude > point.latitude &&
              polygon[next].latitude <= point.latitude) {
        double edgeLong = polygon[next].longitude - polygon[i].longitude;
        double edgeLat = polygon[next].latitude - polygon[i].latitude;
        double interpol = (point.latitude - polygon[i].latitude) / edgeLat;
        if (point.longitude < polygon[i].longitude + interpol * edgeLong) {
          crossings++;
        }
      }
    }
    return (crossings % 2 != 0);
  }

  /// Sends an e-mail through the server (the SMTP account saved in the admin panel). The password never reaches the app.
  static Future<void> sendMail(
      {String? subject,
      String? body,
      bool? isAdmin = false,
      List<dynamic>? recipients}) async {
    try {
      final api = ApiService();
      final response = await api.post('/mail/send', {
        'subject': subject ?? '',
        'body': body ?? '',
        'recipients': (recipients ?? []).map((e) => e.toString()).toList(),
        'isAdmin': isAdmin == true,
      });
      if (!api.isSuccess(response)) {
        print('Message not sent: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      print('Message not sent: $e');
    }
  }

  static Uri createCoordinatesUrl(double latitude, double longitude,
      [String? label]) {
    Uri uri;
    if (kIsWeb) {
      uri = Uri.https('www.google.com', '/maps/search/',
          {'api': '1', 'query': '$latitude,$longitude'});
    } else if (Platform.isAndroid) {
      var query = '$latitude,$longitude';
      if (label != null) query += '($label)';
      uri = Uri(scheme: 'geo', host: '0,0', queryParameters: {'q': query});
    } else if (Platform.isIOS) {
      var params = {'ll': '$latitude,$longitude'};
      if (label != null) params['q'] = label;
      uri = Uri.https('maps.apple.com', '/', params);
    } else {
      uri = Uri.https('www.google.com', '/maps/search/',
          {'api': '1', 'query': '$latitude,$longitude'});
    }

    return uri;
  }

  static Future<void> sendOrderEmail({required OrderModel orderModel}) async {
    double deliveryCharges = 0.0;
    double deliveryTips = 0.0;
    double subTotal = 0.0;
    double packagingCharge = 0.0;
    double platformFee = 0.0;
    double couponAmount = 0.0;
    double specialDiscountAmount = 0.0;
    double productTaxAmount = 0.0;
    double orderTaxAmount = 0.0;
    double driverDeliveryTaxAmount = 0.0;
    double packagingTaxAmount = 0.0;
    double platformTaxAmount = 0.0;
    double totalTaxAmount = 0.0;
    double totalAmountData = 0.0;

    for (var element in orderModel.products!) {
      final double price = (double.parse(element.discountPrice.toString()) > 0)
          ? double.parse(element.discountPrice.toString())
          : double.parse(element.price.toString());

      final double qty = double.parse(element.quantity.toString());
      final double extras = double.parse(element.extrasPrice.toString());

      subTotal += (price * qty) + (extras * qty);
    }
    subTotal = Constant.roundAmount(subTotal);

    /// ---------------- DISCOUNTS ----------------
    couponAmount =
        Constant.roundAmount(double.parse(orderModel.discount.toString()));

    if (orderModel.specialDiscount != null &&
        orderModel.specialDiscount!['special_discount'] != null) {
      specialDiscountAmount = Constant.roundAmount(double.parse(
          orderModel.specialDiscount!['special_discount'].toString()));
    }

    final double totalDiscount =
        Constant.roundAmount(couponAmount + specialDiscountAmount);

    /// ---------------- DISCOUNT RATIO ----------------
    double discountRatio = 0.0;
    if (subTotal > 0 && totalDiscount > 0) {
      discountRatio = totalDiscount / subTotal;
    }

    /// ---------------- PRODUCT TAX (AFTER DISCOUNT) ----------------
    if (orderModel.taxScope == "product") {
      for (var element in orderModel.products!) {
        final double price =
            (double.parse(element.discountPrice.toString()) > 0)
                ? double.parse(element.discountPrice.toString())
                : double.parse(element.price.toString());

        final double qty = double.parse(element.quantity.toString());
        final double extras = double.parse(element.extrasPrice.toString());

        final double itemAmount = (price * qty) + (extras * qty);

        final double discountedItemAmount =
            itemAmount - (itemAmount * discountRatio);

        for (var taxElement in element.taxSetting!) {
          if (taxElement.type == "fix") {
            productTaxAmount += Constant.calculateTax(
                  amount: discountedItemAmount.toString(),
                  taxModel: taxElement,
                ) *
                qty;
          } else {
            productTaxAmount += Constant.calculateTax(
              amount: discountedItemAmount.toString(),
              taxModel: taxElement,
            );
          }
        }
      }
    }

    /// ---------------- ORDER LEVEL TAX ----------------
    if (orderModel.taxScope == "order") {
      for (var taxElement in orderModel.taxSetting ?? []) {
        orderTaxAmount += Constant.calculateTax(
          amount: (subTotal - totalDiscount).toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- OTHER CHARGES ----------------
    deliveryCharges = Constant.roundAmount(
        double.parse(orderModel.deliveryCharge.toString()));

    deliveryTips =
        Constant.roundAmount(double.parse(orderModel.tipAmount.toString()));

    packagingCharge = Constant.roundAmount(
        double.parse(orderModel.vendor!.packagingCharge.toString()));

    platformFee =
        Constant.roundAmount(double.parse(orderModel.platformFee ?? '0.0'));

    /// ---------------- DELIVERY TAX ----------------
    if (orderModel.takeAway != true &&
        orderModel.vendor?.isSelfDelivery != true) {
      for (var taxElement in orderModel.driverDeliveryTax ?? []) {
        driverDeliveryTaxAmount += Constant.calculateTax(
          amount: deliveryCharges.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PACKAGING TAX ----------------
    if (packagingCharge > 0) {
      for (var taxElement in orderModel.packagingTax ?? []) {
        packagingTaxAmount += Constant.calculateTax(
          amount: packagingCharge.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PLATFORM TAX ----------------
    if (platformFee > 0) {
      for (var taxElement in orderModel.platformTax ?? []) {
        platformTaxAmount += Constant.calculateTax(
          amount: platformFee.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- TOTAL TAX ----------------
    productTaxAmount = Constant.roundAmount(productTaxAmount);
    orderTaxAmount = Constant.roundAmount(orderTaxAmount);
    driverDeliveryTaxAmount = Constant.roundAmount(driverDeliveryTaxAmount);
    packagingTaxAmount = Constant.roundAmount(packagingTaxAmount);
    platformTaxAmount = Constant.roundAmount(platformTaxAmount);
    totalTaxAmount = Constant.roundAmount(productTaxAmount +
        orderTaxAmount +
        driverDeliveryTaxAmount +
        packagingTaxAmount +
        platformTaxAmount);

    /// ---------------- FINAL TOTAL ----------------
    totalAmountData = Constant.roundAmount(
      (subTotal - totalDiscount) +
          totalTaxAmount +
          (orderModel.isFreeDelivery == false
              ? deliveryCharges + deliveryTips
              : 0) +
          packagingCharge +
          platformFee,
    );

    EmailTemplateModel? emailTemplateModel =
        await FireStoreUtils.getEmailTemplates(newOrderPlacedd);

    if (emailTemplateModel != null) {
      String firstHTML = """
       <table style="width: 100%; border-collapse: collapse; border: 1px solid rgb(0, 0, 0);">
    <thead>
        <tr>
            <th style="text-align: left; border: 1px solid rgb(0, 0, 0);">Product Name<br></th>
            <th style="text-align: left; border: 1px solid rgb(0, 0, 0);">Quantity<br></th>
            <th style="text-align: left; border: 1px solid rgb(0, 0, 0);">Price<br></th>
            <th style="text-align: left; border: 1px solid rgb(0, 0, 0);">Extra Item Price<br></th>
            <th style="text-align: left; border: 1px solid rgb(0, 0, 0);">Total<br></th>
        </tr>
    </thead>
    <tbody>
    """;

      String newString = emailTemplateModel.message.toString();
      newString = newString.replaceAll("{username}",
          "${Constant.userModel!.firstName} ${Constant.userModel!.lastName}");
      newString = newString.replaceAll("{orderid}", orderModel.id.toString());
      newString = newString.replaceAll("{date}",
          DateFormat('yyyy-MM-dd').format(orderModel.createdAt!.toDate()));
      newString = newString.replaceAll(
        "{address}",
        orderModel.address?.getFullAddress() ?? '',
      );
      newString = newString.replaceAll(
        "{paymentmethod}",
        orderModel.paymentMethod.toString(),
      );

      double total = 0.0;
      double specialDiscount = 0.0;
      double discount = 0.0;

      String specialLabel =
          '(${orderModel.specialDiscount!['special_discount_label']}${orderModel.specialDiscount!['specialType'] == "amount" ? currencyModel!.symbol : "%"})';
      List<String> htmlList = [];

      for (var element in orderModel.products!) {
        if (element.extrasPrice != null &&
            element.extrasPrice!.isNotEmpty &&
            double.parse(element.extrasPrice!) != 0.0) {
          total += double.parse(element.quantity.toString()) *
              double.parse(element.extrasPrice!);
        }
        total += double.parse(element.quantity.toString()) *
            double.parse(element.price.toString());

        List<dynamic>? addon = element.extras;
        String extrasDisVal = '';
        for (int i = 0; i < addon!.length; i++) {
          extrasDisVal +=
              '${addon[i].toString().replaceAll("\"", "")} ${(i == addon.length - 1) ? "" : ","}';
        }
        String product = """
        <tr>
            <td style="width: 20%; border-top: 1px solid rgb(0, 0, 0);">${element.name}</td>
            <td style="width: 20%; border: 1px solid rgb(0, 0, 0);" rowspan="2">${element.quantity}</td>
            <td style="width: 20%; border: 1px solid rgb(0, 0, 0);" rowspan="2">${amountShow(amount: (double.parse(element.discountPrice.toString()) > 0.0 ? element.discountPrice : element.price.toString()))}</td>
            <td style="width: 20%; border: 1px solid rgb(0, 0, 0);" rowspan="2">${amountShow(amount: element.extrasPrice.toString())}</td>
            <td style="width: 20%; border: 1px solid rgb(0, 0, 0);" rowspan="2">${amountShow(amount: ((double.parse(element.quantity.toString()) * double.parse(element.extrasPrice!) + (double.parse(element.quantity.toString()) * (double.parse((double.parse(element.discountPrice.toString()) > 0.0 ? element.discountPrice! : element.price!))))).toString()))}</td>
        </tr>
        <tr>
            <td style="width: 20%;">${extrasDisVal.isEmpty ? "" : "Extra Item : $extrasDisVal"}</td>
        </tr>
    """;
        htmlList.add(product);
      }

      if (orderModel.specialDiscount!.isNotEmpty) {
        specialDiscount = double.parse(
            orderModel.specialDiscount!['special_discount'].toString());
      }

      if (orderModel.couponId != null && orderModel.couponId!.isNotEmpty) {
        discount = double.parse(orderModel.discount.toString());
      }

      List<String> taxHtmlList = [];
      if (orderModel.taxScope == 'product') {
        for (var element in orderModel.taxSetting ?? []) {
          if (element.scope == 'product') {
            String taxHtml =
                """<span style="font-size: 1rem;">${element.title} ${'Tax on item total'}: ${amountShow(amount: calculateTax(amount: (total - discount - specialDiscount).toString(), taxModel: element).toString())}</span>""";
            taxHtmlList.add(taxHtml);
          }
        }
      }
      if (orderModel.taxScope == "product") {
        String taxHtml =
            """<br><span style="font-size: 1rem;">${'Tax on item total'}: ${amountShow(amount: productTaxAmount.toString())}</span>""";
        taxHtmlList.add(taxHtml);
      }

      if (orderModel.taxScope == "order") {
        String taxHtml =
            """<br><span style="font-size: 1rem;">${'Tax on Order Total'}: ${amountShow(amount: orderTaxAmount.toString())}</span>""";
        taxHtmlList.add(taxHtml);
      }

      if (deliveryCharges > 0.0) {
        for (var element in orderModel.driverDeliveryTax ?? []) {
          if (element.scope == 'delivery') {
            String taxHtml =
                """<br><span style="font-size: 1rem;">${element.title} ${'Tax on Delivery Fee'}: ${amountShow(amount: calculateTax(amount: (orderModel.deliveryCharge).toString(), taxModel: element).toString())}</span>""";
            taxHtmlList.add(taxHtml);
          }
        }
      }

      if (packagingCharge > 0.0) {
        for (var element in orderModel.packagingTax ?? []) {
          if (element.scope == 'packaging') {
            String taxHtml =
                """<br><span style="font-size: 1rem;">${element.title} ${'Tax on Packaging Fee'}: ${amountShow(amount: calculateTax(amount: (packagingCharge).toString(), taxModel: element).toString())}</span>""";
            taxHtmlList.add(taxHtml);
          }
        }
      }
      if (platformFee > 0.0) {
        for (var element in orderModel.platformTax ?? []) {
          if (element.scope == 'platform') {
            String taxHtml =
                """<br><span style="font-size: 1rem;">${element.title} ${'Tax on Platform Fee'}: ${amountShow(amount: calculateTax(amount: (platformFee).toString(), taxModel: element).toString())}</span>""";
            taxHtmlList.add(taxHtml);
          }
        }
      }
      taxHtmlList.add(
          """<br><span style="font-size: 1rem;"> Total Tax: ${amountShow(amount: totalTaxAmount.toString())}</span>""");

      newString = newString.replaceAll(
          "{subtotal}", amountShow(amount: subTotal.toString()));
      newString = newString.replaceAll("{coupon}", orderModel.couponId ?? '');
      newString = newString.replaceAll("{discountamount}",
          amountShow(amount: orderModel.discount.toString()));
      newString = newString.replaceAll("{specialcoupon}", specialLabel);
      newString = newString.replaceAll("{specialdiscountamount}",
          amountShow(amount: specialDiscount.toString()));
      newString = newString.replaceAll(
          "{shippingcharge}", amountShow(amount: deliveryCharges.toString()));
      newString = newString.replaceAll(
          "{packagingcharge}", amountShow(amount: packagingCharge.toString()));
      newString = newString.replaceAll(
          "{platformcharge}", amountShow(amount: platformFee.toString()));
      newString = newString.replaceAll(
          "{tipamount}", amountShow(amount: deliveryTips.toString()));
      newString = newString.replaceAll(
          "{totalAmount}", amountShow(amount: totalAmountData.toString()));

      String tableHTML = htmlList.join();
      String lastHTML = "</tbody></table>";
      newString = newString.replaceAll(
          "{productdetails}", firstHTML + tableHTML + lastHTML);
      newString = newString.replaceAll("{taxdetails}", taxHtmlList.join());
      newString = newString.replaceAll("{newwalletbalance}.",
          amountShow(amount: Constant.userModel!.walletAmount.toString()));

      String subjectNewString = emailTemplateModel.subject.toString();
      subjectNewString =
          subjectNewString.replaceAll("{orderid}", orderModel.id.toString());

      await sendMail(
          subject: subjectNewString,
          isAdmin: emailTemplateModel.isSendToAdmin,
          body: newString,
          recipients: [Constant.userModel!.email]);
    }
  }

  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371; // Earth's radius in km
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _degToRad(double deg) => deg * (pi / 180);

  String getTimeInTheMinutes({required double distance}) {
    double averageSpeed = 40.0;
    double estimatedTime = (distance / averageSpeed) * 60;
    return "${estimatedTime.toStringAsFixed(2)} minutes";
  }

  /// Whether the restaurant can take an order right now.
  ///
  /// Mirrors the backend rule (`isOpenNow`) so the closed badge the customer sees is exactly what
  /// checkout accepts: the restaurant must be active and switched on by its owner, and (when it has
  /// working hours) the current time must fall inside one of today's time slots. A restaurant with
  /// no working hours at all counts as always open.
  static bool statusCheckOpenORClose({required VendorModel vendorModel}) {
    if (vendorModel.active == false) return false;
    if (vendorModel.reststatus == false) return false;

    final hours = vendorModel.workingHours ?? [];
    final hasAnySlot = hours.any((h) => (h.timeslot ?? []).isNotEmpty);
    if (!hasAnySlot) return true;

    final now = DateTime.now();
    final today = DateFormat('EEEE', 'en_US').format(now).toLowerCase();
    final todayHours = hours.where((h) => (h.day ?? '').toLowerCase() == today);
    if (todayHours.isEmpty) return false;

    int toMinutes(String? hhmm) {
      final raw = (hhmm ?? '').trim().toUpperCase();
      final isPm = raw.contains('PM');
      final isAm = raw.contains('AM');
      final cleaned = raw.replaceAll(RegExp(r'[^0-9:]'), '');
      final parts = cleaned.split(':');
      var h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 0;
      final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
      if (isPm && h < 12) h += 12;
      if (isAm && h == 12) h = 0;
      return h * 60 + m;
    }

    final nowMinutes = now.hour * 60 + now.minute;
    for (final day in todayHours) {
      for (final slot in day.timeslot ?? <Timeslot>[]) {
        final from = toMinutes(slot.from);
        final to = toMinutes(slot.to);
        // A slot that ends before it starts runs past midnight.
        final open = to > from
            ? (nowMinutes >= from && nowMinutes < to)
            : (nowMinutes >= from || nowMinutes < to);
        if (open) return true;
      }
    }
    return false;
  }

  static bool isCurrentDateInRange(DateTime startDate, DateTime endDate) {
    final currentDate = DateTime.now();
    return currentDate.isAfter(startDate) && currentDate.isBefore(endDate);
  }

  static String getNextOpeningTime(VendorModel vendor, DateTime now) {
    final daysOfWeek = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday"
    ];

    String today = DateFormat('EEEE').format(now); // e.g. "Friday"
    int todayIndex = daysOfWeek.indexOf(today);

    // Loop through today + next 6 days
    for (int i = 0; i < 7; i++) {
      int dayIndex = (todayIndex + i) % 7;
      String dayName = daysOfWeek[dayIndex];

      // Find schedule for this day
      final daySchedule = vendor.workingHours?.firstWhere(
        (d) => d.day?.toLowerCase() == dayName.toLowerCase(),
        orElse: () => WorkingHours(day: "", timeslot: []),
      );

      if (daySchedule != null &&
          daySchedule.day != null &&
          daySchedule.day!.isNotEmpty &&
          daySchedule.timeslot != null &&
          daySchedule.timeslot!.isNotEmpty) {
        for (var slot in daySchedule.timeslot!) {
          if (slot.from == null || slot.to == null) continue;

          DateTime fromTime = DateFormat("HH:mm").parse(slot.from!);

          // Attach correct date (today + i days)
          fromTime = DateTime(
              now.year, now.month, now.day + i, fromTime.hour, fromTime.minute);

          // ✅ Only care about NEXT future opening
          if (fromTime.isAfter(now)) {
            if (i == 0) {
              return "Open again today at ${DateFormat.jm().format(fromTime)}";
            } else if (i == 1) {
              return "Open again tomorrow at ${DateFormat.jm().format(fromTime)}";
            } else {
              return "Open again $dayName at ${DateFormat.jm().format(fromTime)}";
            }
          }
        }
      }
    }

    return "Closed this week";
  }
}

extension StringExtension on String {
  String capitalizeString() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
