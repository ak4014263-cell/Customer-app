import 'package:customer/utils/timestamp.dart';

class SubscriptionPlanModel {
  Timestamp? createdAt;
  String? description;
  String? expiryDay;
  Features? features;
  String? id;
  bool? isEnable;
  String? itemLimit;
  String? orderLimit;
  String? name;
  String? price;
  String? place;
  String? image;
  String? type;
  List<String>? planPoints;

  SubscriptionPlanModel(
      {this.createdAt,
      this.description,
      this.expiryDay,
      this.features,
      this.id,
      this.isEnable,
      this.itemLimit,
      this.orderLimit,
      this.name,
      this.price,
      this.place,
      this.image,
      this.type,
      this.planPoints});

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlanModel(
      createdAt: Timestamp.parse(json['createdAt']),
      description: json['description'],
      expiryDay: (json['expiryDay'] ?? json['expiryDays'])?.toString(),
      features: json['features'] is Map ? Features.fromJson(Map<String, dynamic>.from(json['features'])) : null,
      id: json['id'],
      isEnable: json['isEnable'] ?? json['isEnabled'],
      itemLimit: json['itemLimit']?.toString(),
      orderLimit: json['orderLimit']?.toString(),
      name: json['name'],
      price: json['price']?.toString(),
      place: json['place']?.toString(),
      image: json['image'],
      type: json['type'],
      planPoints: (json['plan_points'] ?? json['planPoints']) == null
          ? []
          : List<String>.from(json['plan_points'] ?? json['planPoints']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'createdAt': createdAt,
      'description': description,
      'expiryDay': expiryDay.toString(),
      'features': features?.toJson(),
      'id': id,
      'isEnable': isEnable,
      'itemLimit': itemLimit.toString(),
      'orderLimit': orderLimit.toString(),
      'name': name,
      'price': price.toString(),
      'place': place.toString(),
      'image': image.toString(),
      'type': type,
      'plan_points': planPoints
    };
  }
}

class Features {
  bool? chat;
  bool? dineIn;
  bool? qrCodeGenerate;
  bool? restaurantMobileApp;

  Features({
    this.chat,
    this.dineIn,
    this.qrCodeGenerate,
    this.restaurantMobileApp,
  });

  // Factory constructor to create an instance from JSON
  factory Features.fromJson(Map<String, dynamic> json) {
    return Features(
      chat: json['chat'] ?? false,
      dineIn: json['dineIn'] ?? false,
      qrCodeGenerate: json['qrCodeGenerate'] ?? false,
      restaurantMobileApp: json['restaurantMobileApp'] ?? false,
    );
  }

  // Method to convert an instance to JSON
  Map<String, dynamic> toJson() {
    return {
      'chat': chat,
      'dineIn': dineIn,
      'qrCodeGenerate': qrCodeGenerate,
      'restaurantMobileApp': restaurantMobileApp,
    };
  }
}
