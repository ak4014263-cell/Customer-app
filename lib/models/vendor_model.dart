import 'package:customer/utils/timestamp.dart';
import 'package:customer/models/admin_commission.dart';
import 'package:customer/models/subscription_plan_model.dart';

class VendorModel {
  String? author;
  bool? dineInActive;
  String? openDineTime;
  List<dynamic>? categoryID;
  String? id;
  String? categoryPhoto;
  List<dynamic>? restaurantMenuPhotos;
  List<WorkingHours>? workingHours;
  String? location;
  String? fcmToken;
  G? g;
  bool? hidephotos;
  bool? reststatus;
  /// Owner account enabled in admin (`users.active` denormalized onto vendors).
  /// When false, restaurant must not appear in customer lists.
  bool? active;
  Filters? filters;
  AdminCommission? adminCommission;
  String? photo;
  String? description;
  num? walletAmount;
  String? closeDineTime;
  String? zoneId;
  Timestamp? createdAt;
  double? longitude;
  bool? enabledDiveInFuture;
  String? restaurantCost;
  DeliveryCharge? deliveryCharge;
  String? authorProfilePic;
  String? authorName;
  String? phonenumber;
  List<SpecialDiscount>? specialDiscount;
  bool? specialDiscountEnable;
  GeoPoint? coordinates;
  num? reviewsSum;
  num? reviewsCount;
  List<dynamic>? photos;
  String? title;
  List<dynamic>? categoryTitle;
  double? latitude;
  String? subscriptionPlanId;
  Timestamp? subscriptionExpiryDate;
  SubscriptionPlanModel? subscriptionPlan;
  String? subscriptionTotalOrders;
  bool? isSelfDelivery;
  String? packagingCharge;
  /// Bumped by restaurant app on menu create/update/delete/publish changes.
  /// Used by customer menu cache invalidation without an extra Firestore round-trip
  /// when the vendor document is already in memory (home/geo list).
  int? menuVersion;
  Timestamp? menuUpdatedAt;

  VendorModel(
      {this.author,
      this.dineInActive,
      this.openDineTime,
      this.categoryID,
      this.id,
      this.categoryPhoto,
      this.restaurantMenuPhotos,
      this.workingHours,
      this.location,
      this.fcmToken,
      this.g,
      this.hidephotos,
      this.reststatus,
      this.active,
      this.filters,
      this.reviewsCount,
      this.photo,
      this.description,
      this.walletAmount,
      this.closeDineTime,
      this.zoneId,
      this.createdAt,
      this.longitude,
      this.enabledDiveInFuture,
      this.restaurantCost,
      this.deliveryCharge,
      this.adminCommission,
      this.authorProfilePic,
      this.authorName,
      this.phonenumber,
      this.specialDiscount,
      this.specialDiscountEnable,
      this.coordinates,
      this.reviewsSum,
      this.photos,
      this.title,
      this.categoryTitle,
      this.latitude,
      this.subscriptionPlanId,
      this.subscriptionExpiryDate,
      this.subscriptionPlan,
      this.subscriptionTotalOrders,
      this.isSelfDelivery,
      this.packagingCharge,
      this.menuVersion,
      this.menuUpdatedAt});

