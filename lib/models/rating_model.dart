import 'package:customer/utils/timestamp.dart';

class RatingModel {
  String? id;
  double? rating;
  List<dynamic>? photos;
  String? comment;
  String? orderId;
  String? customerId;
  String? vendorId;
  String? productId;
  String? driverId;
  String? uname;
  String? profile;
  Map<String, dynamic>? reviewAttributes;
  Timestamp? createdAt;

  RatingModel({
    this.id,
    this.comment,
    this.photos,
    this.rating,
    this.orderId,
    this.vendorId,
    this.productId,
    this.driverId,
    this.customerId,
    this.uname,
    this.createdAt,
    this.reviewAttributes,
    this.profile,
  });

  factory RatingModel.fromJson(Map<String, dynamic> parsedJson) {
    final customer = parsedJson['customer'] is Map ? parsedJson['customer'] as Map : null;
    final customerName = customer != null
        ? '${customer['firstName'] ?? ''} ${customer['lastName'] ?? ''}'.trim()
        : '';
    return RatingModel(
        comment: parsedJson['comment'] ?? '',
        photos: parsedJson['photos'] is List ? parsedJson['photos'] : [],
        rating: double.tryParse('${parsedJson['rating'] ?? 0}') ?? 0.0,
        id: parsedJson['Id'] ?? parsedJson['id'] ?? '',
        orderId: parsedJson['orderid'] ?? parsedJson['orderId'] ?? '',
        vendorId: parsedJson['VendorId'] ?? parsedJson['vendorId'] ?? '',
        productId: parsedJson['productId'] ?? '',
        driverId: parsedJson['driverId'] ?? '',
        customerId: parsedJson['CustomerId'] ?? parsedJson['customerId'] ?? '',
        uname: parsedJson['uname'] ?? customerName,
        reviewAttributes: parsedJson['reviewAttributes'] is Map
            ? Map<String, dynamic>.from(parsedJson['reviewAttributes'])
            : {},
        createdAt: Timestamp.parse(parsedJson['createdAt']) ?? Timestamp.now(),
        profile: parsedJson['profile'] ?? customer?['profilePictureUrl'] ?? '');
  }

  Map<String, dynamic> toJson() {
    return {
      'comment': comment,
      'photos': photos,
      'rating': rating,
      'Id': id,
      'orderid': orderId,
      'VendorId': vendorId,
      'productId': productId,
      'driverId': driverId,
      'CustomerId': customerId,
      'uname': uname,
      'profile': profile,
      'reviewAttributes': reviewAttributes ?? {},
      'createdAt': createdAt
    };
  }
}
