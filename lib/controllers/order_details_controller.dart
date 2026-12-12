import 'package:customer/constant/constant.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/models/order_model.dart';
import 'package:customer/services/cart_provider.dart';
import 'package:customer/services/socket_service.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:get/get.dart';

class OrderDetailsController extends GetxController {
  RxBool isLoading = true.obs;

  void Function()? _stopOrderUpdates;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  @override
  void onClose() {
    _stopOrderUpdates?.call();
    super.onClose();
  }

  Rx<OrderModel> orderModel = OrderModel().obs;

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      orderModel.value = argumentData['orderModel'];
    }
    calculatePrice();
    update();
    _listenForStatusChanges();
  }

  /// Shows status changes (accepted, picked up, delivered ...) as they happen, with no refresh.
  Future<void> _listenForStatusChanges() async {
    final orderId = orderModel.value.id;
    if (orderId == null || orderId.isEmpty) return;
    _stopOrderUpdates?.call();
    _stopOrderUpdates = SocketService().onOrderUpdate((data) {
      if (data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      if (map['id']?.toString() != orderId) return;
      try {
        // Prices are fixed once an order is placed, so only the order itself is replaced;
        // calculatePrice() is not run again because its tax total accumulates.
        orderModel.value = OrderModel.fromJson(map);
        update();
      } catch (_) {}
    });
    await SocketService().connect();
    SocketService().subscribeOrder(orderId);
  }

  RxDouble totalDistance = 0.0.obs;
  RxDouble deliveryCharges = 0.0.obs;
  RxDouble deliveryTips = 0.0.obs;
  RxDouble subTotal = 0.0.obs;
  RxDouble packagingCharge = 0.0.obs;
  RxDouble platformFee = 0.0.obs;
  RxDouble couponAmount = 0.0.obs;
  RxDouble specialDiscountAmount = 0.0.obs;
  RxDouble productTaxAmount = 0.0.obs;
  RxDouble orderTaxAmount = 0.0.obs;
  RxDouble driverDeliveryTaxAmount = 0.0.obs;
  RxDouble packagingTaxAmount = 0.0.obs;
  RxDouble platformTaxAmount = 0.0.obs;
  RxDouble totalTaxAmount = 0.0.obs;
  RxDouble taxAmount = 0.0.obs;
  RxDouble totalAmount = 0.0.obs;

  Future<void> calculatePrice() async {
    // Reset
    subTotal.value = 0.0;
    specialDiscountAmount.value = 0.0;
    couponAmount.value = 0.0;

    productTaxAmount.value = 0.0;
    orderTaxAmount.value = 0.0;
    driverDeliveryTaxAmount.value = 0.0;
    packagingTaxAmount.value = 0.0;
    platformTaxAmount.value = 0.0;
    totalTaxAmount.value = 0.0;

    /// ---------------- SUBTOTAL ----------------
    for (var element in orderModel.value.products ?? []) {
      final double discountVal = double.tryParse('${element.discountPrice ?? ''}') ?? 0.0;
      final double priceVal = double.tryParse('${element.price ?? ''}') ?? 0.0;
      final double price = (discountVal > 0) ? discountVal : priceVal;

      final double qty = double.tryParse('${element.quantity ?? ''}') ?? 0.0;
      final double extras = double.tryParse('${element.extrasPrice ?? ''}') ?? 0.0;

      subTotal.value += (price * qty) + (extras * qty);
    }
    subTotal.value = Constant.roundAmount(subTotal.value);

    /// ---------------- DISCOUNTS ----------------
    couponAmount.value = Constant.roundAmount(double.tryParse('${orderModel.value.discount ?? ''}') ?? 0.0);

    if (orderModel.value.specialDiscount != null && orderModel.value.specialDiscount!['special_discount'] != null) {
      specialDiscountAmount.value = Constant.roundAmount(double.tryParse('${orderModel.value.specialDiscount!['special_discount'] ?? ''}') ?? 0.0);
    }

    if (orderModel.value.taxSetting != null) {
      for (var element in orderModel.value.taxSetting!) {
        taxAmount.value =
            taxAmount.value + Constant.calculateTax(amount: (subTotal.value - (double.tryParse('${orderModel.value.discount ?? ''}') ?? 0.0) - specialDiscountAmount.value).toString(), taxModel: element);
      }
    }

    final double totalDiscount = Constant.roundAmount(couponAmount.value + specialDiscountAmount.value);

    /// ---------------- DISCOUNT RATIO ----------------
    double discountRatio = 0.0;
    if (subTotal.value > 0 && totalDiscount > 0) {
      discountRatio = totalDiscount / subTotal.value;
    }

    /// ---------------- PRODUCT TAX (AFTER DISCOUNT) ----------------
    if (orderModel.value.taxScope == "product") {
      for (var element in orderModel.value.products ?? []) {
        final double discountVal = double.tryParse('${element.discountPrice ?? ''}') ?? 0.0;
        final double priceVal = double.tryParse('${element.price ?? ''}') ?? 0.0;
        final double price = (discountVal > 0) ? discountVal : priceVal;

        final double qty = double.tryParse('${element.quantity ?? ''}') ?? 0.0;
        final double extras = double.tryParse('${element.extrasPrice ?? ''}') ?? 0.0;

        final double itemAmount = (price * qty) + (extras * qty);

        final double discountedItemAmount = itemAmount - (itemAmount * discountRatio);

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

    /// ---------------- ORDER LEVEL TAX ----------------
    if (orderModel.value.taxScope == "order") {
      for (var taxElement in orderModel.value.taxSetting ?? []) {
        orderTaxAmount.value += Constant.calculateTax(
          amount: (subTotal.value - totalDiscount).toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- OTHER CHARGES ----------------
    deliveryCharges.value = Constant.roundAmount(double.tryParse('${orderModel.value.deliveryCharge ?? 0}') ?? 0.0);

    deliveryTips.value = Constant.roundAmount(double.tryParse('${orderModel.value.tipAmount ?? 0}') ?? 0.0);

    packagingCharge.value = Constant.roundAmount(double.tryParse('${orderModel.value.vendor?.packagingCharge ?? 0}') ?? 0.0);

    platformFee.value = Constant.roundAmount(double.tryParse(orderModel.value.platformFee ?? '0.0') ?? 0.0);

    /// ---------------- DELIVERY TAX ----------------
    if (orderModel.value.takeAway != true && orderModel.value.vendor?.isSelfDelivery != true) {
      for (var taxElement in orderModel.value.driverDeliveryTax ?? []) {
        driverDeliveryTaxAmount.value += Constant.calculateTax(
          amount: deliveryCharges.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PACKAGING TAX ----------------
    if (packagingCharge.value > 0) {
      for (var taxElement in orderModel.value.packagingTax ?? []) {
        packagingTaxAmount.value += Constant.calculateTax(
          amount: packagingCharge.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PLATFORM TAX ----------------
    if (platformFee.value > 0) {
      for (var taxElement in orderModel.value.platformTax ?? []) {
        platformTaxAmount.value += Constant.calculateTax(
          amount: platformFee.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- TOTAL TAX ----------------
    productTaxAmount.value = Constant.roundAmount(productTaxAmount.value);
    orderTaxAmount.value = Constant.roundAmount(orderTaxAmount.value);
    driverDeliveryTaxAmount.value = Constant.roundAmount(driverDeliveryTaxAmount.value);
    packagingTaxAmount.value = Constant.roundAmount(packagingTaxAmount.value);
    platformTaxAmount.value = Constant.roundAmount(platformTaxAmount.value);
    totalTaxAmount.value = Constant.roundAmount(
      productTaxAmount.value + orderTaxAmount.value + driverDeliveryTaxAmount.value + packagingTaxAmount.value + platformTaxAmount.value,
    );

    /// ---------------- FINAL TOTAL ----------------
    totalAmount.value = Constant.roundAmount(
      (subTotal.value - totalDiscount) +
          totalTaxAmount.value +
          (orderModel.value.isFreeDelivery == true ? 0 : deliveryCharges.value) +
          deliveryTips.value +
          packagingCharge.value +
          platformFee.value,
    );

    // The backend already priced this order (delivery charge, taxes, platform fee from the admin
    // settings). Show exactly what was billed instead of re-deriving it on the phone.
    if (orderModel.value.serverTotal != null) {
      if (orderModel.value.serverTaxAmount != null) {
        totalTaxAmount.value = Constant.roundAmount(orderModel.value.serverTaxAmount!);
      }
      totalAmount.value = Constant.roundAmount(orderModel.value.serverTotal!);
    }

    isLoading.value = false;
  }

  final CartProvider cartProvider = CartProvider();

  void addToCart({required CartProductModel cartProductModel}) {
    cartProvider.addToCart(Get.context!, cartProductModel, cartProductModel.quantity!);
    update();
  }

  Future<bool> hasAnyPublishedProduct(List<CartProductModel>? products) async {
    if (products == null || products.isEmpty) return false;
    for (final item in products) {
      final productId = (item.id ?? '').split('~').first;
      final product = await FireStoreUtils.getProductById(productId);
      if (product == null || product.publish == false) {
        return false;
      }
    }
    return true;
  }
}
