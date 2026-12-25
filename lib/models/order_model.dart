import 'package:customer/constant/constant.dart';
import 'package:customer/utils/timestamp.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/models/cashbackModel.dart';
import 'package:customer/models/driver_cashback_model.dart';
import 'package:customer/models/tax_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/models/vendor_model.dart';

class OrderModel {
  ShippingAddress? address;
  String? status;
  String? couponId;
  String? vendorID;
  String? driverID;
  num? discount;
  String? authorID;
  String? estimatedTimeToPrepare;
  Timestamp? createdAt;
  Timestamp? triggerDelivery;
  List<TaxModel>? taxSetting;
  List<TaxModel>? driverDeliveryTax;
  List<TaxModel>? packagingTax;
  List<TaxModel>? platformTax;
  String? paymentMethod;
  /// e.g. PAID / COD — set after gateway verification for online payments.
  String? paymentStatus;
  /// Gateway order / payment reference (e.g. Cashfree order_id).
  String? paymentTransactionId;
  List<CartProductModel>? products;
  String? adminCommissionType;
  VendorModel? vendor;
  String? id;
  String? adminCommission;
  String? couponCode;
  Map<String, dynamic>? specialDiscount;
  String? deliveryCharge;
  Timestamp? scheduleTime;
  String? tipAmount;
  String? notes;
  UserModel? author;
  UserModel? driver;
  bool? takeAway;
  List<dynamic>? rejectedByDrivers;
  CashbackModel? cashback;
  DriverCashbackModel? driverCashback;
  bool? isFreeDelivery;
  bool? isPosOrder;
  String? taxScope;
  String? platformFee;
  /// e.g. shiprocket / shiprocket_pending
  String? deliveryPartner;
  /// Finer step text from the backend (Order Ready, Driver at Restaurant, ...). status is unchanged.
  String? stageLabel;
  /// Totals the backend actually billed (null for orders without taxLines).
  double? serverTotal;
  double? serverTaxAmount;
  ShiprocketInfo? shiprocket;
  OrderModel(
      {this.address,
      this.status,
      this.couponId,
      this.vendorID,
      this.driverID,
      this.discount,
      this.authorID,
      this.estimatedTimeToPrepare,
      this.createdAt,
      this.triggerDelivery,
      this.taxSetting,
      this.paymentMethod,
      this.paymentStatus,
      this.paymentTransactionId,
      this.products,
      this.adminCommissionType,
      this.vendor,
      this.id,
      this.adminCommission,
      this.couponCode,
      this.specialDiscount,
      this.deliveryCharge,
      this.scheduleTime,
      this.tipAmount,
      this.notes,
      this.author,
      this.driver,
      this.takeAway,
      this.rejectedByDrivers,
      this.cashback,
      this.driverCashback,
      this.isFreeDelivery,
      this.driverDeliveryTax,
      this.packagingTax,
      this.platformTax,
      this.taxScope,
      this.platformFee,
      this.isPosOrder,
      this.deliveryPartner,
      this.shiprocket});

  bool get isShiprocketPartner {
    final p = deliveryPartner ?? '';
    return p == 'shiprocket' || p == 'shiprocket_pending' || p.startsWith('shiprocket');
  }

  /// Dialable phone for Tangzo / Shiprocket rider (customer → driver call).
  String? get deliveryPartnerCallPhone {
    final srPhone = shiprocket?.rider?.phone?.trim();
    if (srPhone != null && srPhone.isNotEmpty) return srPhone;
    final d = driver;
    if (d == null) return null;
    final phone = (d.phoneNumber ?? '').trim();
    if (phone.isEmpty) return null;
    if (phone.startsWith('+')) return phone;
    final cc = (d.countryCode ?? '').trim();
    if (cc.isEmpty) return phone;
    return '$cc$phone';
  }

  String get deliveryPartnerDisplayName {
    final srName = shiprocket?.rider?.name?.trim();
    if (srName != null && srName.isNotEmpty) return srName;
    final name = driver?.fullName().trim() ?? '';
    if (name.isNotEmpty) return name;
    if (isShiprocketPartner) return 'Shiprocket Rider';
    return 'Delivery Partner';
  }

