class TaxModel {
  String? country;
  bool? enable;
  String? tax;
  String? id;
  String? type;
  String? title;
  String? scope;

  TaxModel({
    this.country,
    this.enable,
    this.tax,
    this.id,
    this.type,
    this.title,
    this.scope,
  });

  TaxModel.fromJson(Map<String, dynamic> json) {
    country = json['country']?.toString();
    enable = (json['enable'] ?? json['enabled']).toString().toLowerCase() == 'true';
    tax = json['tax']?.toString();
    id = json['id']?.toString();
    type = json['type']?.toString();
    title = json['title']?.toString();
    scope = json['scope']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['country'] = country;
    data['enable'] = enable;
    data['tax'] = tax;
    data['id'] = id;
    data['type'] = type;
    data['title'] = title;
    data['scope'] = scope;
    return data;
  }
}
