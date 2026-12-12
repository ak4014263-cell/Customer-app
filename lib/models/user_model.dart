import 'package:customer/utils/timestamp.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/models/subscription_plan_model.dart';

class UserModel {
  String? id;
  String? firstName;
  String? lastName;
  String? email;
  String? profilePictureURL;
  String? fcmToken;
  String? countryCode;
  String? countryISOCode;
  String? phoneNumber;
  num? walletAmount;
  bool? active;
  bool? isActive;
  bool? isDocumentVerify;
  Timestamp? createdAt;
  String? role;
  UserLocation? location;
  UserBankDetails? userBankDetails;
  List<ShippingAddress>? shippingAddress;
  String? carName;
  String? carNumber;
  String? carPictureURL;
  List<dynamic>? inProgressOrderID;
  List<dynamic>? orderRequestData;
  String? vendorID;
  String? zoneId;
  num? rotation;
  String? appIdentifier;
  String? provider;
  String? subscriptionPlanId;
  Timestamp? subscriptionExpiryDate;
  SubscriptionPlanModel? subscriptionPlan;
  bool? isAutoVerify;

  UserModel(
      {this.id,
      this.firstName,
      this.lastName,
      this.active,
      this.isActive,
      this.isDocumentVerify,
      this.email,
      this.profilePictureURL,
      this.fcmToken,
      this.countryCode,
      this.countryISOCode,
      this.phoneNumber,
      this.walletAmount,
      this.createdAt,
      this.role,
      this.location,
      this.shippingAddress,
      this.carName,
      this.carNumber,
      this.carPictureURL,
      this.inProgressOrderID,
      this.orderRequestData,
      this.vendorID,
      this.zoneId,
      this.rotation,
      this.appIdentifier,
      this.provider,
      this.subscriptionPlanId,
      this.subscriptionExpiryDate,
      this.subscriptionPlan,
      this.isAutoVerify});

  String fullName() {
    return "${firstName ?? ''} ${lastName ?? ''}";
  }