  static Timestamp? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value;
    if (value is String) {
      final dt = DateTime.tryParse(value);
      return dt != null ? Timestamp.fromDate(dt) : null;
    }
    if (value is num) {
      return Timestamp.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is Map) {
      final secs = value['seconds'] ?? value['_seconds'];
      final nanos = value['nanoseconds'] ?? value['_nanoseconds'] ?? 0;
      if (secs is num) {
        return Timestamp(secs.toInt(), (nanos is num) ? nanos.toInt() : 0);
      }
    }
    return null;
  }

  static num? _parseNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    return num.tryParse(value.toString());
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List<dynamic> _parseList(dynamic value) {
    if (value is List) return value;
    return [];
  }

  VendorModel.fromJson(Map<String, dynamic> json) {
    author = json['author'] ?? json['ownerId'];
    dineInActive = json['dine_in_active'] ?? json['dineInActive'];
    openDineTime = json['openDineTime'];
    if (json['categoryID'] is List) {
      categoryID = json['categoryID'];
    } else if (json['categories'] is List) {
      categoryID = (json['categories'] as List)
          .map((c) => c is Map ? (c['id'] ?? c['categoryId']) : c)
          .where((id) => id != null)
          .toList();
    } else {
      categoryID = [];
    }
    id = json['id']?.toString();
    categoryPhoto = json['categoryPhoto'];
    restaurantMenuPhotos = _parseList(json['restaurantMenuPhotos'] ?? json['menuPhotos']);
    if (json['workingHours'] is List) {
      workingHours = <WorkingHours>[];
      for (final v in json['workingHours']) {
        if (v is Map<String, dynamic>) {
          workingHours!.add(WorkingHours.fromJson(v));
        } else if (v is Map) {
          workingHours!.add(WorkingHours.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    location = json['location'] ?? json['address'];
    fcmToken = json['fcmToken'];
    g = json['g'] is Map ? G.fromJson(Map<String, dynamic>.from(json['g'])) : null;
    hidephotos = json['hidephotos'] ?? json['hidePhotos'];
    reststatus = json['reststatus'] ?? json['isOpen'] ?? json['openNow'];
    active = json['active'];
    filters = json['filters'] is Map ? Filters.fromJson(Map<String, dynamic>.from(json['filters'])) : null;
    reviewsCount = _parseNum(json['reviewsCount']) ?? 0.0;
    photo = json['photo'];
    description = json['description'];
    walletAmount = _parseNum(json['walletAmount']);
    closeDineTime = json['closeDineTime'];
    zoneId = json['zoneId'];
    createdAt = _parseTimestamp(json['createdAt']);
    longitude = _parseDouble(json['longitude']) ?? 0.0;
    enabledDiveInFuture = json['enabledDiveInFuture'] ?? json['enabledDineInFuture'];
    restaurantCost = json['restaurantCost']?.toString();
    final dc = json['DeliveryCharge'] ?? json['deliveryCharge'];
    deliveryCharge = dc is Map ? DeliveryCharge.fromJson(Map<String, dynamic>.from(dc)) : null;
    adminCommission = json['adminCommission'] is Map
        ? AdminCommission.fromJson(Map<String, dynamic>.from(json['adminCommission']))
        : null;
    authorProfilePic = json['authorProfilePic'];
    authorName = json['authorName'];
    phonenumber = json['phonenumber'] ?? json['phone'];
    if (json['specialDiscount'] is List) {
      specialDiscount = <SpecialDiscount>[];
      for (final v in json['specialDiscount']) {
        if (v is Map<String, dynamic>) {
          specialDiscount!.add(SpecialDiscount.fromJson(v));
        } else if (v is Map) {
          specialDiscount!.add(SpecialDiscount.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    specialDiscountEnable = json['specialDiscountEnable'] ?? json['specialDiscountEnabled'];
    coordinates = json['coordinates'] is GeoPoint
        ? json['coordinates']
        : (json['coordinates'] is Map
            ? GeoPoint(
                _parseDouble(json['coordinates']['latitude']) ?? 0.0,
                _parseDouble(json['coordinates']['longitude']) ?? 0.0,
              )
            : null);
    reviewsSum = _parseNum(json['reviewsSum']) ?? 0.0;
    photos = _parseList(json['photos']);
    title = json['title'];
    if (json['categoryTitle'] is List) {
      categoryTitle = json['categoryTitle'];
    } else if (json['categories'] is List) {
      categoryTitle = (json['categories'] as List)
          .map((c) => c is Map ? (c['title'] ?? c['name']) : null)
          .where((t) => t != null)
          .toList();
    } else {
      categoryTitle = [];
    }
    latitude = _parseDouble(json['latitude']) ?? 0.0;
    subscriptionPlanId = json['subscriptionPlanId'];
    subscriptionExpiryDate = _parseTimestamp(json['subscriptionExpiryDate'] ?? json['subscriptionExpiresAt']);
    final sp = json['subscription_plan'] ?? json['subscriptionPlan'];
    subscriptionPlan = sp is Map ? SubscriptionPlanModel.fromJson(Map<String, dynamic>.from(sp)) : null;
    subscriptionTotalOrders = (json['subscriptionTotalOrders'] ?? json['subscriptionOrdersLeft'])?.toString();
    isSelfDelivery = json['isSelfDelivery'] ?? false;
    packagingCharge = (json['packagingCharge'] ?? "0").toString();
    menuVersion = json['menuVersion'] is int
        ? json['menuVersion'] as int
        : int.tryParse(json['menuVersion']?.toString() ?? '');
    menuUpdatedAt = _parseTimestamp(json['menuUpdatedAt']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['author'] = author;
    data['dine_in_active'] = dineInActive;
    data['openDineTime'] = openDineTime;
    data['categoryID'] = categoryID;
    data['id'] = id;
    data['categoryPhoto'] = categoryPhoto;
    data['restaurantMenuPhotos'] = restaurantMenuPhotos;
    data['subscriptionPlanId'] = subscriptionPlanId;
    data['subscriptionExpiryDate'] = subscriptionExpiryDate;
    data['subscription_plan'] = subscriptionPlan?.toJson();
    data['subscriptionTotalOrders'] = subscriptionTotalOrders;
    if (workingHours != null) {
      data['workingHours'] = workingHours!.map((v) => v.toJson()).toList();
    }
    data['location'] = location;
    data['fcmToken'] = fcmToken;
    if (g != null) {
      data['g'] = g!.toJson();
    }
    data['hidephotos'] = hidephotos;
    data['reststatus'] = reststatus;
    if (active != null) {
      data['active'] = active;
    }
    if (filters != null) {
      data['filters'] = filters!.toJson();
    }
    data['reviewsCount'] = reviewsCount;
    data['photo'] = photo;
    data['description'] = description;
    data['walletAmount'] = walletAmount;
    data['closeDineTime'] = closeDineTime;
    data['zoneId'] = zoneId;
    data['createdAt'] = createdAt;
    data['longitude'] = longitude;
    data['enabledDiveInFuture'] = enabledDiveInFuture;
    data['restaurantCost'] = restaurantCost;
    if (deliveryCharge != null) {
      data['DeliveryCharge'] = deliveryCharge!.toJson();
    }
    if (adminCommission != null) {
      data['adminCommission'] = adminCommission!.toJson();
    }
    data['authorProfilePic'] = authorProfilePic;
    data['authorName'] = authorName;
    data['phonenumber'] = phonenumber;
    if (specialDiscount != null) {
      data['specialDiscount'] = specialDiscount!.map((v) => v.toJson()).toList();
    }
    data['specialDiscountEnable'] = specialDiscountEnable;
    data['coordinates'] = coordinates;
    data['reviewsSum'] = reviewsSum;
    data['photos'] = photos;
    data['title'] = title;
    data['categoryTitle'] = categoryTitle;
    data['latitude'] = latitude;
    data['isSelfDelivery'] = isSelfDelivery ?? false;
    data['packagingCharge'] = packagingCharge;
    data['menuVersion'] = menuVersion;
    data['menuUpdatedAt'] = menuUpdatedAt;
    return data;
  }
}

class WorkingHours {
  String? day;
  List<Timeslot>? timeslot;

  WorkingHours({this.day, this.timeslot});

  WorkingHours.fromJson(Map<String, dynamic> json) {
    day = json['day'];
    if (json['timeslot'] != null) {
      timeslot = <Timeslot>[];
      json['timeslot'].forEach((v) {
        timeslot!.add(Timeslot.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['day'] = day;
    if (timeslot != null) {
      data['timeslot'] = timeslot!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Timeslot {
  String? to;
  String? from;

  Timeslot({this.to, this.from});

  Timeslot.fromJson(Map<String, dynamic> json) {
    to = json['to'];
    from = json['from'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['to'] = to;
    data['from'] = from;
    return data;
  }
}

class G {
  String? geohash;
  GeoPoint? geopoint;

  G({this.geohash, this.geopoint});

  G.fromJson(Map<String, dynamic> json) {
    geohash = json['geohash'];
    final gp = json['geopoint'];
    if (gp is GeoPoint) {
      geopoint = gp;
    } else if (gp is Map) {
      geopoint = GeoPoint(
        VendorModel._parseDouble(gp['latitude']) ?? 0.0,
        VendorModel._parseDouble(gp['longitude']) ?? 0.0,
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['geohash'] = geohash;
    data['geopoint'] = geopoint;
    return data;
  }
}

class Filters {
  String? goodForLunch;
  String? outdoorSeating;
  String? liveMusic;
  String? vegetarianFriendly;
  String? goodForDinner;
  String? goodForBreakfast;
  String? freeWiFi;
  String? takesReservations;

  Filters({this.goodForLunch, this.outdoorSeating, this.liveMusic, this.vegetarianFriendly, this.goodForDinner, this.goodForBreakfast, this.freeWiFi, this.takesReservations});

  Filters.fromJson(Map<String, dynamic> json) {
    goodForLunch = json['Good for Lunch'];
    outdoorSeating = json['Outdoor Seating'];
    liveMusic = json['Live Music'];
    vegetarianFriendly = json['Vegetarian Friendly'];
    goodForDinner = json['Good for Dinner'];
    goodForBreakfast = json['Good for Breakfast'];
    freeWiFi = json['Free Wi-Fi'];
    takesReservations = json['Takes Reservations'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['Good for Lunch'] = goodForLunch;
    data['Outdoor Seating'] = outdoorSeating;
    data['Live Music'] = liveMusic;
    data['Vegetarian Friendly'] = vegetarianFriendly;
    data['Good for Dinner'] = goodForDinner;
    data['Good for Breakfast'] = goodForBreakfast;
    data['Free Wi-Fi'] = freeWiFi;
    data['Takes Reservations'] = takesReservations;
    return data;
  }
}

class DeliveryCharge {
  num? minimumDeliveryChargesWithinKm;
  num? minimumDeliveryCharges;
  num? deliveryChargesPerKm;
  bool? vendorCanModify;

  DeliveryCharge({this.minimumDeliveryChargesWithinKm, this.minimumDeliveryCharges, this.deliveryChargesPerKm, this.vendorCanModify});

  DeliveryCharge.fromJson(Map<String, dynamic> json) {
    minimumDeliveryChargesWithinKm = VendorModel._parseNum(
        json['minimumDeliveryChargesWithinKm'] ?? json['minimum_delivery_charges_within_km']);
    minimumDeliveryCharges = VendorModel._parseNum(
        json['minimumDeliveryCharges'] ?? json['minimum_delivery_charges']);
    deliveryChargesPerKm = VendorModel._parseNum(
        json['deliveryChargesPerKm'] ?? json['delivery_charges_per_km']);
    vendorCanModify = json['vendorCanModify'] ?? json['vendor_can_modify'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['minimum_delivery_charges_within_km'] = minimumDeliveryChargesWithinKm;
    data['minimum_delivery_charges'] = minimumDeliveryCharges;
    data['delivery_charges_per_km'] = deliveryChargesPerKm;
    data['vendor_can_modify'] = vendorCanModify;
    return data;
  }
}

class SpecialDiscount {
  String? day;
  List<SpecialDiscountTimeslot>? timeslot;

  SpecialDiscount({this.day, this.timeslot});

  SpecialDiscount.fromJson(Map<String, dynamic> json) {
    day = json['day'];
    if (json['timeslot'] != null) {
      timeslot = <SpecialDiscountTimeslot>[];
      json['timeslot'].forEach((v) {
        timeslot!.add(SpecialDiscountTimeslot.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['day'] = day;
    if (timeslot != null) {
      data['timeslot'] = timeslot!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class SpecialDiscountTimeslot {
  String? discount;
  String? discountType;
  String? to;
  String? type;
  String? from;

  SpecialDiscountTimeslot({this.discount, this.discountType, this.to, this.type, this.from});

  SpecialDiscountTimeslot.fromJson(Map<String, dynamic> json) {
    discount = json['discount']?.toString();
    discountType = (json['discount_type'] ?? json['discountType'])?.toString();
    to = json['to']?.toString();
    type = json['type']?.toString();
    from = json['from']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['discount'] = discount;
    data['discount_type'] = discountType;
    data['to'] = to;
    data['type'] = type;
    data['from'] = from;
    return data;
  }
}
