import 'package:customer/utils/timestamp.dart';
import 'package:customer/models/tax_model.dart';

class ProductModel {
  int? fats;
  String? vendorID;
  bool? veg;
  bool? publish;
  List<dynamic>? addOnsTitle;
  int? calories;
  int? proteins;
  List<dynamic>? addOnsPrice;
  num? reviewsSum;
  bool? takeawayOption;
  String? name;
  Map<String, dynamic>? reviewAttributes;
  Map<String, dynamic>? productSpecification;
  ItemAttribute? itemAttribute;
  String? id;
  int? quantity;
  int? grams;
  num? reviewsCount;
  String? disPrice;
  List<dynamic>? photos;
  bool? nonveg;
  String? photo;
  String? price;
  String? categoryID;
  String? description;
  Timestamp? createdAt;
  List<TaxModel>? taxSetting;

  ProductModel(
      {this.fats,
        this.vendorID,
        this.veg,
        this.publish,
        this.addOnsTitle,
        this.calories,
        this.proteins,
        this.addOnsPrice,
        this.reviewsSum,
        this.takeawayOption,
        this.name,
        this.reviewAttributes,
        this.productSpecification,
        this.itemAttribute,
        this.id,
        this.quantity,
        this.grams,
        this.reviewsCount,
        this.disPrice,
        this.photos,
        this.nonveg,
        this.photo,
        this.price,
        this.categoryID,
        this.description,
        this.createdAt,
        this.taxSetting});

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static num? _parseNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    return num.tryParse(value.toString());
  }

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

  ProductModel.fromJson(Map<String, dynamic> json) {
    fats = _parseInt(json['fats']);
    vendorID = (json['vendorID'] ?? json['vendorId'])?.toString();
    veg = json['veg'];
    publish = json['publish'];
    if (json['addOnsTitle'] is List) {
      addOnsTitle = json['addOnsTitle'];
    } else if (json['addOns'] is List) {
      addOnsTitle = (json['addOns'] as List)
          .map((a) => a is Map ? (a['title'] ?? a['name'] ?? '') : a.toString())
          .toList();
    }
    calories = _parseInt(json['calories']);
    proteins = _parseInt(json['proteins']);
    if (json['addOnsPrice'] is List) {
      addOnsPrice = json['addOnsPrice'];
    } else if (json['addOns'] is List) {
      addOnsPrice = (json['addOns'] as List)
          .map((a) => a is Map ? (a['price']?.toString() ?? '0') : '0')
          .toList();
    }
    reviewsSum = _parseNum(json['reviewsSum']) ?? 0.0;
    takeawayOption = json['takeawayOption'];
    name = json['name']?.toString();
    reviewAttributes = json['reviewAttributes'] is Map
        ? Map<String, dynamic>.from(json['reviewAttributes'])
        : null;
    final spec = json['product_specification'] ?? json['specification'];
    productSpecification = spec is Map ? Map<String, dynamic>.from(spec) : null;
    final attr = json['item_attribute'] ?? json['itemAttribute'];
    itemAttribute = attr is Map ? ItemAttribute.fromJson(Map<String, dynamic>.from(attr)) : null;
    id = json['id']?.toString();
    quantity = _parseInt(json['quantity']);
    grams = _parseInt(json['grams']);
    reviewsCount = _parseNum(json['reviewsCount']) ?? 0.0;
    disPrice = (json['disPrice'] ?? json['discountPrice'] ?? "0").toString();
    photos = json['photos'] is List ? json['photos'] : [];
    nonveg = json['nonveg'];
    final rawPhoto = json['photo']?.toString().trim() ?? '';
    if (rawPhoto.isNotEmpty && rawPhoto != 'null') {
      photo = rawPhoto;
    } else if (photos != null && photos!.isNotEmpty) {
      photo = photos!.first?.toString();
    } else {
      photo = null;
    }
    price = json['price']?.toString();
    categoryID = (json['categoryID'] ?? json['categoryId'])?.toString();
    description = json['description']?.toString();
    createdAt = _parseTimestamp(json['createdAt']);
    if (json['taxSetting'] is List) {
      taxSetting = <TaxModel>[];
      for (final v in json['taxSetting']) {
        if (v is Map) {
          taxSetting!.add(TaxModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['fats'] = fats;
    data['vendorID'] = vendorID;
    data['veg'] = veg;
    data['publish'] = publish;
    data['addOnsTitle'] = addOnsTitle;
    data['addOnsPrice'] = addOnsPrice;
    data['calories'] = calories;
    data['proteins'] = proteins;
    data['reviewsSum'] = reviewsSum;
    data['takeawayOption'] = takeawayOption;
    data['name'] = name;
    data['reviewAttributes'] = reviewAttributes;
    data['product_specification'] = productSpecification;
    if (itemAttribute != null) {
      data['item_attribute'] = itemAttribute!.toJson();
    }
    data['id'] = id;
    data['quantity'] = quantity;
    data['grams'] = grams;
    data['reviewsCount'] = reviewsCount;
    data['disPrice'] = disPrice;
    data['photos'] = photos;
    data['nonveg'] = nonveg;
    data['photo'] = photo;
    data['price'] = price;
    data['categoryID'] = categoryID;
    data['description'] = description;
    data['createdAt'] = createdAt;
    if (taxSetting != null) {
      data['taxSetting'] = taxSetting!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class ItemAttribute {
  List<Attributes>? attributes;
  List<Variants>? variants;

  ItemAttribute({this.attributes, this.variants});

  ItemAttribute.fromJson(Map<String, dynamic> json) {
    if (json['attributes'] != null) {
      attributes = <Attributes>[];
      json['attributes'].forEach((v) {
        attributes!.add(Attributes.fromJson(v));
      });
    }
    if (json['variants'] != null) {
      variants = <Variants>[];
      json['variants'].forEach((v) {
        variants!.add(Variants.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (attributes != null) {
      data['attributes'] = attributes!.map((v) => v.toJson()).toList();
    }
    if (variants != null) {
      data['variants'] = variants!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Attributes {
  String? attributeId;
  List<String>? attributeOptions;

  Attributes({this.attributeId, this.attributeOptions});

  Attributes.fromJson(Map<String, dynamic> json) {
    attributeId = (json['attribute_id'] ?? json['attributeId'])?.toString();
    final opts = json['attribute_options'] ?? json['attributeOptions'];
    attributeOptions = opts is List ? opts.map((e) => e.toString()).toList() : [];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['attribute_id'] = attributeId;
    data['attribute_options'] = attributeOptions;
    return data;
  }
}

class Variants {
  String? variantId;
  String? variantImage;
  String? variantPrice;
  String? variantQuantity;
  String? variantSku;

  Variants(
      {this.variantId,
      this.variantImage,
      this.variantPrice,
      this.variantQuantity,
      this.variantSku});

  Variants.fromJson(Map<String, dynamic> json) {
    variantId = (json['variant_id'] ?? json['variantId'])?.toString();
    variantImage = (json['variant_image'] ?? json['variantImage'])?.toString();
    variantPrice = (json['variant_price'] ?? json['variantPrice'] ?? '0').toString();
    variantQuantity = (json['variant_quantity'] ?? json['variantQuantity'] ?? '0').toString();
    variantSku = (json['variant_sku'] ?? json['variantSku'])?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['variant_id'] = variantId;
    data['variant_image'] = variantImage;
    data['variant_price'] = variantPrice;
    data['variant_quantity'] = variantQuantity;
    data['variant_sku'] = variantSku;
    return data;
  }
}

class ReviewsAttribute {
  num? reviewsCount;
  num? reviewsSum;

  ReviewsAttribute({
    this.reviewsCount,
    this.reviewsSum,
  });

  ReviewsAttribute.fromJson(Map<String, dynamic> json) {
    reviewsCount = ProductModel._parseNum(json['reviewsCount']) ?? 0;
    reviewsSum = ProductModel._parseNum(json['reviewsSum']) ?? 0;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['reviewsCount'] = reviewsCount;
    data['reviewsSum'] = reviewsSum;
    return data;
  }
}
