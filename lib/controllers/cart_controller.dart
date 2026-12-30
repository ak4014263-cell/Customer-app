import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as maths;
import 'package:customer/utils/timestamp.dart';
import 'package:customer/app/cart_screen/oder_placing_screens.dart';
import 'package:customer/app/wallet_screen/wallet_screen.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/controllers/cashfree_service_controller.dart';
import 'package:customer/controllers/instamojo_service_controller.dart';
import 'package:customer/controllers/mtnmomo_controller.dart';
import 'package:customer/controllers/paymongo_controller.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/services/database_helper.dart';
import 'package:customer/models/cashbackModel.dart';
import 'package:customer/models/coupon_model.dart';
import 'package:customer/models/free_delivery_model.dart';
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
import 'package:customer/models/user_model.dart';
import 'package:customer/models/vendor_model.dart';
import 'package:customer/payment/MercadoPagoScreen.dart';
import 'package:customer/payment/PayFastScreen.dart';
import 'package:customer/payment/getPaytmTxtToken.dart';
import 'package:customer/payment/midtrans_screen.dart';
import 'package:customer/payment/mtn_momo_payment_screen.dart';
import 'package:customer/payment/orangePayScreen.dart';
import 'package:customer/payment/paystack/pay_stack_screen.dart';
import 'package:customer/payment/paystack/pay_stack_url_model.dart';
import 'package:customer/payment/paystack/paystack_url_genrater.dart';
import 'package:customer/payment/weburlservicescreen.dart';
import 'package:customer/payment/xenditModel.dart';
import 'package:customer/payment/xenditScreen.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/cart_provider.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/preferences.dart';
import 'package:flutter/material.dart';

import 'package:flutter_paypal/flutter_paypal.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
// import 'package:foloosi_plugins/foloosi_plugins.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:uuid/uuid.dart';

class CartController extends GetxController {
  RxBool isCashbackApply = false.obs;
  Rx<CashbackModel> bestCashback = CashbackModel().obs;

  final CartProvider cartProvider = CartProvider();
  Rx<TextEditingController> reMarkController = TextEditingController().obs;
  Rx<TextEditingController> couponCodeController = TextEditingController().obs;
  Rx<TextEditingController> tipsController = TextEditingController().obs;

  Rx<ShippingAddress> selectedAddress = ShippingAddress().obs;
  Rx<VendorModel> vendorModel = VendorModel().obs;
  Rx<FreeDeliveryByAdminModel> freeDeliveryByAdminModel = FreeDeliveryByAdminModel().obs;
  RxBool isEnableFreeDeliveryByAdmin = false.obs;
  Rx<DeliveryCharge> deliveryChargeModel = DeliveryCharge().obs;
  Rx<UserModel> userModel = UserModel().obs;
  RxList<CouponModel> couponList = <CouponModel>[].obs;
  RxList<CouponModel> allCouponList = <CouponModel>[].obs;
  RxString selectedFoodType = "Delivery".obs;

  RxString selectedPaymentMethod = ''.obs;
  RxBool isOrderPlaced = false.obs;

  RxString deliveryType = "instant".obs;
  Rx<DateTime> scheduleDateTime = DateTime.now().obs;
  RxDouble totalDistance = 0.0.obs;
  RxDouble deliveryCharges = 0.0.obs;
  RxDouble subTotal = 0.0.obs;
  RxDouble packagingCharge = 0.0.obs;
  RxDouble platformFee = 0.0.obs;
  RxDouble couponAmount = 0.0.obs;

  RxDouble specialDiscountAmount = 0.0.obs;
  RxDouble specialDiscount = 0.0.obs;
  RxString specialType = "".obs;

  RxDouble deliveryTips = 0.0.obs;

  RxDouble productTaxAmount = 0.0.obs;
  RxDouble orderTaxAmount = 0.0.obs;
  RxDouble driverDeliveryTaxAmount = 0.0.obs;
  RxDouble packagingTaxAmount = 0.0.obs;
  RxDouble platformTaxAmount = 0.0.obs;
  RxDouble totalTaxAmount = 0.0.obs;
  RxList<Map<String, dynamic>> serverTaxLines = <Map<String, dynamic>>[].obs;

  RxDouble totalAmount = 0.0.obs;
  Rx<CouponModel> selectedCouponModel = CouponModel().obs;

  @override
  void onInit() {
    print("CartController.onInit: Initializing...");
    selectedAddress.value = Constant.selectedLocation;
    
    // Ensure settings are loaded
    if (Constant.platformFeeModel == null || Constant.taxScope == null || Constant.taxScope!.isEmpty) {
      print("  Settings not loaded, loading now...");
      FireStoreUtils.getSettings().then((_) {
        print("  Settings loaded!");
        print("    packagingChargeEnable: ${Constant.packagingChargeEnable}");
        print("    taxScope: ${Constant.taxScope}");
        print("    platformFeeModel: ${Constant.platformFeeModel?.enable}");
        // Recalculate after settings load
        if (cartItem.isNotEmpty) {
          calculatePrice();
        }
      });
    } else {
      print("  Settings already loaded");
      print("    packagingChargeEnable: ${Constant.packagingChargeEnable}");
      print("    taxScope: ${Constant.taxScope}");
    }
    
    getPaymentSettings();
    
    // Load vendor immediately if cart has items
    if (cartItem.isNotEmpty) {
      final vendorId = cartItem.first.vendorID?.toString() ?? '';
      if (vendorId.isNotEmpty) {
        print("  Loading vendor on init: $vendorId");
        FireStoreUtils.getVendorById(vendorId).then((value) {
          if (value != null) {
            vendorModel.value = value;
            print("  Vendor loaded on init: ${value.title}");
            // Recalculate after vendor is loaded
            calculatePrice();
          }
        });
      }
    }
    
    getCartData();
    super.onInit();
  }

  Future<void> _hydrateVendorAndCoupons(String vendorId) async {
    if (vendorId.isEmpty) return;
    await FireStoreUtils.getVendorById(vendorId).then(
      (value) async {
        if (value != null) {
          vendorModel.value = value;
          final id = value.id ?? vendorId;
          if (id.isNotEmpty) {
            couponList.value = await FireStoreUtils.getAllVendorPublicCoupons(id);
            allCouponList.value = await FireStoreUtils.getAllVendorCoupons(id);
          }
        }
      },
    );
  }

  Future<void> getCartData() async {
    selectedFoodType.value = Preferences.getString(Preferences.foodDeliveryType, defaultValue: "Delivery");
    final initialItems = await DatabaseHelper.instance.fetchCartProducts();
    if (initialItems.isNotEmpty) {
      cartItem.assignAll(initialItems);
    }
    if (cartItem.isNotEmpty) {
      await _hydrateVendorAndCoupons(cartItem.first.vendorID?.toString() ?? '');
      await calculatePrice();
    }

    cartProvider.cartStream.listen(
      (event) async {
        cartItem.clear();
        cartItem.addAll(event);

        if (cartItem.isNotEmpty) {
          await _hydrateVendorAndCoupons(cartItem.first.vendorID?.toString() ?? '');
        }
        await calculatePrice();
      },
    );

    if ((Constant.taxScope ?? '').isEmpty) {
      Constant.taxScope = 'order';
    }
    if ((Constant.orderProductTaxList ?? []).isEmpty || (Constant.driverDeliveryTaxList ?? []).isEmpty) {
      final taxes = await FireStoreUtils.getTaxList();
      if (taxes != null && taxes.isNotEmpty) {
        Constant.taxProductList = taxes.where((t) => t.scope == 'product').toList();
        Constant.orderProductTaxList = taxes.where((t) => t.scope == 'order').toList();
        Constant.driverDeliveryTaxList = taxes.where((t) => t.scope == 'delivery').toList();
        Constant.packagingTaxList = taxes.where((t) => t.scope == 'packaging').toList();
        Constant.platformTaxList = taxes.where((t) => t.scope == 'platform').toList();
        await calculatePrice();
      }
    }

    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid()).then(
      (value) {
        if (value != null) {
          userModel.value = value;
        }
      },
    );

    await FireStoreUtils.getFreeDeliveryByAdminData().then(
      (value) {
        if (value != null) {
          freeDeliveryByAdminModel.value = value;
        }
      },
    );

