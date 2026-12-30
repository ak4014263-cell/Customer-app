import 'package:customer/utils/timestamp.dart';

class CouponModel {
  String? discountType;
  String? id;
  String? code;
  String? discount;
  String? minOrderValue;
  String? maxDiscount;
  String? image;
  Timestamp? expiresAt;
  String? description;
  bool? isPublic;
  String? resturantId;
  bool? isEnabled;

  CouponModel({this.discountType, this.id, this.code, this.discount, this.minOrderValue, this.maxDiscount, this.image, this.expiresAt, this.description, this.isPublic, this.resturantId, this.isEnabled});

  CouponModel.fromJson(Map<String, dynamic> json) {
    discountType = json['discountType'];
    id = json['id'];
    code = json['code'];
    discount = json['discount']?.toString();
    minOrderValue = json['minOrderValue']?.toString();
    maxDiscount = json['maxDiscount']?.toString();
    image = json['image'];
    expiresAt = Timestamp.parse(json['expiresAt']);
    description = json['description'];
    isPublic = json['isPublic'];
    resturantId = json['resturant_id'] ?? json['vendorId'];
    isEnabled = json['isEnabled'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['discountType'] = discountType;
    data['id'] = id;
    data['code'] = code;
    data['discount'] = discount;
    data['minOrderValue'] = minOrderValue;
    data['maxDiscount'] = maxDiscount;
    data['image'] = image;
    data['expiresAt'] = expiresAt;
    data['description'] = description;
    data['isPublic'] = isPublic;
    data['resturant_id'] = resturantId;
    data['isEnabled'] = isEnabled;
    return data;
  }
}