  static num? _parseNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    if (value is String) return num.tryParse(value);
    return null;
  }

  static Timestamp? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value;
    if (value is String) {
      final dt = DateTime.tryParse(value);
      return dt != null ? Timestamp.fromDate(dt) : null;
    }
    if (value is int) {
      return Timestamp.fromMillisecondsSinceEpoch(value);
    }
    if (value is Map && value['_seconds'] is int) {
      return Timestamp(value['_seconds'] as int, (value['_nanoseconds'] as int?) ?? 0);
    }
    return null;
  }

  UserModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    email = json['email'];
    firstName = json['firstName'];
    lastName = json['lastName'];
    profilePictureURL = json['profilePictureURL'] ?? json['profilePictureUrl'];
    fcmToken = json['fcmToken'];
    countryCode = json['countryCode'];
    countryISOCode = json['countryISOCode'];
    phoneNumber = json['phoneNumber'];
    walletAmount = _parseNum(json['wallet_amount'] ?? json['walletAmount']) ?? 0;
    createdAt = _parseTimestamp(json['createdAt']);
    active = json['active'];
    isActive = json['isActive'];
    isDocumentVerify = json['isDocumentVerify'] ?? false;
    role = json['role'] ?? 'user';
    location = json['location'] != null ? UserLocation.fromJson(json['location']) : null;
    userBankDetails = json['userBankDetails'] != null ? UserBankDetails.fromJson(json['userBankDetails']) : null;
    final rawAddresses = json['shippingAddress'] ?? json['addresses'];
    if (rawAddresses is List) {
      shippingAddress = <ShippingAddress>[];
      for (final v in rawAddresses) {
        if (v is Map) {
          shippingAddress!.add(ShippingAddress.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    carName = json['carName'];
    carNumber = json['carNumber'];
    carPictureURL = json['carPictureURL'];
    inProgressOrderID = json['inProgressOrderID'];
    orderRequestData = json['orderRequestData'];
    vendorID = json['vendorID'] ?? '';
    zoneId = json['zoneId'] ?? '';
    rotation = _parseNum(json['rotation']);
    appIdentifier = json['appIdentifier'];
    provider = json['provider'];
    subscriptionPlanId = json['subscriptionPlanId'];
    subscriptionExpiryDate = _parseTimestamp(json['subscriptionExpiryDate']);
    subscriptionPlan = json['subscription_plan'] != null ? SubscriptionPlanModel.fromJson(json['subscription_plan']) : null;
    isAutoVerify = json['isAutoVerify'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['email'] = email;
    data['firstName'] = firstName;
    data['lastName'] = lastName;
    data['profilePictureURL'] = profilePictureURL;
    data['fcmToken'] = fcmToken;
    data['countryCode'] = countryCode;
    data['countryISOCode'] = countryISOCode;
    data['phoneNumber'] = phoneNumber;
    data['wallet_amount'] = walletAmount ?? 0;
    data['createdAt'] = createdAt;
    data['active'] = active;
    data['isActive'] = isActive;
    data['role'] = role;
    data['isDocumentVerify'] = isDocumentVerify;
    data['zoneId'] = zoneId;
    if (location != null) {
      data['location'] = location!.toJson();
      if (location!.latitude != null) {
        data['latitude'] = location!.latitude;
      }
      if (location!.longitude != null) {
        data['longitude'] = location!.longitude;
      }
    }
    if (userBankDetails != null) {
      data['userBankDetails'] = userBankDetails!.toJson();
    }
    if (shippingAddress != null) {
      data['shippingAddress'] = shippingAddress!.map((v) => v.toJson()).toList();
    }
    if (role == Constant.userRoleDriver) {
      data['vendorID'] = vendorID;
      data['carName'] = carName;
      data['carNumber'] = carNumber;
      data['carPictureURL'] = carPictureURL;
      data['inProgressOrderID'] = inProgressOrderID;
      data['orderRequestData'] = orderRequestData;
      data['rotation'] = rotation;
    }
    if (role == Constant.userRoleVendor) {
      data['vendorID'] = vendorID;
      data['subscriptionPlanId'] = subscriptionPlanId;
      data['subscriptionExpiryDate'] = subscriptionExpiryDate;
      data['subscription_plan'] = subscriptionPlan?.toJson();
    }
    data['appIdentifier'] = appIdentifier;
    data['provider'] = provider;
    data['isAutoVerify'] = isAutoVerify;
    return data;
  }
}

class UserLocation {
  double? latitude;
  double? longitude;

  UserLocation({this.latitude, this.longitude});

  UserLocation.fromJson(Map<String, dynamic> json) {
    latitude = UserModel._parseNum(json['latitude'])?.toDouble();
    longitude = UserModel._parseNum(json['longitude'])?.toDouble();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    return data;
  }
}

class ShippingAddress {
  String? id;
  String? address;
  String? addressAs;
  String? landmark;
  String? locality;
  /// Indian pincode (6 digits). Required for Shiprocket hyperlocal assignment.
  String? pincode;
  UserLocation? location;
  bool? isDefault;

  ShippingAddress({this.address, this.landmark, this.locality, this.location, this.isDefault, this.addressAs, this.id, this.pincode});

  ShippingAddress.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    address = json['address'];
    landmark = json['landmark'];
    locality = json['locality'];
    isDefault = json['isDefault'];
    addressAs = json['addressAs'];
    pincode = json['pincode']?.toString() ?? json['postalCode']?.toString();
    if (json['location'] is Map) {
      location = UserLocation.fromJson(Map<String, dynamic>.from(json['location']));
    } else if (json['latitude'] != null && json['longitude'] != null) {
      location = UserLocation(
        latitude: UserModel._parseNum(json['latitude'])?.toDouble(),
        longitude: UserModel._parseNum(json['longitude'])?.toDouble(),
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['address'] = address;
    data['landmark'] = landmark;
    data['locality'] = locality;
    data['isDefault'] = isDefault;
    data['addressAs'] = addressAs;
    if (pincode != null && pincode!.isNotEmpty) {
      data['pincode'] = pincode;
    }
    if (location != null) {
      data['location'] = location!.toJson();
      if (location!.latitude != null) {
        data['latitude'] = location!.latitude;
      }
      if (location!.longitude != null) {
        data['longitude'] = location!.longitude;
      }
    }
    return data;
  }

  String getFullAddress() {
    return '${address == null || address!.isEmpty ? "" : address} $locality ${landmark == null || landmark!.isEmpty ? "" : landmark.toString()}';
  }
}

class UserBankDetails {
  String bankName;
  String branchName;
  String holderName;
  String accountNumber;
  String otherDetails;

  UserBankDetails({
    this.bankName = '',
    this.otherDetails = '',
    this.branchName = '',
    this.accountNumber = '',
    this.holderName = '',
  });

  factory UserBankDetails.fromJson(Map<String, dynamic> parsedJson) {
    return UserBankDetails(
      bankName: parsedJson['bankName'] ?? '',
      branchName: parsedJson['branchName'] ?? '',
      holderName: parsedJson['holderName'] ?? '',
      accountNumber: parsedJson['accountNumber'] ?? '',
      otherDetails: parsedJson['otherDetails'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bankName': bankName,
      'branchName': branchName,
      'holderName': holderName,
      'accountNumber': accountNumber,
      'otherDetails': otherDetails,
    };
  }
}