    await FireStoreUtils.getDeliveryCharge().then(
      (value) {
        if (value != null) {
          deliveryChargeModel.value = value;
          print("  Delivery charge model loaded");
          print("    Per KM: ${value.deliveryChargesPerKm}");
          print("    Minimum: ${value.minimumDeliveryCharges}");
          calculatePrice();
        } else {
          print("  Delivery charge model is NULL");
        }
      },
    );
  }

  /// Formula: delivery_charges_per_km Ã— ceil(km).
  /// Any delivery bills at least 1 km. Within [minimumDeliveryChargesWithinKm],
  /// [minimumDeliveryCharges] is applied as a floor (e.g. 0.4 km â†’ â‚¹20 min).
  double _calculateDeliveryCharges({required double distance, required DeliveryCharge charge}) {
    final double safeDistance = (!distance.isFinite || distance < 0) ? 0.0 : distance;
    // Round UP; never bill 0 km for a delivery order (0.01 km â†’ 1 km).
    final int billableKm = maths.max(1, safeDistance.ceil());
    final double perKmRate = (charge.deliveryChargesPerKm ?? 0).toDouble();
    final double minimumCharge = (charge.minimumDeliveryCharges ?? 0).toDouble();
    final double withinKm = (charge.minimumDeliveryChargesWithinKm ?? 0).toDouble();
    final double calculatedCharge = billableKm * perKmRate;

    if (withinKm <= 0 || safeDistance <= withinKm || billableKm <= withinKm) {
      return maths.max(minimumCharge, calculatedCharge);
    }
    return calculatedCharge;
  }

  Future<void> calculatePrice() async {
    print("CartController.calculatePrice: Starting calculation...");
    print("  Cart items count: ${cartItem.length}");
    print("  Selected food type: ${selectedFoodType.value}");
    print("  Vendor ID: ${vendorModel.value.id}");
    print("  Vendor name: ${vendorModel.value.title}");
    print("  Settings check:");
    print("    taxScope: ${Constant.taxScope}");
    print("    packagingChargeEnable: ${Constant.packagingChargeEnable}");
    print("    platformFeeModel.enable: ${Constant.platformFeeModel?.enable}");
    print("    orderProductTaxList length: ${Constant.orderProductTaxList?.length ?? 0}");
    print("    driverDeliveryTaxList length: ${Constant.driverDeliveryTaxList?.length ?? 0}");
    
    // Reset values
    isEnableFreeDeliveryByAdmin.value = false;
    deliveryCharges.value = 0.0;
    subTotal.value = 0.0;
    couponAmount.value = 0.0;
    specialDiscountAmount.value = 0.0;

    productTaxAmount.value = 0.0;
    orderTaxAmount.value = 0.0;
    driverDeliveryTaxAmount.value = 0.0;
    packagingTaxAmount.value = 0.0;
    platformTaxAmount.value = 0.0;
    totalTaxAmount.value = 0.0;

    totalAmount.value = 0.0;
    packagingCharge.value = 0.0;
    platformFee.value = 0.0;

    /// ---------------- DELIVERY CHARGES ----------------
    if (cartItem.isNotEmpty) {
      if (selectedFoodType.value == "Delivery") {
        final addrLat = selectedAddress.value.location?.latitude ??
            Constant.selectedLocation.location?.latitude;
        final addrLng = selectedAddress.value.location?.longitude ??
            Constant.selectedLocation.location?.longitude;
        final vLat = vendorModel.value.latitude;
        final vLng = vendorModel.value.longitude;

        if (addrLat != null && addrLng != null && vLat != null && vLng != null) {
          totalDistance.value = Constant.getDistanceKm(
            lat1: addrLat.toString(),
            lng1: addrLng.toString(),
            lat2: vLat.toString(),
            lng2: vLng.toString(),
          );
        } else {
          totalDistance.value = 0.0;
        }

        if (vendorModel.value.isSelfDelivery == true && Constant.isSelfDeliveryFeature == true) {
          deliveryCharges.value = 0.0;
        } else {
          // Prefer global settings; fall back if vendor override is incomplete.
          DeliveryCharge charge = deliveryChargeModel.value;
          if (deliveryChargeModel.value.vendorCanModify == true && vendorModel.value.deliveryCharge != null) {
            final vendorCharge = vendorModel.value.deliveryCharge!;
            charge = DeliveryCharge(
              deliveryChargesPerKm: vendorCharge.deliveryChargesPerKm ?? charge.deliveryChargesPerKm,
              minimumDeliveryCharges: vendorCharge.minimumDeliveryCharges ?? charge.minimumDeliveryCharges,
              minimumDeliveryChargesWithinKm:
                  vendorCharge.minimumDeliveryChargesWithinKm ?? charge.minimumDeliveryChargesWithinKm,
              vendorCanModify: true,
            );
          }
          deliveryCharges.value = _calculateDeliveryCharges(
            distance: totalDistance.value,
            charge: charge,
          );
        }
        deliveryCharges.value = Constant.roundAmount(deliveryCharges.value);
      }
    }

    /// ---------------- PACKAGING & PLATFORM ----------------
    packagingCharge.value = Constant.roundAmount(
      Constant.packagingChargeEnable == true && vendorModel.value.packagingCharge != null
          ? (double.tryParse(vendorModel.value.packagingCharge ?? '') ?? 0.0)
          : 0.0,
    );

    platformFee.value = Constant.calculatePlatFormMeModel(platFromFeeModel: Constant.platformFeeModel);

    /// ---------------- SUBTOTAL ----------------
    for (var element in cartItem) {
      final discountVal = double.tryParse(element.discountPrice ?? '') ?? 0.0;
      final priceVal = double.tryParse(element.price ?? '') ?? 0.0;
      final price = discountVal > 0 ? discountVal : priceVal;

      final qty = double.tryParse('${element.quantity ?? ''}') ?? 0.0;
      final extras = double.tryParse(element.extrasPrice ?? '') ?? 0.0;

      subTotal.value += (price * qty) + (extras * qty);
    }
    subTotal.value = Constant.roundAmount(subTotal.value);
    print("  Subtotal calculated: ${subTotal.value}");
    print("  Delivery charges: ${deliveryCharges.value}");
    print("  Packaging charge enable: ${Constant.packagingChargeEnable}");
    print("  Vendor packaging charge: ${vendorModel.value.packagingCharge}");

    /// ---------------- ADMIN FREE DELIVERY ----------------
    if (freeDeliveryByAdminModel.value.isEnableFreeDelivery == true && deliveryCharges.value != 0.0) {
      final freeDistance = double.tryParse("${freeDeliveryByAdminModel.value.freeDeliveryDistance ?? 0.0}") ?? 0.0;
      final freeOver = double.tryParse("${freeDeliveryByAdminModel.value.freeDeliveryOver ?? 0.0}") ?? 0.0;
      if (totalDistance.value <= freeDistance || subTotal.value > freeOver) {
        isEnableFreeDeliveryByAdmin.value = true;
      }
    }

    /// ---------------- COUPON ----------------
    if (selectedCouponModel.value.id != null) {
      final minVal = double.tryParse(selectedCouponModel.value.minOrderValue ?? '') ?? 0.0;
      if (minVal > 0 && subTotal.value < minVal) {
        couponAmount.value = 0.0;
      } else {
        double calc = Constant.calculateDiscount(
          amount: subTotal.value.toString(),
          offerModel: selectedCouponModel.value,
        );
        final maxCap = double.tryParse(selectedCouponModel.value.maxDiscount ?? '') ?? 0.0;
        if (maxCap > 0 && calc > maxCap) {
          calc = maxCap;
        }
        couponAmount.value = calc;
      }
    }

    /// ---------------- SPECIAL DISCOUNT ----------------
    if (vendorModel.value.specialDiscountEnable == true && Constant.specialDiscountOffer == true) {
      final now = DateTime.now();
      final day = DateFormat('EEEE', 'en_US').format(now);
      final date = DateFormat('dd-MM-yyyy').format(now);

      for (var element in vendorModel.value.specialDiscount ?? []) {
        if (day == element.day.toString()) {
          for (var slot in element.timeslot ?? []) {
            if (slot.discountType == "delivery") {
              try {
                final start = DateFormat("dd-MM-yyyy HH:mm").parse("$date ${slot.from}");
                final end = DateFormat("dd-MM-yyyy HH:mm").parse("$date ${slot.to}");

                if (isCurrentDateInRange(start, end)) {
                  specialDiscount.value = double.tryParse('${slot.discount ?? ''}') ?? 0.0;
                  specialType.value = slot.type.toString();

                  specialDiscountAmount.value = Constant.roundAmount(slot.type == "percentage" ? (subTotal.value * specialDiscount.value / 100) : specialDiscount.value);
                }
              } catch (_) {}
            }
          }
        }
      }
    }

    /// ---------------- DISCOUNT RATIO ----------------
    final totalDiscount = Constant.roundAmount(couponAmount.value + specialDiscountAmount.value);
    double discountRatio = 0.0;

    if (subTotal.value > 0 && totalDiscount > 0) {
      discountRatio = (totalDiscount / subTotal.value).clamp(0.0, 1.0);
    }

    /// ---------------- PRODUCT TAX (AFTER DISCOUNT) ----------------
    if (Constant.taxScope == "product") {
      for (var element in cartItem) {
        final discountVal = double.tryParse(element.discountPrice ?? '') ?? 0.0;
        final priceVal = double.tryParse(element.price ?? '') ?? 0.0;
        final price = discountVal > 0 ? discountVal : priceVal;

        final qty = double.tryParse('${element.quantity ?? ''}') ?? 0.0;
        final extras = double.tryParse(element.extrasPrice ?? '') ?? 0.0;

        final itemAmount = (price * qty) + (extras * qty);
        final discountedItemAmount = itemAmount - (itemAmount * discountRatio);

        for (var taxElement in element.taxSetting ?? []) {
          if (taxElement.type == "fix") {
            productTaxAmount.value += Constant.calculateTax(
                  amount: discountedItemAmount.toString(),
                  taxModel: taxElement,
                ) *
                qty;
          } else {
            productTaxAmount.value += Constant.calculateTax(
              amount: discountedItemAmount.toString(),
              taxModel: taxElement,
            );
          }
        }
      }
    }

    /// ---------------- ORDER TAX ----------------
    if (Constant.taxScope == "order") {
      for (var taxElement in Constant.orderProductTaxList ?? []) {
        orderTaxAmount.value += Constant.calculateTax(
          amount: maths.max(0.0, subTotal.value - totalDiscount).toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- DELIVERY TAX ----------------
    if (selectedFoodType.value != 'TakeAway' && vendorModel.value.isSelfDelivery != true) {
      final effectiveDelivery = isEnableFreeDeliveryByAdmin.value ? 0.0 : deliveryCharges.value;
      for (var taxElement in Constant.driverDeliveryTaxList ?? []) {
        driverDeliveryTaxAmount.value += Constant.calculateTax(
          amount: effectiveDelivery.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PACKAGING TAX ----------------
    if (Constant.packagingChargeEnable == true && packagingCharge.value > 0) {
      for (var taxElement in Constant.packagingTaxList ?? []) {
        packagingTaxAmount.value += Constant.calculateTax(
          amount: packagingCharge.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PLATFORM TAX ----------------
    if (Constant.platformFeeModel?.enable == true && platformFee.value > 0) {
      for (var taxElement in Constant.platformTaxList ?? []) {
        platformTaxAmount.value += Constant.calculateTax(
          amount: platformFee.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- TOTAL ----------------
    productTaxAmount.value = Constant.roundAmount(productTaxAmount.value);
    orderTaxAmount.value = Constant.roundAmount(orderTaxAmount.value);
    driverDeliveryTaxAmount.value = Constant.roundAmount(driverDeliveryTaxAmount.value);
    packagingTaxAmount.value = Constant.roundAmount(packagingTaxAmount.value);
    platformTaxAmount.value = Constant.roundAmount(platformTaxAmount.value);
    totalTaxAmount.value = Constant.roundAmount(
      productTaxAmount.value + orderTaxAmount.value + driverDeliveryTaxAmount.value + packagingTaxAmount.value + platformTaxAmount.value,
    );

    deliveryTips.value = Constant.roundAmount(deliveryTips.value);
    totalAmount.value = Constant.roundAmount(
      maths.max(0.0, subTotal.value - totalDiscount) +
          totalTaxAmount.value +
          (isEnableFreeDeliveryByAdmin.value ? 0 : deliveryCharges.value) +
          deliveryTips.value +
          packagingCharge.value +
          platformFee.value,
    );

    print("CartController.calculatePrice: Calculation complete");
    print("  SubTotal: ${subTotal.value}");
    print("  Coupon Discount: ${couponAmount.value}");
    print("  Special Discount: ${specialDiscountAmount.value}");
    print("  Packaging Charge: ${packagingCharge.value}");
    print("  Delivery Fee: ${deliveryCharges.value}");
    print("  Delivery Tips: ${deliveryTips.value}");
    print("  Platform Fee: ${platformFee.value}");
    print("  Total Tax: ${totalTaxAmount.value}");
    print("  TOTAL AMOUNT: ${totalAmount.value}");

    await _applyServerQuote();
    getCashback();
  }

  int _quoteSeq = 0;

  /// The backend prices every order (delivery fee, platform fee, packaging, taxes and discounts
  /// come from the admin panel settings), so the cart shows the backend's quote instead of numbers
  /// worked out on the phone. The local calculation above stays as the fallback when offline.
  Future<void> _applyServerQuote() async {
    final seq = ++_quoteSeq;
    try {
      final vendorId = vendorModel.value.id;
      if (cartItem.isEmpty || vendorId == null || vendorId.isEmpty) return;
      final takeAway = selectedFoodType.value != 'Delivery';
      if (!takeAway && selectedAddress.value.location?.latitude == null) return;

      final q = OrderModel()
        ..vendorID = vendorId
        ..products = cartItem
        ..takeAway = takeAway
        ..address = selectedAddress.value
        ..couponCode = selectedCouponModel.value.code
        ..tipAmount = deliveryTips.value.toString()
        ..scheduleTime = deliveryType.value == "schedule" ? Timestamp.fromDate(scheduleDateTime.value) : null;
      final res = await ApiService().post(ApiConfig.orderQuote, q.toJson());
      if (seq != _quoteSeq) return; // a newer calculation is already running
      if (!ApiService().isSuccess(res)) {
        log('quote refused: ${res.statusCode} ${res.body}');
        return;
      }
      final d = ApiService().parseResponse(res);
      double n(String k) => double.tryParse('${d[k] ?? ''}') ?? 0.0;
      if (d['total'] == null) return;

      if (d['subTotal'] != null) {
        subTotal.value = Constant.roundAmount(n('subTotal'));
      }
      deliveryCharges.value = Constant.roundAmount(n('deliveryCharge'));
      isEnableFreeDeliveryByAdmin.value = d['isFreeDelivery'] == true;
      packagingCharge.value = Constant.roundAmount(n('packagingCharge'));
      platformFee.value = Constant.roundAmount(n('platformFee'));
      couponAmount.value = Constant.roundAmount(n('discount'));
      specialDiscountAmount.value = Constant.roundAmount(n('specialDiscountAmount'));
      totalTaxAmount.value = Constant.roundAmount(n('taxAmount'));
      totalAmount.value = Constant.roundAmount(n('total'));

      final rawLines = d['taxLines'];
      if (rawLines is List) {
        serverTaxLines.assignAll(
          rawLines.whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
        );
        double orderTax = 0.0;
        double deliveryTax = 0.0;
        double pkgTax = 0.0;
        double platTax = 0.0;
        for (final line in serverTaxLines) {
          final scope = '${line['scope'] ?? 'food'}'.toLowerCase();
          final amt = double.tryParse('${line['amount'] ?? 0}') ?? 0.0;
          if (scope == 'delivery') {
            deliveryTax += amt;
          } else if (scope == 'packaging') {
            pkgTax += amt;
          } else if (scope == 'platform') {
            platTax += amt;
          } else {
            orderTax += amt;
          }
        }
        orderTaxAmount.value = Constant.roundAmount(orderTax);
        driverDeliveryTaxAmount.value = Constant.roundAmount(deliveryTax);
        packagingTaxAmount.value = Constant.roundAmount(pkgTax);
        platformTaxAmount.value = Constant.roundAmount(platTax);
      }
      print("CartController: using backend quote, total ${totalAmount.value}");
    } catch (e) {
      log('quote error (using local numbers): $e');
    }
  }

  // Future<void> calculatePrice() async {
  //   deliveryCharges.value = 0.0;
  //   subTotal.value = 0.0;
  //   couponAmount.value = 0.0;
  //   specialDiscountAmount.value = 0.0;

  //   productTaxAmount.value = 0.0;
  //   orderTaxAmount.value = 0.0;
  //   driverDeliveryTaxAmount.value = 0.0;
  //   packagingTaxAmount.value = 0.0;
  //   totalTaxAmount.value = 0.0;
  //   platformTaxAmount.value = 0.0;

  //   totalAmount.value = 0.0;
  //   packagingCharge.value = 0.0;
  //   platformFee.value = 0.0;

  //   if (cartItem.isNotEmpty) {
  //     if (selectedFoodType.value == "Delivery") {
  //       totalDistance.value = double.parse(Constant.getDistance(
  //           lat1: selectedAddress.value.location!.latitude.toString(),
  //           lng1: selectedAddress.value.location!.longitude.toString(),
  //           lat2: vendorModel.value.latitude.toString(),
  //           lng2: vendorModel.value.longitude.toString()));
  //       if (vendorModel.value.isSelfDelivery == true && Constant.isSelfDeliveryFeature == true) {
  //         deliveryCharges.value = 0.0;
  //       } else if (deliveryChargeModel.value.vendorCanModify == false) {
  //         if (totalDistance.value > deliveryChargeModel.value.minimumDeliveryChargesWithinKm!) {
  //           deliveryCharges.value = totalDistance.value * deliveryChargeModel.value.deliveryChargesPerKm!;
  //         } else {
  //           deliveryCharges.value = (deliveryChargeModel.value.minimumDeliveryCharges)!.toDouble();
  //         }
  //       } else {
  //         if (vendorModel.value.deliveryCharge != null) {
  //           if (totalDistance.value > vendorModel.value.deliveryCharge!.minimumDeliveryChargesWithinKm!) {
  //             deliveryCharges.value = (totalDistance.value * vendorModel.value.deliveryCharge!.deliveryChargesPerKm!).toDouble();
  //           } else {
  //             deliveryCharges.value = vendorModel.value.deliveryCharge!.minimumDeliveryCharges!.toDouble();
  //           }
  //         } else {
  //           if (totalDistance.value > deliveryChargeModel.value.minimumDeliveryChargesWithinKm!) {
  //             deliveryCharges.value = (totalDistance.value * deliveryChargeModel.value.deliveryChargesPerKm!).toDouble();
  //           } else {
  //             deliveryCharges.value = deliveryChargeModel.value.minimumDeliveryCharges!.toDouble();
  //           }
  //         }
  //       }
  //     } else {
  //       deliveryCharges.value = 0.0;
  //     }
  //   }

  //   packagingCharge.value = vendorModel.value.packagingCharge != null ? double.parse(vendorModel.value.packagingCharge.toString()) : 0.0;

  //   platformFee.value = Constant.calculatePlatFormMeModel(platFromFeeModel: Constant.platformFeeModel);

  //   for (var element in cartItem) {
  //     if (double.parse(element.discountPrice.toString()) <= 0) {
  //       subTotal.value = subTotal.value +
  //           double.parse(element.price.toString()) * double.parse(element.quantity.toString()) +
  //           (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString()));

  //       if (Constant.taxScope == "product") {
  //         for (var taxElement in element.taxSetting!) {
  //           if (taxElement.type == "fix") {
  //             productTaxAmount.value = productTaxAmount.value +
  //                 Constant.calculateTax(
  //                         amount: (double.parse(element.price.toString()) * double.parse(element.quantity.toString()) +
  //                                 (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString())))
  //                             .toString(),
  //                         taxModel: taxElement) *
  //                     double.parse(element.quantity.toString());
  //           } else {
  //             productTaxAmount.value = productTaxAmount.value +
  //                 Constant.calculateTax(
  //                     amount: (double.parse(element.price.toString()) * double.parse(element.quantity.toString()) +
  //                             (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString())))
  //                         .toString(),
  //                     taxModel: taxElement);
  //           }
  //         }
  //       }
  //     } else {
  //       subTotal.value = subTotal.value +
  //           double.parse(element.discountPrice.toString()) * double.parse(element.quantity.toString()) +
  //           (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString()));
  //       if (Constant.taxScope == "product") {
  //         // ignore: unused_local_variable

  //         for (var taxElement in element.taxSetting!) {
  //           if (taxElement.type == "fix") {
  //             productTaxAmount.value = productTaxAmount.value +
  //                 Constant.calculateTax(
  //                         amount: (double.parse(element.price.toString()) * double.parse(element.quantity.toString()) +
  //                                 (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString())))
  //                             .toString(),
  //                         taxModel: taxElement) *
  //                     double.parse(element.quantity.toString());
  //           } else {
  //             productTaxAmount.value = productTaxAmount.value +
  //                 Constant.calculateTax(
  //                     amount: (double.parse(element.price.toString()) * double.parse(element.quantity.toString()) +
  //                             (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString())))
  //                         .toString(),
  //                     taxModel: taxElement);
  //           }
  //         }
  //       }
  //     }
  //   }

  //   if (freeDeliveryByAdminModel.value.isEnableFreeDelivery == true && (deliveryCharges.value != 0.0)) {
  //     if (totalDistance.value <= double.parse("${freeDeliveryByAdminModel.value.freeDeliveryDistance ?? 0.0}")) {
  //       isEnableFreeDeliveryByAdmin.value = true;
  //     } else if (subTotal.value > double.parse("${freeDeliveryByAdminModel.value.freeDeliveryOver ?? 0.0}")) {
  //       isEnableFreeDeliveryByAdmin.value = true;
  //     }
  //   }

  //   if (selectedCouponModel.value.id != null) {
  //     couponAmount.value = Constant.calculateDiscount(amount: subTotal.value.toString(), offerModel: selectedCouponModel.value);
  //   }

  //   if (vendorModel.value.specialDiscountEnable == true && Constant.specialDiscountOffer == true) {
  //     final now = DateTime.now();
  //     var day = DateFormat('EEEE', 'en_US').format(now);
  //     var date = DateFormat('dd-MM-yyyy').format(now);
  //     for (var element in vendorModel.value.specialDiscount!) {
  //       if (day == element.day.toString()) {
  //         if (element.timeslot!.isNotEmpty) {
  //           for (var element in element.timeslot!) {
  //             if (element.discountType == "delivery") {
  //               var start = DateFormat("dd-MM-yyyy HH:mm").parse("$date ${element.from}");
  //               var end = DateFormat("dd-MM-yyyy HH:mm").parse("$date ${element.to}");
  //               if (isCurrentDateInRange(start, end)) {
  //                 specialDiscount.value = double.parse(element.discount.toString());
  //                 specialType.value = element.type.toString();
  //                 if (element.type == "percentage") {
  //                   specialDiscountAmount.value = subTotal * specialDiscount.value / 100;
  //                 } else {
  //                   specialDiscountAmount.value = specialDiscount.value;
  //                 }
  //               }
  //             }
  //           }
  //         }
  //       }
  //     }
  //   } else {
  //     specialDiscount.value = double.parse("0");
  //     specialType.value = "amount";
  //   }

  //   if (Constant.taxScope == "order") {
  //     for (var taxElement in Constant.orderProductTaxList ?? []) {
  //       orderTaxAmount.value = orderTaxAmount.value + Constant.calculateTax(amount: (subTotal.value - couponAmount.value - specialDiscountAmount.value).toString(), taxModel: taxElement);
  //     }
  //   }

  //   if (selectedFoodType.value != 'TakeAway' && vendorModel.value.isSelfDelivery != true) {
  //     for (var taxElement in Constant.driverDeliveryTaxList ?? []) {
  //       driverDeliveryTaxAmount.value = driverDeliveryTaxAmount.value + Constant.calculateTax(amount: (deliveryCharges.value).toString(), taxModel: taxElement);
  //     }
  //   } else {
  //     driverDeliveryTaxAmount.value = 0.0;
  //   }

  //   if (Constant.packagingChargeEnable == true) {
  //     if (packagingCharge.value != 0.0) {
  //       for (var taxElement in Constant.packagingTaxList ?? []) {
  //         packagingTaxAmount.value = packagingTaxAmount.value + Constant.calculateTax(amount: (packagingCharge.value).toString(), taxModel: taxElement);
  //       }
  //     }
  //   } else {
  //     packagingTaxAmount.value = 0.0;
  //   }
  //   if (Constant.platformFeeModel?.enable == true) {
  //     if (platformFee.value != 0.0) {
  //       for (var taxElement in Constant.platformTaxList ?? []) {
  //         platformTaxAmount.value = platformTaxAmount.value + Constant.calculateTax(amount: (platformFee.value).toString(), taxModel: taxElement);
  //       }
  //     }
  //   } else {
  //     platformTaxAmount.value = 0.0;
  //   }

  //   print("::productTaxAmount.value ${productTaxAmount.value}");
  //   print("::orderTaxAmount.value ${orderTaxAmount.value}");
  //   print("::driverDeliveryTaxAmount.value ${driverDeliveryTaxAmount.value}");
  //   print("::packagingTaxAmount.value ${packagingTaxAmount.value}");
  //   log("::packagingTaxAmount.value ${productTaxAmount.value} + ${orderTaxAmount.value} + ${driverDeliveryTaxAmount.value} + ${packagingTaxAmount.value} + ${platformTaxAmount.value}");
  //   totalTaxAmount.value = productTaxAmount.value + orderTaxAmount.value + driverDeliveryTaxAmount.value + packagingTaxAmount.value + platformTaxAmount.value;

  //   print("::totalTaxAmounttotalTaxAmount.value ${totalTaxAmount.value}");
  //   if (isEnableFreeDeliveryByAdmin.value == false) {
  //     totalAmount.value =
  //         (subTotal.value - couponAmount.value - specialDiscountAmount.value) + totalTaxAmount.value + deliveryCharges.value + deliveryTips.value + packagingCharge.value + platformFee.value;
  //   } else {
  //     totalAmount.value = (subTotal.value - couponAmount.value - specialDiscountAmount.value) + totalTaxAmount.value + packagingCharge.value + platformFee.value;
  //   }
  //   getCashback();
  // }

  Future<void> getCashback() async {
    if (Constant.isCashbackActive == true) {
      final paymentMethod = selectedPaymentMethod.value;
      final orderTotal = subTotal.value;
      final now = DateTime.now();

      List<CashbackModel> eligibleCashbacks = [];
      double maxCashbackValue = 0.0;

      final cashbackModelList = await FireStoreUtils.getAllCashbak();

      for (final cashback in cashbackModelList) {
        final startDate = cashback.startDate;
        final endDate = cashback.endDate;

        if (startDate == null || endDate == null) continue;

        final withinDateRange = startDate.toDate().isBefore(now) && endDate.toDate().isAfter(now);
        final meetsMinAmount = orderTotal >= (cashback.minimumPurchaseAmount ?? 0);
        final allPayment = cashback.allPayment ?? false;
        final paymentMatch = allPayment || (cashback.paymentMethods ?? []).contains(paymentMethod);
        final allCustomer = cashback.allCustomer ?? false;
        final customerMatch = allCustomer || (cashback.customerIds ?? []).contains(FireStoreUtils.getCurrentUid());

        final redeemData = await FireStoreUtils.getRedeemedCashbacks(cashback.id ?? '');
        final underLimit = redeemData.length < (cashback.redeemLimit ?? 0);

        if (withinDateRange && meetsMinAmount && paymentMatch && customerMatch && underLimit) {
          eligibleCashbacks.add(cashback);
        }
      }
      bestCashback.value = CashbackModel();
      for (final cashback in eligibleCashbacks) {
        double cashbackValue = 0.0;

        if (cashback.cashbackType == 'Percent') {
          final percentage = cashback.cashbackAmount ?? 0.0;
          cashbackValue = (percentage / 100.0) * orderTotal;
        } else if (cashback.cashbackType == 'Fixed') {
          cashbackValue = cashback.cashbackAmount ?? 0.0;
        }

        final maxDiscount = cashback.maximumDiscount ?? cashbackValue;
        if (cashbackValue > maxDiscount) cashbackValue = maxDiscount;

        if (cashbackValue > maxCashbackValue) {
          maxCashbackValue = cashbackValue;
          bestCashback.value = cashback;
        }
      }

      if (bestCashback.value.id != null) {
        final cashbackValue = maxCashbackValue;
        isCashbackApply.value = true;
        bestCashback.value.cashbackValue = cashbackValue;
      } else {
        bestCashback.value = CashbackModel();
        isCashbackApply.value = false;
      }
    } else {
      bestCashback.value = CashbackModel();
      isCashbackApply.value = false;
    }
  }

  void addToCart({required CartProductModel cartProductModel, required bool isIncrement, required int quantity}) {
    if (isIncrement) {
      cartProvider.addToCart(Get.context!, cartProductModel, quantity);
    } else {
      cartProvider.removeFromCart(cartProductModel, quantity);
    }
    update();
  }

  List<CartProductModel> tempProduc = [];

  Future<void> placeOrder() async {
    if (!Constant.isValidIndianPincode(selectedAddress.value.pincode)) {
      // Recover pincode from locality text for older saved addresses when possible.
      final recovered = Constant.extractPincodeFromText(selectedAddress.value.locality);
      if (recovered != null) {
        selectedAddress.value.pincode = recovered;
      }
    }
    if (!Constant.isValidIndianPincode(selectedAddress.value.pincode)) {
      ShowToastDialog.showToast("Please update your delivery address with a valid 6-digit pincode");
      return;
    }
    ShowToastDialog.showLoader("Please wait");
    if (selectedPaymentMethod.value == PaymentGateway.wallet.name) {
      if (double.parse(userModel.value.walletAmount.toString()) >= totalAmount.value) {
        setOrder();
      } else {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("You don't have sufficient wallet balance to place order");
      }
    } else {
      setOrder();
    }
  }

  Future<OrderModel?> _buildAndValidateOrderModel() async {
    tempProduc.clear();
    if ((Constant.isSubscriptionModelApplied == true || Constant.adminCommission?.isEnabled == true) && vendorModel.value.subscriptionPlan != null) {
      final vender = await FireStoreUtils.getVendorById(vendorModel.value.id!);
      if (vender?.subscriptionTotalOrders == '0' || vender?.subscriptionTotalOrders == null) {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("This vendor has reached their maximum order capacity. Please select a different vendor or try again later.");
        return null;
      }
    }

    for (CartProductModel cartProduct in cartItem) {
      CartProductModel tempCart = cartProduct;
      if (cartProduct.extrasPrice == '0') {
        tempCart.extras = [];
      }
      tempProduc.add(tempCart);
    }

    Map<String, dynamic> specialDiscountMap = {'special_discount': specialDiscountAmount.value, 'special_discount_label': specialDiscount.value, 'specialType': specialType.value};

    OrderModel orderModel = OrderModel();
    orderModel.id = Constant.getOrderId();
    orderModel.address = selectedAddress.value;
    orderModel.authorID = FireStoreUtils.getCurrentUid();
    orderModel.author = userModel.value;
    orderModel.vendorID = vendorModel.value.id;
    orderModel.vendor = vendorModel.value;
    orderModel.adminCommission = vendorModel.value.adminCommission != null ? vendorModel.value.adminCommission!.amount : Constant.adminCommission!.amount;
    orderModel.adminCommissionType = vendorModel.value.adminCommission != null ? vendorModel.value.adminCommission!.commissionType : Constant.adminCommission!.commissionType;
    orderModel.status = Constant.orderPlaced;
    orderModel.discount = couponAmount.value;
    orderModel.couponId = selectedCouponModel.value.id;
    orderModel.paymentMethod = selectedPaymentMethod.value;
    if (selectedPaymentMethod.value == PaymentGateway.cashfree.name) {
      orderModel.paymentStatus = (verifiedCashfreeOrderId != null && verifiedCashfreeOrderId!.isNotEmpty) ? "PAID" : "PENDING";
      orderModel.paymentTransactionId = verifiedCashfreeOrderId;
    } else if (selectedPaymentMethod.value == PaymentGateway.cod.name) {
      orderModel.paymentStatus = "COD";
    } else {
      orderModel.paymentStatus = "PAID";
    }
    orderModel.products = cartItem;
    orderModel.specialDiscount = specialDiscountMap;
    orderModel.couponCode = selectedCouponModel.value.code;
    orderModel.deliveryCharge = deliveryCharges.value.toString();
    orderModel.tipAmount = deliveryTips.value.toString();
    orderModel.notes = reMarkController.value.text;
    orderModel.takeAway = selectedFoodType.value == "Delivery" ? false : true;
    orderModel.createdAt = Timestamp.now();
    orderModel.scheduleTime = deliveryType.value == "schedule" ? Timestamp.fromDate(scheduleDateTime.value) : null;
    orderModel.cashback = bestCashback.value.id == null ? null : bestCashback.value;
    orderModel.isFreeDelivery = isEnableFreeDeliveryByAdmin.value;
    orderModel.taxSetting = Constant.taxScope == "order" ? Constant.orderProductTaxList : [];
    orderModel.driverDeliveryTax = Constant.driverDeliveryTaxList;
    orderModel.packagingTax = Constant.packagingTaxList;
    orderModel.platformTax = Constant.platformTaxList;
    orderModel.taxScope = Constant.taxScope;
    orderModel.platformFee = platformFee.value.toString();
    orderModel.isPosOrder = false;
    orderModel.vendor?.packagingCharge = packagingCharge.value.toString();
    return orderModel;
  }

  Future<void> setOrder() async {
    ShowToastDialog.closeLoader();
    ShowToastDialog.showLoader("Please wait");
    final orderModel = await _buildAndValidateOrderModel();
    if (orderModel == null) return;

    // Online Cashfree: never mark paid without a verified gateway order id.
    if (selectedPaymentMethod.value == PaymentGateway.cashfree.name &&
        (verifiedCashfreeOrderId == null || verifiedCashfreeOrderId!.isEmpty)) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Payment not verified. Order was not placed.");
      return;
    }

    Constant.sendOrderEmail(orderModel: orderModel);
    await FireStoreUtils.setOrder(orderModel).then(
      (value) async {
        ShowToastDialog.closeLoader();
        if (value == true) {
          Get.off(const OrderPlacingScreen(), arguments: {"orderModel": orderModel});
        } else {
          ShowToastDialog.showToast(FireStoreUtils.lastOrderError ?? "We couldn't place your order. Please try again.");
        }
      },
    );
  }

  Rx<WalletSettingModel> walletSettingModel = WalletSettingModel().obs;
  Rx<CodSettingModel> cashOnDeliverySettingModel = CodSettingModel().obs;
  Rx<PayFastModel> payFastModel = PayFastModel().obs;
  Rx<MercadoPagoModel> mercadoPagoModel = MercadoPagoModel().obs;
  Rx<PayPalModel> payPalModel = PayPalModel().obs;
  Rx<StripeModel> stripeModel = StripeModel().obs;
  Rx<FlutterWaveModel> flutterWaveModel = FlutterWaveModel().obs;
  Rx<PayStackModel> payStackModel = PayStackModel().obs;
  Rx<PaytmModel> paytmModel = PaytmModel().obs;
  Rx<RazorPayModel> razorPayModel = RazorPayModel().obs;

  Rx<MidTrans> midTransModel = MidTrans().obs;
  Rx<OrangeMoney> orangeMoneyModel = OrangeMoney().obs;
  Rx<Xendit> xenditModel = Xendit().obs;
  Rx<MtnMomo> mtnMomoModel = MtnMomo().obs;
  Rx<PhonePe> phonePeModel = PhonePe().obs;
  Rx<Instamojo> instamojoModel = Instamojo().obs;
  Rx<Foloosi> foloosiModel = Foloosi().obs;
  Rx<PayMongo> payMongoModel = PayMongo().obs;
  Rx<Cashfree> cashfreeModel = Cashfree().obs;
  RxBool isLoading = true.obs;

  Future<void> getPaymentSettings() async {
    await FireStoreUtils.getPaymentSettingsData();
    _loadPref(Preferences.payFastSettings, (j) => payFastModel.value = PayFastModel.fromJson(j));
    _loadPref(Preferences.mercadoPago, (j) => mercadoPagoModel.value = MercadoPagoModel.fromJson(j));
    _loadPref(Preferences.paypalSettings, (j) => payPalModel.value = PayPalModel.fromJson(j));
    _loadPref(Preferences.stripeSettings, (j) => stripeModel.value = StripeModel.fromJson(j));
    _loadPref(Preferences.flutterWave, (j) => flutterWaveModel.value = FlutterWaveModel.fromJson(j));
    _loadPref(Preferences.payStack, (j) => payStackModel.value = PayStackModel.fromJson(j));
    _loadPref(Preferences.paytmSettings, (j) => paytmModel.value = PaytmModel.fromJson(j));
    _loadPref(Preferences.razorpaySettings, (j) => razorPayModel.value = RazorPayModel.fromJson(j));
    _loadPref(Preferences.midTransSettings, (j) => midTransModel.value = MidTrans.fromJson(j));
    _loadPref(Preferences.orangeMoneySettings, (j) => orangeMoneyModel.value = OrangeMoney.fromJson(j));
    _loadPref(Preferences.xenditSettings, (j) => xenditModel.value = Xendit.fromJson(j));
    _loadPref(Preferences.mtnMomoSettings, (j) => mtnMomoModel.value = MtnMomo.fromJson(j));
    _loadPref(Preferences.phonePaySettings, (j) => phonePeModel.value = PhonePe.fromJson(j));
    _loadPref(Preferences.instamojoSettings, (j) => instamojoModel.value = Instamojo.fromJson(j));
    _loadPref(Preferences.foloosiSettings, (j) => foloosiModel.value = Foloosi.fromJson(j));
    _loadPref(Preferences.payMongoSettings, (j) => payMongoModel.value = PayMongo.fromJson(j));
    _loadPref(Preferences.cashFreeSettings, (j) => cashfreeModel.value = Cashfree.fromJson(j));
    _loadPref(Preferences.walletSettings, (j) => walletSettingModel.value = WalletSettingModel.fromJson(j));
    _loadPref(Preferences.codSettings, (j) => cashOnDeliverySettingModel.value = CodSettingModel.fromJson(j));
    selectedPaymentMethod.value = _defaultEnabledPaymentMethod();
    isLoading.value = false;
  }

  void _loadPref(String key, void Function(Map<String, dynamic> json) apply) {
    final raw = Preferences.getString(key);
    if (raw.isEmpty) return;
    try {
      apply(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}
  }

  String _defaultEnabledPaymentMethod() {
    if (cashfreeModel.value.enable == true) return PaymentGateway.cashfree.name;
    if (cashOnDeliverySettingModel.value.isEnabled == true) return PaymentGateway.cod.name;
    if (walletSettingModel.value.isEnabled == true) return PaymentGateway.wallet.name;
    if (payStackModel.value.isEnable == true) return PaymentGateway.payStack.name;
    if (stripeModel.value.isEnabled == true) return PaymentGateway.stripe.name;
    if (razorPayModel.value.isEnabled == true) return PaymentGateway.razorpay.name;
    if (payPalModel.value.isEnabled == true) return PaymentGateway.paypal.name;
    if (flutterWaveModel.value.isEnable == true) return PaymentGateway.flutterWave.name;
    if (payFastModel.value.isEnable == true) return PaymentGateway.payFast.name;
    if (paytmModel.value.isEnabled == true) return PaymentGateway.paytm.name;
    if (mercadoPagoModel.value.isEnabled == true) return PaymentGateway.mercadoPago.name;
    if (midTransModel.value.enable == true) return PaymentGateway.midTrans.name;
    if (orangeMoneyModel.value.enable == true) return PaymentGateway.orangeMoney.name;
    if (xenditModel.value.enable == true) return PaymentGateway.xendit.name;
    if (mtnMomoModel.value.enable == true) return PaymentGateway.mtnMomo.name;
    if (phonePeModel.value.enable == true) return PaymentGateway.phonePe.name;
    if (instamojoModel.value.enable == true) return PaymentGateway.instamojo.name;
    if (foloosiModel.value.enable == true) return PaymentGateway.foloosi.name;
    if (payMongoModel.value.enable == true) return PaymentGateway.payMongo.name;
    return '';
  }

  // Strip
  Future<void> stripeMakePayment({required String amount}) async {
    log(double.parse(amount).toStringAsFixed(0));
    try {
      ShowToastDialog.showLoader("Please wait");
      await Stripe.instance.resetPaymentSheetCustomer();
      Map<String, dynamic>? paymentIntentData = await createStripeIntent(amount: amount);
      log("stripe Responce====>$paymentIntentData");
      if (paymentIntentData!.containsKey("error")) {
        Get.back();
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Something went wrong, please contact admin.");
      } else {
        await Stripe.instance.initPaymentSheet(
            paymentSheetParameters: SetupPaymentSheetParameters(
                paymentIntentClientSecret: paymentIntentData['client_secret'],
                allowsDelayedPaymentMethods: false,
                googlePay: const PaymentSheetGooglePay(
                  merchantCountryCode: 'US',
                  testEnv: true,
                  currencyCode: "USD",
                ),
                customFlow: true,
                style: ThemeMode.system,
                appearance: PaymentSheetAppearance(
                  colors: PaymentSheetAppearanceColors(
                    primary: AppThemeData.primary300,
                  ),
                ),
                merchantDisplayName: 'Foodie'));
        ShowToastDialog.closeLoader();
        await displayStripePaymentSheet(amount: amount);
      }
    } catch (e, s) {
      log("$e \n$s");
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("exception:$e \n$s");
    }
  }

  Future<void> displayStripePaymentSheet({required String amount}) async {
    try {
      await Stripe.instance.presentPaymentSheet();
      ShowToastDialog.showToast("Payment successfully");
      placeOrder();
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) {
        ShowToastDialog.showToast("Payment cancelled");
      } else {
        ShowToastDialog.showToast(e.error.localizedMessage ?? "Payment failed");
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString());
    }
  }

  Future<dynamic> createStripeIntent({required String amount}) async {
    try {
      Map<String, dynamic> body = {
        'amount': ((double.parse(amount) * 100).round()).toString(),
        'currency': "USD",
        'payment_method_types[]': 'card',
        "description": "Strip Payment",
        "shipping[name]": userModel.value.fullName(),
        "shipping[address][line1]": "510 Townsend St",
        "shipping[address][postal_code]": "98140",
        "shipping[address][city]": "San Francisco",
        "shipping[address][state]": "CA",
        "shipping[address][country]": "US",
      };
      var stripeSecret = stripeModel.value.stripeSecret;
      var response =
          await http.post(Uri.parse('https://api.stripe.com/v1/payment_intents'), body: body, headers: {'Authorization': 'Bearer $stripeSecret', 'Content-Type': 'application/x-www-form-urlencoded'});

      return jsonDecode(response.body);
    } catch (e) {
      ShowToastDialog.closeLoader();
      log(e.toString());
    }
  }

  //mercadoo
  Future<Null> mercadoPagoMakePayment({required BuildContext context, required String amount}) async {
    ShowToastDialog.showLoader("Please wait");
    final headers = {
      'Authorization': 'Bearer ${mercadoPagoModel.value.accessToken}',
      'Content-Type': 'application/json',
    };

    final body = jsonEncode({
      "items": [
        {
          "title": "Test",
          "description": "Test Payment",
          "quantity": 1,
          "currency_id": "BRL", // or your preferred currency
          "unit_price": double.parse(amount),
        }
      ],
      "payer": {"email": userModel.value.email},
      "back_urls": {
        "failure": "${Constant.globalUrl}payment/failure",
        "pending": "${Constant.globalUrl}payment/pending",
        "success": "${Constant.globalUrl}payment/success",
      },
      "auto_return": "approved" // Automatically return after payment is approved
    });

    final response = await http.post(
      Uri.parse("https://api.mercadopago.com/checkout/preferences"),
      headers: headers,
      body: body,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);

      Get.to(MercadoPagoScreen(initialURl: data['init_point']))!.then((value) {
        ShowToastDialog.closeLoader();
        if (value == true) {
          ShowToastDialog.showToast("Payment Successful!!");
          placeOrder();
        } else {
          ShowToastDialog.showToast("Payment UnSuccessful!!");
        }
      });
    } else {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Unable to initialize payment, credentials are invalid or not authorized.Please check credentials, environment (sandbox/live), and account region.");
      print('Error creating preference: ${response.body}');
      return null;
    }
  }

//Paypal
  void paypalPaymentSheet(String amount, context) {
    String amountData = double.parse(amount).toStringAsFixed(Constant.currencyModel?.decimalDigits ?? 2);
    ShowToastDialog.closeLoader();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (BuildContext context) => UsePaypal(
            sandboxMode: payPalModel.value.isLive == true ? false : true,
            clientId: payPalModel.value.paypalClient ?? '',
            secretKey: payPalModel.value.paypalSecret ?? '',
            returnURL: "com.parkme://paypalpay",
            cancelURL: "com.parkme://paypalpay",
            transactions: [
              {
                "amount": {
                  "total": amountData,
                  "currency": "USD",
                  "details": {"subtotal": amountData}
                },
              }
            ],
            note: "Contact us for any questions on your order.",
            onSuccess: (Map params) async {
              placeOrder();
              ShowToastDialog.showToast("Payment Successful!!");
            },
            onError: (error) {
              Get.back();
              ShowToastDialog.showToast("Payment UnSuccessful!!");
            },
            onCancel: (params) {
              Get.back();
              ShowToastDialog.showToast("Payment UnSuccessful!!");
            }),
      ),
    );
  }

  ///PayStack Payment Method
  Future<void> payStackPayment(String totalAmount) async {
    ShowToastDialog.showLoader("Please wait");
    await PayStackURLGen.payStackURLGen(amount: (double.parse(totalAmount) * 100).toStringAsFixed(0), currency: "ZAR", secretKey: payStackModel.value.secretKey.toString(), userModel: userModel.value)
        .then((value) async {
      if (value != null) {
        PayStackUrlModel payStackModel0 = value;
        Get.to<bool>(() => PayStackScreen(
              secretKey: payStackModel.value.secretKey ?? '',
              callBackUrl: payStackModel.value.callbackURL ?? '',
              initialURl: payStackModel0.data.authorizationUrl,
              amount: totalAmount,
              reference: payStackModel0.data.reference,
            ))?.then((value) {
          ShowToastDialog.closeLoader();
          if (value == true) {
            ShowToastDialog.showToast("Payment Successful!!");
            placeOrder();
          } else {
            ShowToastDialog.closeLoader();
            ShowToastDialog.showToast("Payment Unsuccessful!!");
          }
        });
      } else {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Something went wrong, please contact admin.");
      }
    });
  }

  //flutter wave Payment Method
  Future<Null> flutterWaveInitiatePayment({required BuildContext context, required String amount}) async {
    ShowToastDialog.showLoader("Please wait");
    final url = Uri.parse('https://api.flutterwave.com/v3/payments');
    final headers = {
      'Authorization': 'Bearer ${flutterWaveModel.value.secretKey}',
      'Content-Type': 'application/json',
    };

    final body = jsonEncode({
      "tx_ref": _ref,
      "amount": amount,
      "currency": "NGN",
      "redirect_url": "${Constant.globalUrl}payment/success",
      "payment_options": "ussd, card, barter, payattitude",
      "customer": {
        "email": userModel.value.email.toString(),
        "phonenumber": userModel.value.phoneNumber, // Add a real phone number
        "name": userModel.value.fullName(), // Add a real customer name
      },
      "customizations": {
        "title": "Payment for Services",
        "description": "Payment for XYZ services",
      }
    });

    final response = await http.post(url, headers: headers, body: body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      Get.to(MercadoPagoScreen(initialURl: data['data']['link']))!.then((value) {
        ShowToastDialog.closeLoader();
        if (value == true) {
          ShowToastDialog.showToast("Payment Successful!!");
          placeOrder();
        } else {
          ShowToastDialog.showToast("Payment UnSuccessful!!");
        }
      });
    } else {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Unable to initialize payment, credentials are invalid or not authorized.Please check credentials, environment (sandbox/live), and account region.");
      return null;
    }
  }

  String? _ref;

  void setRef() {
    maths.Random numRef = maths.Random();
    int year = DateTime.now().year;
    int refNumber = numRef.nextInt(20000);
    if (Platform.isAndroid) {
      _ref = "AndroidRef$year$refNumber";
    } else if (Platform.isIOS) {
      _ref = "IOSRef$year$refNumber";
    }
  }

  // payFast
  void payFastPayment({required BuildContext context, required String amount}) {
    ShowToastDialog.showLoader("Please wait");
    PayStackURLGen.getPayHTML(payFastSettingData: payFastModel.value, amount: amount.toString(), userModel: userModel.value).then((String? value) async {
      bool isDone = await Get.to(PayFastScreen(htmlData: value!, payFastSettingData: payFastModel.value));
      ShowToastDialog.closeLoader();
      if (isDone) {
        ShowToastDialog.showToast("Payment successfully");
        placeOrder();
      } else {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Payment Failed");
      }
    });
  }

  ///Paytm payment function
  Future<void> getPaytmCheckSum(context, {required double amount}) async {
    final String orderId = DateTime.now().millisecondsSinceEpoch.toString();
    String getChecksum = "${Constant.globalUrl}payments/getpaytmchecksum";

    final response = await http.post(
        Uri.parse(
          getChecksum,
        ),
        headers: {},
        body: {
          "mid": paytmModel.value.paytmMID.toString(),
          "order_id": orderId,
          "key_secret": paytmModel.value.pAYTMMERCHANTKEY.toString(),
        });

    final data = jsonDecode(response.body);
    await verifyCheckSum(checkSum: data["code"], amount: amount, orderId: orderId).then((value) {
      initiatePayment(amount: amount, orderId: orderId).then((value) {
        if (value != null) {
          String callback = "";
          if (paytmModel.value.isSandboxEnabled == true) {
            callback = "${callback}https://securegw-stage.paytm.in/theia/paytmCallback?ORDER_ID=$orderId";
          } else {
            callback = "${callback}https://securegw.paytm.in/theia/paytmCallback?ORDER_ID=$orderId";
          }

          GetPaymentTxtTokenModel result = value;
          startTransaction(context, txnTokenBy: result.body.txnToken, orderId: orderId, amount: amount, callBackURL: callback, isStaging: paytmModel.value.isSandboxEnabled);
        }
      });
    });
  }

  Future<void> startTransaction(context, {required String txnTokenBy, required orderId, required double amount, required callBackURL, required isStaging}) async {
    // try {
    //   var response = AllInOneSdk.startTransaction(
    //     paytmModel.value.paytmMID.toString(),
    //     orderId,
    //     amount.toString(),
    //     txnTokenBy,
    //     callBackURL,
    //     isStaging,
    //     true,
    //     true,
    //   );
    //
    //   response.then((value) {
    //     if (value!["RESPMSG"] == "Txn Success") {
    //       print("txt done!!");
    //       ShowToastDialog.showToast("Payment Successful!!");
    //       placeOrder();
    //     }
    //   }).catchError((onError) {
    //     if (onError is PlatformException) {
    //       Get.back();
    //
    //       ShowToastDialog.showToast(onError.message.toString());
    //     } else {
    //       log("======>>2");
    //       Get.back();
    //       ShowToastDialog.showToast(onError.message.toString());
    //     }
    //   });
    // } catch (err) {
    //   Get.back();
    //   ShowToastDialog.showToast(err.toString());
    // }
  }

  Future verifyCheckSum({required String checkSum, required double amount, required orderId}) async {
    String getChecksum = "${Constant.globalUrl}payments/validatechecksum";
    final response = await http.post(
        Uri.parse(
          getChecksum,
        ),
        headers: {},
        body: {
          "mid": paytmModel.value.paytmMID.toString(),
          "order_id": orderId,
          "key_secret": paytmModel.value.pAYTMMERCHANTKEY.toString(),
          "checksum_value": checkSum,
        });
    final data = jsonDecode(response.body);
    return data['status'];
  }

  Future<dynamic> initiatePayment({required double amount, required orderId}) async {
    String initiateURL = "${Constant.globalUrl}payments/initiatepaytmpayment";
    String callback = "";
    if (paytmModel.value.isSandboxEnabled == true) {
      callback = "${callback}https://securegw-stage.paytm.in/theia/paytmCallback?ORDER_ID=$orderId";
    } else {
      callback = "${callback}https://securegw.paytm.in/theia/paytmCallback?ORDER_ID=$orderId";
    }
    final response = await http.post(Uri.parse(initiateURL), headers: {}, body: {
      "mid": paytmModel.value.paytmMID,
      "order_id": orderId,
      "key_secret": paytmModel.value.pAYTMMERCHANTKEY,
      "amount": amount.toString(),
      "currency": "INR",
      "callback_url": callback,
      "custId": FireStoreUtils.getCurrentUid(),
      "issandbox": paytmModel.value.isSandboxEnabled == true ? "1" : "2",
    });
    log(response.body);
    final data = jsonDecode(response.body);
    if (data["body"]["txnToken"] == null || data["body"]["txnToken"].toString().isEmpty) {
      ShowToastDialog.showToast("something went wrong, please contact admin.");
      return null;
    }
    return GetPaymentTxtTokenModel.fromJson(data);
  }

  ///RazorPay payment function
  final Razorpay razorPay = Razorpay();

  void openCheckout({required amount, required orderId}) async {
    var options = {
      'key': razorPayModel.value.razorpayKey,
      'amount': amount * 100,
      'name': 'Foodie',
      'order_id': orderId,
      "currency": "INR",
      'description': 'wallet Topup',
      'retry': {'enabled': true, 'max_count': 1},
      'send_sms_hash': true,
      'prefill': {
        'contact': userModel.value.phoneNumber,
        'email': userModel.value.email,
      },
      'external': {
        'wallets': ['paytm']
      }
    };

    try {
      ShowToastDialog.closeLoader();
      razorPay.open(options);
    } catch (e) {
      ShowToastDialog.closeLoader();
      debugPrint('Error: $e');
    }
  }

  void handlePaymentSuccess(PaymentSuccessResponse response) {
    ShowToastDialog.showToast("Payment Successful!!");
    placeOrder();
  }

  void handleExternalWaller(ExternalWalletResponse response) {
    ShowToastDialog.showToast("Payment Processing!! via");
  }

  void handlePaymentError(PaymentFailureResponse response) {
    ShowToastDialog.showToast("Payment Failed!!");
  }

  bool isCurrentDateInRange(DateTime startDate, DateTime endDate) {
    final currentDate = DateTime.now();
    return currentDate.isAfter(startDate) && currentDate.isBefore(endDate);
  }

  //Midtrans payment
  Future<void> midtransMakePayment({required String amount, required BuildContext context}) async {
    ShowToastDialog.showLoader("Please wait");
    await createPaymentLink(amount: amount).then((url) async {
      if (url != '') {
        final result = await Get.to(() => MidtransScreen(initialURl: url));
        ShowToastDialog.closeLoader();
        if (result == true) {
          ShowToastDialog.showToast("Payment Successful!!");
          placeOrder();
        } else {
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Payment Failed or Cancelled!");
        }
      }
    });
  }

  Future<String> createPaymentLink({required var amount}) async {
    var ordersId = const Uuid().v1();
    final url = Uri.parse(midTransModel.value.isSandbox! ? 'https://api.sandbox.midtrans.com/v1/payment-links' : 'https://api.midtrans.com/v1/payment-links');

    final response = await http.post(
      url,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': generateBasicAuthHeader(midTransModel.value.serverKey!),
      },
      body: jsonEncode({
        'transaction_details': {
          'order_id': ordersId,
          'gross_amount': double.parse(amount.toString()).toInt(),
        },
        'usage_limit': 2,
        "callbacks": {"finish": "https://www.google.com?merchant_order_id=$ordersId"},
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final responseData = jsonDecode(response.body);
      return responseData['payment_url'];
    } else {
      ShowToastDialog.showToast("something went wrong, please contact admin.");
      return '';
    }
  }

  String generateBasicAuthHeader(String apiKey) {
    String credentials = '$apiKey:';
    String base64Encoded = base64Encode(utf8.encode(credentials));
    return 'Basic $base64Encoded';
  }

  //Orangepay payment
  static String accessToken = '';
  static String payToken = '';
  static String orderId = '';
  static String amount = '';

  Future<void> orangeMakePayment({required String amount, required BuildContext context}) async {
    reset();
    var id = const Uuid().v4();
    ShowToastDialog.showLoader("Please wait");
    var paymentURL = await fetchToken(context: context, orderId: id, amount: amount, currency: 'USD');
    if (paymentURL.toString() != '') {
      Get.to(() => OrangeMoneyScreen(
                initialURl: paymentURL,
                accessToken: accessToken,
                amount: amount,
                orangePay: orangeMoneyModel.value,
                orderId: orderId,
                payToken: payToken,
              ))!
          .then((value) {
        if (value == true) {
          ShowToastDialog.showToast("Payment Successful!!");
          placeOrder();
          ();
        }
      });
    } else {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Payment Unsuccessful!!");
    }
  }

  Future fetchToken({required String orderId, required String currency, required BuildContext context, required String amount}) async {
    String apiUrl = 'https://api.orange.com/oauth/v3/token';
    Map<String, String> requestBody = {
      'grant_type': 'client_credentials',
    };

    var response = await http.post(Uri.parse(apiUrl),
        headers: <String, String>{
          'Authorization': "Basic ${orangeMoneyModel.value.auth!}",
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json',
        },
        body: requestBody);

    // Handle the response

    if (response.statusCode == 200) {
      Map<String, dynamic> responseData = jsonDecode(response.body);

      accessToken = responseData['access_token'];
      // ignore: use_build_context_synchronously
      return await webpayment(context: context, amountData: amount, currency: currency, orderIdData: orderId);
    } else {
      ShowToastDialog.showToast("Something went wrong, please contact admin.");
      return '';
    }
  }

  Future webpayment({required String orderIdData, required BuildContext context, required String currency, required String amountData}) async {
    orderId = orderIdData;
    amount = amountData;
    String apiUrl = orangeMoneyModel.value.isSandbox! == true ? 'https://api.orange.com/orange-money-webpay/dev/v1/webpayment' : 'https://api.orange.com/orange-money-webpay/cm/v1/webpayment';
    Map<String, String> requestBody = {
      "merchant_key": orangeMoneyModel.value.merchantKey ?? '',
      "currency": orangeMoneyModel.value.isSandbox == true ? "OUV" : currency,
      "order_id": orderId,
      "amount": amount,
      "reference": 'Y-Note Test',
      "lang": "en",
      "return_url": orangeMoneyModel.value.returnUrl!.toString(),
      "cancel_url": orangeMoneyModel.value.cancelUrl!.toString(),
      "notif_url": orangeMoneyModel.value.notifUrl!.toString(),
    };

    var response = await http.post(
      Uri.parse(apiUrl),
      headers: <String, String>{'Authorization': 'Bearer $accessToken', 'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: json.encode(requestBody),
    );

    // Handle the response
    if (response.statusCode == 201) {
      Map<String, dynamic> responseData = jsonDecode(response.body);
      if (responseData['message'] == 'OK') {
        payToken = responseData['pay_token'];
        return responseData['payment_url'];
      } else {
        return '';
      }
    } else {
      ShowToastDialog.showToast("Something went wrong, please contact admin.");
      return '';
    }
  }

  static void reset() {
    accessToken = '';
    payToken = '';
    orderId = '';
    amount = '';
  }

  //XenditPayment
  Future<void> xenditPayment(context, amount) async {
    ShowToastDialog.showLoader("Please wait");
    await createXenditInvoice(amount: amount).then((model) async {
      if (model.id != null) {
        final result = await Get.to(() => XenditScreen(
              initialUrl: model.invoiceUrl ?? '',
              transId: model.id ?? '',
              apiKey: xenditModel.value.apiKey!.toString(),
            ));

        if (result == true) {
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Payment Successful!!");
          placeOrder();
        } else {
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Payment Failed or Cancelled!");
        }
      }
      ShowToastDialog.closeLoader();
    });
  }

  Future<XenditModel> createXenditInvoice({required var amount}) async {
    const url = 'https://api.xendit.co/v2/invoices';
    var headers = {
      'Content-Type': 'application/json',
      'Authorization': generateBasicAuthHeader(xenditModel.value.apiKey!.toString()),
      // 'Cookie': '__cf_bm=yERkrx3xDITyFGiou0bbKY1bi7xEwovHNwxV1vCNbVc-1724155511-1.0.1.1-jekyYQmPCwY6vIJ524K0V6_CEw6O.dAwOmQnHtwmaXO_MfTrdnmZMka0KZvjukQgXu5B.K_6FJm47SGOPeWviQ',
    };

    final body = jsonEncode({
      'external_id': const Uuid().v1(),
      'amount': amount,
      'payer_email': 'customer@domain.com',
      'description': 'Test - VA Successful invoice payment',
      'currency': 'IDR', //IDR, PHP, THB, VND, MYR
    });

    try {
      final response = await http.post(Uri.parse(url), headers: headers, body: body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        XenditModel model = XenditModel.fromJson(jsonDecode(response.body));
        return model;
      } else {
        return XenditModel();
      }
    } catch (e) {
      return XenditModel();
    }
  }

  bool isSelectedDateRestaurantOpen({required DateTime selectedDateTime}) {
    bool isOpen = false;
    final now = selectedDateTime;
    var day = DateFormat('EEEE', 'en_US').format(now);
    var date = DateFormat('dd-MM-yyyy').format(now);
    for (var element in vendorModel.value.workingHours!) {
      if (day == element.day.toString()) {
        if (element.timeslot!.isNotEmpty) {
          for (var element in element.timeslot!) {
            var start = DateFormat("dd-MM-yyyy HH:mm").parse("$date ${element.from}");
            var end = DateFormat("dd-MM-yyyy HH:mm").parse("$date ${element.to}");
            if (isCurrentDateInRange(start, end)) {
              isOpen = true;
            }
          }
        }
      }
    }
    return isOpen;
  }

  Future<void> mtnMomoMakePayment({required String amount}) async {
    ShowToastDialog.showLoader("Please wait..");
    try {
      var paymentURL = await MtnMomoController.apiuserAPI(mtnMomo: mtnMomoModel.value);
      if (paymentURL != '') {
        ShowToastDialog.closeLoader();
        Get.to(MtnPaymentScreen(
          mtnMomoSettingData: mtnMomoModel.value,
          amount: double.parse(amount),
          currency: 'EUR',
        ))?.then((value) {
          if (value) {
            ShowToastDialog.showToast("Payment Successful!!");
            placeOrder();
          } else {
            ShowToastDialog.showToast("Payment UnSuccessful!!");
          }
        });
      } else {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Payment UnSuccessful!!");
      }
    } catch (e, s) {
      ShowToastDialog.closeLoader();
      log("$e \n$s");
      ShowToastDialog.showToast("exception:$e \n$s");
    }
  }

  /// Last Cashfree order_id that passed Get Order == PAID (used when placing Tangzo order).
  String? verifiedCashfreeOrderId;

  Future<void> cashFreeMakePayment({required BuildContext context, required String amount, required String paymentDesc}) async {
    if (!Constant.isValidIndianPincode(selectedAddress.value.pincode)) {
      final recovered = Constant.extractPincodeFromText(selectedAddress.value.locality);
      if (recovered != null) {
        selectedAddress.value.pincode = recovered;
      }
    }
    if (!Constant.isValidIndianPincode(selectedAddress.value.pincode)) {
      ShowToastDialog.showToast("Please update your delivery address with a valid 6-digit pincode");
      return;
    }

    ShowToastDialog.showLoader("Please wait");
    verifiedCashfreeOrderId = null;

    final orderModel = await _buildAndValidateOrderModel();
    if (orderModel == null) return;

    // Order is created ONLY on the server after Cashfree confirms PAID.
    final cartPayload = orderModel.toJson();

    final started = await CashfreeService().startCheckoutPayment(
      createPayload: {
        'purpose': 'order_checkout',
        'cart': cartPayload,
      },
      onVerifying: () {
        ShowToastDialog.showLoader("Verifying payment...");
      },
      onSuccess: (gatewayOrderId, verifyResult) async {
        if (verifyResult['walletRefunded'] == true) {
          verifiedCashfreeOrderId = null;
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast(
            verifyResult['message']?.toString() ?? "Order could not be placed after payment. Amount refunded to your Tangzo wallet.",
          );
          return;
        }
        final createdOrderId = (verifyResult['orderId'] ?? (verifyResult['order'] is Map ? verifyResult['order']['id'] : null))?.toString();
        if (createdOrderId == null || createdOrderId.isEmpty) {
          verifiedCashfreeOrderId = null;
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Payment succeeded, please check your Orders tab shortly.");
          return;
        }
        verifiedCashfreeOrderId = gatewayOrderId;
        orderModel.id = createdOrderId;
        orderModel.paymentStatus = "PAID";
        orderModel.paymentTransactionId = gatewayOrderId;
        Constant.sendOrderEmail(orderModel: orderModel);
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Payment Successful!!");
        Get.off(const OrderPlacingScreen(), arguments: {"orderModel": orderModel});
      },
      onError: (message) {
        verifiedCashfreeOrderId = null;
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast(message);
      },
    );
    if (started) {
      ShowToastDialog.closeLoader();
    }
  }

  Future<void> makeInstamojoPayment({required String amount, required String paymentDesc}) async {
    try {
      ShowToastDialog.showLoader("Please wait");
      final token = await InstamojoService.getAccessToken(instamojoModel: instamojoModel.value);
      log("token :: $token");
      if (token == null) {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Unable to initialize payment, credentials are invalid or not authorized. Please check credentials, environment (sandbox/live), and account region.");
        throw Exception("Token is null");
      }

      final paymentUrl = await InstamojoService.createPaymentRequest(
        accessToken: token,
        amount: double.parse(amount).toStringAsFixed(2),
        purpose: paymentDesc,
      );

      if (paymentUrl != null && paymentUrl != 'null') {
        Get.to(WebUrlServiceScreen(initialURl: paymentUrl))?.then((value) {
          ShowToastDialog.closeLoader();
          if (value) {
            ShowToastDialog.showToast("Payment Successful!!");
            placeOrder();
          } else {
            ShowToastDialog.showToast("Payment UnSuccessful!!");
          }
        });
      } else {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("Unable to initialize payment, credentials are invalid or not authorized. Please check credentials, environment (sandbox/live), and account region.");
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Unable to initialize payment, credentials are invalid or not authorized. Please check credentials, environment (sandbox/live), and account region.");
      print("Payment Error: $e");
    }
  }

  // Future<void> makeFoloosiPayment({required String amount, required String paymentDesc}) async {
  //   if (foloosiModel.value.merchantKey == '' || foloosiModel.value.merchantKey?.isEmpty == true) {
  //     ShowToastDialog.showToast("Foloosi merchant key is missing or invalid.");
  //     return;
  //   }
  //   try {
  //     await FoloosiPlugins.init(json.encode({
  //       "merchantKey": foloosiModel.value.merchantKey,
  //       "customColor": "#1E8449",
  //     }));
  //
  //     FoloosiPlugins.setLogVisible(true);
  //
  //     final paymentData = {
  //       "orderId": "ORD${Constant.getUuid()}",
  //       "orderDescription": paymentDesc,
  //       "orderAmount": double.parse(amount),
  //       "country": "ARE",
  //       "currencyCode": "AED",
  //       "customer": {
  //         "name": userModel.value.fullName,
  //         "email": userModel.value.email,
  //         "mobile": userModel.value.phoneNumber,
  //       },
  //     };
  //
  //     final result = await FoloosiPlugins.makePayment(json.encode(paymentData));
  //
  //     if (result != null) {
  //       ShowToastDialog.showToast("Payment Successful!!");
  //       placeOrder();
  //     }
  //   } catch (e) {
  //     ShowToastDialog.showToast("Payment UnSuccessful!!");
  //   }
  // }

  Future<void> makePayMongoPayment({required String amount, required String paymentDesc}) async {
    try {
      ShowToastDialog.showLoader("Please wait");
      if (payMongoModel.value.secretKey == '') {
        ShowToastDialog.closeLoader();
        ShowToastDialog.showToast("PayMongo secret key is missing or invaild.");
        return;
      }
      PayMongoService service = PayMongoService();
      service.secretKey = payMongoModel.value.secretKey ?? '';

      final intentRes = await service.createPaymentIntent(amount: amount);

      String intentId = intentRes["data"]["id"];
      String clientKey = intentRes["data"]["attributes"]["client_key"];

      final methodRes = await service.createPaymentMethodGCash(userModel: userModel.value);
      String paymentMethodId = methodRes["data"]["id"];

      final attachRes = await service.attachPaymentMethod(
        intentId: intentId,
        paymentMethodId: paymentMethodId,
        clientKey: clientKey,
      );

      String redirectUrl = attachRes["data"]["attributes"]["next_action"]["redirect"]["url"];

      Get.to(WebUrlServiceScreen(initialURl: redirectUrl))!.then((value) {
        ShowToastDialog.closeLoader();
        if (value) {
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Payment Successful!!");
          placeOrder();
        } else {
          ShowToastDialog.closeLoader();
          ShowToastDialog.showToast("Payment UnSuccessful!!");
        }
      });
    } catch (e) {
      ShowToastDialog.closeLoader();
      print("Payment Error: $e");
    }
  }
}