  bool get hasDeliveryPartnerToCall {
    final phone = deliveryPartnerCallPhone;
    return phone != null && phone.isNotEmpty;
  }

  static String? _normalizeStatus(dynamic raw) {
    final s = raw?.toString();
    if (s == null || s.isEmpty) return s;
    const map = <String, String>{
      'ORDER_PLACED': Constant.orderPlaced,
      'ORDER_ACCEPTED': Constant.orderAccepted,
      'ORDER_REJECTED': Constant.orderRejected,
      'ORDER_CANCELLED': Constant.orderCancelled,
      'DRIVER_PENDING': Constant.driverPending,
      'DRIVER_ACCEPTED': 'Driver Accepted',
      'DRIVER_REJECTED': Constant.driverRejected,
      'ORDER_SHIPPED': Constant.orderShipped,
      'IN_TRANSIT': Constant.orderInTransit,
      'ORDER_COMPLETED': Constant.orderCompleted,
      'NO_RIDER': Constant.noRiderAvailable,
    };
    return map[s] ?? s;
  }

  OrderModel.fromJson(Map<String, dynamic> json) {
    address = json['address'] != null ? ShippingAddress.fromJson(json['address']) : null;
    status = _normalizeStatus(json['statusLabel'] ?? json['status']);
    couponId = json['couponId'];
    vendorID = json['vendorID'] ?? json['vendorId'];
    driverID = json['driverID'] ?? json['driverId'];
    discount = json['discount'] is num ? json['discount'] : num.tryParse('${json['discount'] ?? ''}');
    authorID = json['authorID'] ?? json['customerId'];
    estimatedTimeToPrepare = json['estimatedTimeToPrepare'];
    createdAt = Timestamp.parse(json['createdAt']);
    triggerDelivery = Timestamp.parse(json['triggerDelevery'] ?? json['triggerDelivery']) ?? Timestamp.now();
    paymentMethod = json['payment_method'] ?? json['paymentMethod'];
    paymentStatus = json['paymentStatus']?.toString();
    paymentTransactionId = json['paymentTransactionId']?.toString();
    final rawProducts = json['products'] ?? json['items'];
    products = <CartProductModel>[];
    if (rawProducts is List) {
      for (final v in rawProducts) {
        if (v is Map) {
          products!.add(CartProductModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    adminCommissionType = json['adminCommissionType'];
    vendor = json['vendor'] != null ? VendorModel.fromJson(json['vendor']) : null;
    id = json['id'];
    adminCommission = json['adminCommission']?.toString();
    couponCode = json['couponCode'];
    specialDiscount = json['specialDiscount'] is Map ? Map<String, dynamic>.from(json['specialDiscount']) : null;
    final rawDelivery = json['deliveryCharge']?.toString() ?? '';
    deliveryCharge = rawDelivery.isEmpty ? "0.0" : rawDelivery;
    scheduleTime = Timestamp.parse(json['scheduleTime']);
    final rawTip = (json['tip_amount'] ?? json['tipAmount'])?.toString() ?? '';
    tipAmount = rawTip.isEmpty ? "0.0" : rawTip;
    notes = json['notes'];
    final rawAuthor = json['author'] ?? json['customer'];
    author = rawAuthor is Map ? UserModel.fromJson(Map<String, dynamic>.from(rawAuthor)) : null;
    driver = json['driver'] != null ? UserModel.fromJson(json['driver']) : null;
    takeAway = json['takeAway'];
    rejectedByDrivers = json['rejectedByDrivers'] ?? [];
    cashback = json['cashback'] != null ? CashbackModel.fromJson(json['cashback']) : null;
    driverCashback = json['driverCashback'] != null ? DriverCashbackModel.fromJson(json['driverCashback']) : null;
    isFreeDelivery = json['isFreeDelivery'] ?? false;
    final rawTaxSetting = json['taxSetting'] ?? json['taxLines'];
    // Orders from the backend carry the taxes it actually charged in `taxLines` (each with a scope
    // and amount) plus the final `total`. Keep those so the order screens show the billed numbers.
    if (json['taxLines'] is List) {
      serverTaxAmount = double.tryParse(json['taxAmount']?.toString() ?? '');
      serverTotal = double.tryParse(json['total']?.toString() ?? '');
      final byScope = <String, List<TaxModel>>{};
      for (final v in json['taxLines'] as List) {
        if (v is! Map) continue;
        final map = Map<String, dynamic>.from(v);
        map['tax'] = map['tax']?.toString();
        map['enable'] = true;
        final scope = (map['scope'] ?? 'order').toString().toLowerCase();
        byScope.putIfAbsent(scope, () => <TaxModel>[]).add(TaxModel.fromJson(map));
      }
      driverDeliveryTax = byScope['delivery'] ?? <TaxModel>[];
      packagingTax = byScope['packaging'] ?? <TaxModel>[];
      platformTax = byScope['platform'] ?? <TaxModel>[];
      final orderLevel = <TaxModel>[...?byScope['order'], ...?byScope['food']];
      taxScope = 'order';
      taxSetting = orderLevel;
    }
    if (json['taxLines'] is! List && rawTaxSetting is List) {
      taxSetting = <TaxModel>[];
      for (final v in rawTaxSetting) {
        if (v is Map) {
          final map = Map<String, dynamic>.from(v);
          if (map['tax'] != null && map['tax'] is! String) {
            map['tax'] = map['tax'].toString();
          }
          taxSetting!.add(TaxModel.fromJson(map));
        }
      }
    }
    if (json['platformTax'] != null) {
      platformTax = <TaxModel>[];
      json['platformTax'].forEach((v) {
        platformTax!.add(TaxModel.fromJson(v));
      });
    }
    if (json['packagingTax'] != null) {
      packagingTax = <TaxModel>[];
      json['packagingTax'].forEach((v) {
        packagingTax!.add(TaxModel.fromJson(v));
      });
    }

    if (json['driverDeliveryTax'] != null) {
      driverDeliveryTax = <TaxModel>[];
      json['driverDeliveryTax'].forEach((v) {
        driverDeliveryTax!.add(TaxModel.fromJson(v));
      });
    }
    taxScope = json['taxScope'] ?? (json['taxLines'] is List ? 'order' : null);
    platformFee = json['platformFee']?.toString();
    isPosOrder = json['isPosOrder'] ?? false;
    deliveryPartner = json['deliveryPartner']?.toString();
    stageLabel = json['stageLabel']?.toString();
    final rawShiprocket = json['shiprocket'] ?? json['partnerData'];
    shiprocket = rawShiprocket is Map ? ShiprocketInfo.fromJson(Map<String, dynamic>.from(rawShiprocket)) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (vendorID != null && vendorID!.isNotEmpty) {
      data['vendorId'] = vendorID;
    }
    if (products != null) {
      data['items'] = products!.map((p) {
        final rawId = p.id ?? '';
        final parts = rawId.split('~');
        final productId = parts.first;
        final variantId = (p.variantInfo?.variantId != null && p.variantInfo!.variantId!.isNotEmpty)
            ? p.variantInfo!.variantId
            : (parts.length > 1 && parts.last.isNotEmpty ? parts.last : null);
        final addOns = p.extras?.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
        return <String, dynamic>{
          'productId': productId,
          'quantity': p.quantity ?? 1,
          if (variantId != null && variantId.isNotEmpty) 'variantId': variantId,
          if (addOns != null && addOns.isNotEmpty) 'addOns': addOns,
        };
      }).toList();
    }
    data['takeAway'] = takeAway ?? false;
    if (address != null && (takeAway != true)) {
      final addrMap = <String, dynamic>{};
      if (address!.address != null && address!.address!.isNotEmpty) {
        addrMap['address'] = address!.address;
      }
      if (address!.addressAs != null && address!.addressAs!.isNotEmpty) {
        addrMap['addressAs'] = address!.addressAs;
      }
      if (address!.landmark != null && address!.landmark!.isNotEmpty) {
        addrMap['landmark'] = address!.landmark;
      }
      if (address!.locality != null && address!.locality!.isNotEmpty) {
        addrMap['locality'] = address!.locality;
      }
      if (address!.pincode != null && address!.pincode!.isNotEmpty) {
        addrMap['pincode'] = address!.pincode;
      }
      if (address!.location?.latitude != null) {
        addrMap['latitude'] = address!.location!.latitude;
      }
      if (address!.location?.longitude != null) {
        addrMap['longitude'] = address!.location!.longitude;
      }
      if (addrMap.isNotEmpty) {
        data['address'] = addrMap;
      }
    }
    if (couponCode != null && couponCode!.isNotEmpty) {
      data['couponCode'] = couponCode;
    }
    data['tipAmount'] = num.tryParse(tipAmount ?? '0') ?? 0;
    if (scheduleTime != null) {
      data['scheduleTime'] = scheduleTime!.toDate().toUtc().toIso8601String();
    }
    if (paymentMethod != null && paymentMethod!.isNotEmpty) {
      data['paymentMethod'] = paymentMethod;
    }
    if (notes != null && notes!.isNotEmpty) {
      data['notes'] = notes;
    }
    if (createdAt != null) {
      data['createdAt'] = createdAt!.toDate().toUtc().toIso8601String();
    }
    if (triggerDelivery != null) {
      data['triggerDelivery'] = triggerDelivery!.toDate().toUtc().toIso8601String();
    }
    return data;
  }
}

class ShiprocketInfo {
  String? status;
  String? mode;
  dynamic shipmentId;
  dynamic srOrderId;
  String? awb;
  String? trackingUrl;
  String? pickupOtp;
  String? dropOtp;
  String? currentStatus;
  String? courierHint;
  ShiprocketRider? rider;

  ShiprocketInfo({
    this.status,
    this.mode,
    this.shipmentId,
    this.srOrderId,
    this.awb,
    this.trackingUrl,
    this.pickupOtp,
    this.dropOtp,
    this.currentStatus,
    this.courierHint,
    this.rider,
  });

  factory ShiprocketInfo.fromJson(Map<String, dynamic> json) {
    return ShiprocketInfo(
      status: json['status']?.toString(),
      mode: json['mode']?.toString(),
      shipmentId: json['shipmentId'],
      srOrderId: json['srOrderId'],
      awb: json['awb']?.toString(),
      trackingUrl: json['trackingUrl']?.toString() ?? json['tracking_url']?.toString(),
      pickupOtp: json['pickupOtp']?.toString() ?? json['pickup_otp']?.toString(),
      dropOtp: json['dropOtp']?.toString() ?? json['drop_otp']?.toString(),
      currentStatus: json['currentStatus']?.toString() ?? json['current_status']?.toString(),
      courierHint: json['courierHint']?.toString() ?? json['courierName']?.toString(),
      rider: json['rider'] != null ? ShiprocketRider.fromJson(Map<String, dynamic>.from(json['rider'] as Map)) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'mode': mode,
      'shipmentId': shipmentId,
      'srOrderId': srOrderId,
      'awb': awb,
      'trackingUrl': trackingUrl,
      'pickupOtp': pickupOtp,
      'dropOtp': dropOtp,
      'currentStatus': currentStatus,
      'courierHint': courierHint,
      if (rider != null) 'rider': rider!.toJson(),
    };
  }
}

class ShiprocketRider {
  String? name;
  String? phone;
  double? lat;
  double? lng;
  String? vehicleNumber;

  ShiprocketRider({this.name, this.phone, this.lat, this.lng, this.vehicleNumber});

  factory ShiprocketRider.fromJson(Map<String, dynamic> json) {
    return ShiprocketRider(
      name: json['name']?.toString(),
      phone: json['phone']?.toString(),
      lat: json['lat'] != null ? double.tryParse(json['lat'].toString()) : null,
      lng: json['lng'] != null ? double.tryParse(json['lng'].toString()) : null,
      vehicleNumber: json['vehicleNumber']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'lat': lat,
      'lng': lng,
      'vehicleNumber': vehicleNumber,
    };
  }
}
