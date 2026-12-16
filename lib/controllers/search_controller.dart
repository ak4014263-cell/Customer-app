import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:customer/app/search_screen/variant_picker_sheet.dart';
import 'package:customer/app/search_screen/voice_search_screen.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/controllers/voice_search_controller.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/models/product_model.dart';
import 'package:customer/models/vendor_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/cart_provider.dart';
import 'package:customer/services/database_helper.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchScreenController extends GetxController {
  final CartProvider cartProvider = CartProvider();

  @override
  void onInit() {
    getArgument();
    loadRecentSearches();
    _cartSub = cartProvider.cartStream.listen((items) {
      cartItem.assignAll(items);
      cartCount.value = items.fold<int>(0, (sum, e) => sum + (e.quantity ?? 1));
    });
    cartCount.value =
        cartItem.fold<int>(0, (sum, e) => sum + (e.quantity ?? 1));
    super.onInit();
  }

  RxBool isLoading = true.obs;
  RxBool isLoadingProducts = false.obs;
  RxInt cartCount = 0.obs;
  RxString addingProductId = ''.obs;
  
  // Recent search history
  RxList<String> recentSearches = <String>[].obs;
  static const String _recentSearchKey = 'recent_searches';
  static const int _maxRecentSearches = 10;

  RxList<VendorModel> vendorList = <VendorModel>[].obs;
  RxList<VendorModel> vendorSearchList = <VendorModel>[].obs;

  RxList<ProductModel> productList = <ProductModel>[].obs;
  RxList<ProductModel> productSearchList = <ProductModel>[].obs;

  /// Restaurant id -> up to two matching dish names, shown under the restaurant card
  /// so the customer can see why a restaurant appeared for a dish search.
  RxMap<String, List<String>> vendorDishHints = <String, List<String>>{}.obs;

  var searchTextController = TextEditingController().obs;

  /// Restaurants whose own name or address matched the search text.
  List<VendorModel> _nameMatchedVendors = [];

  /// Restaurants fetched individually because a matching dish belongs to one outside [vendorList].
  final Map<String, VendorModel> _vendorCache = {};
  final Set<String> _unavailableVendorIds = {};

  final Set<String> _loadedVendorIds = {};
  final Set<String> _seenProductIds = {};
  Timer? _searchDebounce;
  StreamSubscription<List<CartProductModel>>? _cartSub;

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      vendorList.value = argumentData['vendorList'];
      productList.clear();
      _loadedVendorIds.clear();
      _seenProductIds.clear();
    }
    isLoading.value = false;
  }

  // Load recent searches from SharedPreferences
  Future<void> loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final searches = prefs.getStringList(_recentSearchKey) ?? [];
      recentSearches.value = searches;
    } catch (e) {
      log('Error loading recent searches: $e');
    }
  }

  // Save search to recent history
  Future<void> saveRecentSearch(String query) async {
    try {
      final trimmed = query.trim();
      if (trimmed.isEmpty || trimmed.length < 2) return;
      
      // Remove if already exists
      recentSearches.remove(trimmed);
      
      // Add to beginning
      recentSearches.insert(0, trimmed);
      
      // Keep only max items
      if (recentSearches.length > _maxRecentSearches) {
        recentSearches.removeRange(_maxRecentSearches, recentSearches.length);
      }
      
      // Save to storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchKey, recentSearches);
    } catch (e) {
      log('Error saving recent search: $e');
    }
  }

  // Remove a search from recent history
  Future<void> removeRecentSearch(String query) async {
    try {
      recentSearches.remove(query);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchKey, recentSearches);
    } catch (e) {
      log('Error removing recent search: $e');
    }
  }

  // Clear all recent searches
  Future<void> clearRecentSearches() async {
    try {
      recentSearches.clear();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchKey);
    } catch (e) {
      log('Error clearing recent searches: $e');
    }
  }

  void onSearchTextChanged(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _nameMatchedVendors = [];
      vendorDishHints.clear();
      vendorSearchList.clear();
      productSearchList.clear();
      _searchDebounce?.cancel();
      return;
    }

    final q = trimmed.toLowerCase();
    final vendorSearchData = <VendorModel>[];
    for (final element in vendorList) {
      final title = (element.title ?? '').toLowerCase();
      final loc = (element.location ?? '').toLowerCase();
      if (title.contains(q) || loc.contains(q)) {
        vendorSearchData.add(element);
      }
    }
    _sortOpenFirst(vendorSearchData);
    _nameMatchedVendors = vendorSearchData;

    // Filters the dishes, then rebuilds the restaurant list from both the name matches and
    // the restaurants that serve a matching dish.
    _filterProducts(trimmed);

    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _searchFromBackend(trimmed);
      // Save to recent searches when user searches
      saveRecentSearch(trimmed);
    });
  }

  void _filterProducts(String text, {List<ProductModel>? extraBackendResults}) {
    final q = text.trim().toLowerCase();
    final seen = <String>{};
    final exactMatches = <ProductModel>[];
    final nameMatches = <ProductModel>[];
    final descMatches = <ProductModel>[];

    if (extraBackendResults != null) {
      for (final element in extraBackendResults) {
        if (element.publish == false) continue;
        final id = element.id ?? '';
        if (id.isNotEmpty && !seen.add(id)) continue;
        final name = (element.name ?? '').toLowerCase();
        final desc = (element.description ?? '').toLowerCase();
        
        if (name == q) {
          exactMatches.add(element);
        } else if (name.contains(q)) {
          nameMatches.add(element);
        } else if (desc.contains(q)) {
          descMatches.add(element);
        }
      }
    }

    for (final element in productList) {
      if (element.publish == false) continue;
      final id = element.id ?? '';
      if (id.isNotEmpty && !seen.add(id)) continue;
      final name = (element.name ?? '').toLowerCase();
      final desc = (element.description ?? '').toLowerCase();
      
      if (name == q) {
        exactMatches.add(element);
      } else if (name.contains(q)) {
        nameMatches.add(element);
      } else if (desc.contains(q)) {
        descMatches.add(element);
      }
    }
    
    // Sort by relevance: exact matches first, then name matches, then description matches
    productSearchList.value = [...exactMatches, ...nameMatches, ...descMatches];
    _rebuildVendorResults();
    productSearchList.refresh();
  }

  static void _sortOpenFirst(List<VendorModel> vendors) {
    // List.sort is not stable, so rank explicitly to keep the original order within open/closed.
    final indexed = vendors.asMap().entries.toList();
    indexed.sort((a, b) {
      final aOpen = Constant.statusCheckOpenORClose(vendorModel: a.value);
      final bOpen = Constant.statusCheckOpenORClose(vendorModel: b.value);
      if (aOpen != bOpen) return aOpen ? -1 : 1;
      return a.key.compareTo(b.key);
    });
    vendors
      ..clear()
      ..addAll(indexed.map((e) => e.value));
  }

  /// Restaurants shown for the current search: first those whose own name or address matches,
  /// then every other restaurant that serves a dish in [productSearchList].
  void _rebuildVendorResults() {
    final results = <VendorModel>[..._nameMatchedVendors];
    final shown = results.map((v) => v.id).whereType<String>().toSet();
    final fromDishes = <VendorModel>[];
    final missing = <String>{};
    final hints = <String, List<String>>{};

    for (final product in productSearchList) {
      final vendorId = product.vendorID ?? '';
      if (vendorId.isEmpty) continue;

      final dish = (product.name ?? '').trim();
      if (dish.isNotEmpty) {
        final list = hints.putIfAbsent(vendorId, () => <String>[]);
        if (list.length < 2 && !list.contains(dish)) list.add(dish);
      }

      if (shown.contains(vendorId)) continue;
      final vendor = findVendor(vendorId);
      if (vendor != null) {
        shown.add(vendorId);
        fromDishes.add(vendor);
      } else if (!_unavailableVendorIds.contains(vendorId)) {
        missing.add(vendorId);
      }
    }

    _sortOpenFirst(fromDishes);
    vendorDishHints.assignAll(hints);
    vendorSearchList.value = [...results, ...fromDishes];

    if (missing.isNotEmpty) {
      // ignore: unawaited_futures
      _loadMissingVendors(missing);
    }
  }

  /// Fetches restaurants for matching dishes that are not in the nearby list, then refreshes the results.
  Future<void> _loadMissingVendors(Set<String> ids) async {
    final queryAtStart = searchTextController.value.text.trim().toLowerCase();
    var loadedAny = false;
    for (final id in ids.take(15)) {
      if (_vendorCache.containsKey(id)) continue;
      final vendor = await FireStoreUtils.getVendorById(id);
      if (vendor == null) {
        _unavailableVendorIds.add(id); // never ask again; also stops a refresh loop
      } else {
        _vendorCache[id] = vendor;
        loadedAny = true;
      }
    }
    if (!loadedAny) return;
    if (searchTextController.value.text.trim().toLowerCase() != queryAtStart) return;
    _rebuildVendorResults();
    productSearchList.refresh();
  }

  Future<void> _searchFromBackend(String text) async {
    if (text.isEmpty) return;

    isLoadingProducts.value = true;
    try {
      if (vendorList.isEmpty) {
        final vRes = await ApiService().get(
          ApiConfig.vendors,
          queryParams: {'q': text, 'limit': '30'},
          needsAuth: false,
        );
        if (ApiService().isSuccess(vRes)) {
          final vDecoded = jsonDecode(vRes.body);
          final vItems = vDecoded is List
              ? vDecoded
              : (vDecoded is Map ? (vDecoded['items'] as List? ?? []) : []);
          final matchedVendors = <VendorModel>[];
          for (final raw in vItems) {
            if (raw is Map) {
              matchedVendors
                  .add(VendorModel.fromJson(Map<String, dynamic>.from(raw)));
            }
          }
          if (searchTextController.value.text.trim().toLowerCase() ==
              text.toLowerCase()) {
            _nameMatchedVendors = matchedVendors;
            _rebuildVendorResults();
    productSearchList.refresh();
          }
        }
      }

      final vendorIds = vendorList
          .map((v) => v.id)
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .take(80)
          .join(',');
      final query = <String, String>{
        'q': text,
        'limit': '40',
        if (vendorIds.isNotEmpty) 'vendorIds': vendorIds,
      };
      final res = await ApiService()
          .get(ApiConfig.productSearch, queryParams: query, needsAuth: false);
      if (searchTextController.value.text.trim().toLowerCase() !=
          text.toLowerCase()) return;

      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final items = decoded is List
            ? decoded
            : (decoded is Map ? (decoded['items'] as List? ?? []) : []);
        final backendResults = <ProductModel>[];
        for (final raw in items) {
          if (raw is Map) {
            final map = Map<String, dynamic>.from(raw);
            final p = ProductModel.fromJson(map);
            backendResults.add(p);
            final id = p.id ?? '';
            if (id.isNotEmpty && _seenProductIds.add(id)) {
              productList.add(p);
            }
          }
        }
        _filterProducts(text, extraBackendResults: backendResults);
        return;
      }

      // Fallback to per-vendor cached menu fetch if search endpoint fails.
      final pending = vendorList
          .where((v) => !_loadedVendorIds.contains(v.id))
          .take(10)
          .toList();
      await Future.wait(pending.map((vendor) async {
        final vendorId = vendor.id?.toString() ?? '';
        if (vendorId.isEmpty || _loadedVendorIds.contains(vendorId)) return;
        final value = await FireStoreUtils.getProductByVendorId(
          vendorId,
          menuVersion: vendor.menuVersion,
        );
        for (final p in value) {
          final id = p.id ?? '';
          if (id.isEmpty || _seenProductIds.add(id)) {
            productList.add(p);
          }
        }
        _loadedVendorIds.add(vendorId);
      }));
      _filterProducts(text);
    } catch (e) {
      log('Search error: $e');
    } finally {
      isLoadingProducts.value = false;
    }
  }

  VendorModel? findVendor(String? vendorId) {
    if (vendorId == null || vendorId.isEmpty) return null;
    return vendorList.firstWhereOrNull((v) => v.id == vendorId) ?? _vendorCache[vendorId];
  }

  Future<void> addProductFromSearch(
    BuildContext context,
    ProductModel productModel,
    String price,
    String disPrice,
  ) async {
    final pid = productModel.id ?? '';
    if (addingProductId.value == pid) return;
    addingProductId.value = pid;

    try {
      final vendor = findVendor(productModel.vendorID) ??
          await FireStoreUtils.getVendorById(productModel.vendorID.toString());
      if (vendor == null) {
        ShowToastDialog.showToast("Restaurant unavailable");
        return;
      }

      // Dishes with sizes (Half / Full ...) ask which one before anything else happens,
      // so dismissing the sheet never touches the cart.
      VariantChoice? choice;
      if ((productModel.itemAttribute?.variants ?? []).isNotEmpty) {
        choice = await showVariantPicker(context, product: productModel, vendor: vendor);
        if (choice == null) return;
        if (!context.mounted) return;
      }

      if (cartItem.isNotEmpty &&
          cartItem.first.vendorID != productModel.vendorID) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Replace cart items?"),
            content: const Text(
                "Your cart contains items from another restaurant. Clear it and add this item?"),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text("Cancel")),
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text("Replace")),
            ],
          ),
        );
        if (confirm != true) return;
        await DatabaseHelper.instance.deleteAllCartProducts();
        await cartProvider.clearDatabase();
      }

      VariantInfo? variantInfo;
      String effectivePrice = price;
      String effectiveDisPrice = disPrice;
      String cartId = pid;

      if (choice != null) {
        final picked = choice.variant;
        final vId = (picked.variantId ?? '').isNotEmpty ? picked.variantId! : '0';
        variantInfo = VariantInfo(
          variantId: vId,
          variantPrice: picked.variantPrice ?? '0',
          variantSku: picked.variantSku ?? '',
          variantImage: picked.variantImage ?? '',
          variantOptions: choice.options,
        );
        effectivePrice = Constant.productCommissionPrice(
          vendor,
          picked.variantPrice ?? productModel.price ?? '0',
        );
        effectiveDisPrice = "0";
        // Same id format the restaurant page uses, so the same size merges into one cart line.
        cartId = "$pid~$vId";
      }

      final existingIndex = cartItem.indexWhere((e) => e.id == cartId);
      final nextQty =
          existingIndex >= 0 ? (cartItem[existingIndex].quantity ?? 0) + 1 : 1;

      final cartProduct = CartProductModel(
        id: cartId,
        categoryId: productModel.categoryID ?? '',
        name: productModel.name ?? '',
        photo: productModel.photo ?? '',
        price: effectivePrice,
        discountPrice: effectiveDisPrice,
        vendorID: productModel.vendorID,
        quantity: nextQty,
        extrasPrice: "0.0",
        extras: const [],
        variantInfo: variantInfo ?? VariantInfo(),
      );
      await cartProvider.addToCart(context, cartProduct, nextQty);
      cartCount.value =
          cartItem.fold<int>(0, (sum, e) => sum + (e.quantity ?? 1));
      if (existingIndex < 0) {
        ShowToastDialog.showToast("Added to cart");
      }
    } finally {
      addingProductId.value = '';
    }
  }

  Future<void> updateProductQuantityFromSearch(
    BuildContext context,
    CartProductModel existingItem,
    int nextQty,
  ) async {
    if (nextQty <= 0) {
      await cartProvider.removeFromCart(existingItem, 0);
    } else {
      await cartProvider.addToCart(context, existingItem, nextQty);
    }
    cartCount.value =
        cartItem.fold<int>(0, (sum, e) => sum + (e.quantity ?? 1));
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    _cartSub?.cancel();
    vendorSearchList.clear();
    productSearchList.clear();
    super.onClose();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _cartSub?.cancel();
    vendorSearchList.clear();
    productSearchList.clear();
    super.dispose();
  }

  Future<void> voiceSearch() async {
    final result = await Get.to(() => const VoiceSearchScreen());
    Get.delete<VoiceSearchController>();
    if (result != null) {
      log("voiceSearch :::: $result");
      searchTextController.value.text = result ?? '';
      onSearchTextChanged(result);
    }
  }
}
