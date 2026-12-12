import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/models/AttributesModel.dart';
import 'package:customer/models/product_model.dart';
import 'package:customer/models/vendor_model.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/themes/round_button_fill.dart';
import 'package:customer/utils/dark_theme_provider.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/widget/translated_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

/// The size/variant a customer picked for a dish (for example "Half" or "Full").
class VariantChoice {
  final Variants variant;

  /// Attribute title -> chosen option, in the same shape the restaurant page stores in the cart.
  final Map<String, String> options;

  const VariantChoice({required this.variant, required this.options});

  /// Short label such as "Half" or "Full · Spicy".
  String get label => options.values.where((v) => v.trim().isNotEmpty).join(' · ');
}

/// Splits a variant SKU such as "Half" or "Full-Spicy" into one option per attribute.
///
/// Options may themselves contain a hyphen, so this matches the SKU against each attribute's real
/// option list first and only falls back to a plain split when nothing lines up.
List<String> splitVariantSku(List<Attributes> attributes, String sku) {
  List<String>? walk(int index, String remaining) {
    if (index == attributes.length) return remaining.isEmpty ? <String>[] : null;
    for (final option in attributes[index].attributeOptions ?? <String>[]) {
      final isLast = index == attributes.length - 1;
      if (isLast ? remaining == option : remaining.startsWith('$option-')) {
        final rest = isLast ? '' : remaining.substring(option.length + 1);
        final tail = walk(index + 1, rest);
        if (tail != null) return [option, ...tail];
      }
    }
    return null;
  }

  return walk(0, sku) ?? sku.split('-');
}

/// Builds the attribute-title -> option map for [variant].
VariantChoice resolveVariantChoice(ProductModel product, Variants variant, List<AttributesModel> allAttributes) {
  final attributes = product.itemAttribute?.attributes ?? <Attributes>[];
  final parts = splitVariantSku(attributes, variant.variantSku ?? '');
  final options = <String, String>{};
  for (var i = 0; i < parts.length; i++) {
    final attributeId = i < attributes.length ? attributes[i].attributeId : null;
    final title = allAttributes.firstWhereOrNull((a) => a.id == attributeId)?.title;
    final key = (title ?? '').isNotEmpty ? title! : 'Option ${i + 1}';
    options[key] = parts[i];
  }
  return VariantChoice(variant: variant, options: options);
}

bool _variantInStock(Variants v) {
  final qty = int.tryParse((v.variantQuantity ?? '-1').toString());
  return qty == null || qty == -1 || qty > 0;
}

/// Asks the customer which size/variant they want (for example Half or Full).
///
/// Returns immediately, without showing anything, when the dish has a single orderable variant.
/// Returns null when the customer dismisses the sheet or every variant is sold out.
Future<VariantChoice?> showVariantPicker(
  BuildContext context, {
  required ProductModel product,
  required VendorModel vendor,
}) async {
  final variants = (product.itemAttribute?.variants ?? <Variants>[]).where((v) => (v.variantId ?? '').isNotEmpty || (v.variantSku ?? '').isNotEmpty).toList();
  if (variants.isEmpty) return null;

  // Attribute names ("Size", ...) only label the choice; if they cannot be loaded the sizes still work.
  List<AttributesModel> allAttributes = <AttributesModel>[];
  try {
    allAttributes = await FireStoreUtils.getAttributes() ?? <AttributesModel>[];
  } catch (_) {}
  final choices = variants.map((v) => resolveVariantChoice(product, v, allAttributes)).toList();
  final available = choices.where((c) => _variantInStock(c.variant)).toList();
  if (available.isEmpty) {
    ShowToastDialog.showToast("Out of stock");
    return null;
  }
  if (choices.length == 1) return available.first;
  if (!context.mounted) return null;

  return showModalBottomSheet<VariantChoice>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    clipBehavior: Clip.antiAliasWithSaveLayer,
    builder: (_) => _VariantPickerSheet(product: product, vendor: vendor, choices: choices),
  );
}

class _VariantPickerSheet extends StatefulWidget {
  final ProductModel product;
  final VendorModel vendor;
  final List<VariantChoice> choices;

  const _VariantPickerSheet({required this.product, required this.vendor, required this.choices});

  @override
  State<_VariantPickerSheet> createState() => _VariantPickerSheetState();
}

class _VariantPickerSheetState extends State<_VariantPickerSheet> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    // Start on the first variant that can actually be ordered.
    final first = widget.choices.indexWhere((c) => _variantInStock(c.variant));
    _selected = first < 0 ? 0 : first;
  }

  String _price(VariantChoice c) => Constant.productCommissionPrice(widget.vendor, c.variant.variantPrice ?? '0');

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<DarkThemeProvider>(context).getThem();
    final titleColor = isDark ? AppThemeData.grey50 : AppThemeData.grey900;
    final chosen = widget.choices[_selected];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TranslatedText(
              widget.product.name ?? '',
              maxLines: 2,
              style: TextStyle(fontSize: 18, fontFamily: AppThemeData.semiBold, fontWeight: FontWeight.w600, color: titleColor),
            ),
            const SizedBox(height: 4),
            TranslatedText(
              "Choose your size",
              style: TextStyle(fontSize: 14, fontFamily: AppThemeData.medium, color: isDark ? AppThemeData.grey400 : AppThemeData.grey500),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.choices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final c = widget.choices[i];
                  final inStock = _variantInStock(c.variant);
                  final selected = i == _selected;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: inStock ? () => setState(() => _selected = i) : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isDark ? AppThemeData.grey900 : AppThemeData.grey50,
                        border: Border.all(color: selected ? AppThemeData.primary300 : Colors.transparent, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: inStock ? AppThemeData.primary300 : AppThemeData.grey400,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TranslatedText(
                              c.label.isNotEmpty ? c.label : (c.variant.variantSku ?? ''),
                              style: TextStyle(
                                fontSize: 16,
                                fontFamily: AppThemeData.semiBold,
                                fontWeight: FontWeight.w600,
                                color: inStock ? titleColor : AppThemeData.grey400,
                              ),
                            ),
                          ),
                          if (!inStock)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Text("Out of stock", style: TextStyle(fontSize: 12, color: AppThemeData.danger300, fontFamily: AppThemeData.medium)),
                            ),
                          Text(
                            Constant.amountShow(amount: _price(c)),
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: AppThemeData.semiBold,
                              fontWeight: FontWeight.w600,
                              color: inStock ? titleColor : AppThemeData.grey400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            RoundedButtonFill(
              title: "Add item ${Constant.amountShow(amount: _price(chosen))}",
              height: 5.5,
              color: AppThemeData.primary300,
              textColor: AppThemeData.grey50,
              fontSizes: 16,
              onPress: () => Navigator.of(context).pop(chosen),
            ),
          ],
        ),
      ),
    );
  }
}
